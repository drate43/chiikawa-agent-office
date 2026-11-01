import { closeSync, existsSync, openSync, readSync, readdirSync, realpathSync, statSync } from "node:fs";
import { basename, join } from "node:path";
import { StringDecoder } from "node:string_decoder";
import type { SafeEvent } from "./activity.ts";
import { commandKind, safeName } from "./activity.ts";
import { claudeConfigDirs, type SessionPresence } from "./session_presence.ts";

type ClaudeRecord = { type?: string; timestamp?: string; sessionId?: string; session_id?: string; agentId?: string; cwd?: string;
  message?: { role?: string; stop_reason?: string | null; content?: unknown } };
const ACTIVE_MS = 60 * 60 * 1000;
const MAX_READ = 1024 * 1024;
const ID = /^[\w.:-]{1,160}$/;
// Hookless completion: a registration's busy->idle and the transcript's end_turn must both be seen this close together.
// shortcut: 10s is a guess (the order and gap between the two were not measured), measure it and tighten if needed.
// A turn shorter than one presence poll (2s) never shows busy, so it is not inferred.
const COMPLETION_WINDOW_MS = 10_000;
// After an inferred completion, settle on waiting like the hook order (Stop, then end_turn) does. Remove this to stop.
const IDLE_AFTER_COMPLETION_MS = 2_000;

type WatchedFile = { path: string; sessionId: string; agentId?: string; parentAgentId?: string; projectName?: string;
  offset: number; partial: string; decoder: StringDecoder; mtime: number; active: boolean; wasRegistered?: boolean };

function toolEvent(record: ClaudeRecord, file: WatchedFile): SafeEvent[] {
  const message = record.message;
  if (!message || !Array.isArray(message.content)) return [];
  const time = Date.now();
  const base = { provider: "claude" as const, sessionId: file.sessionId, time, confidence: "heuristic" as const,
    ...(file.agentId ? { agentId: file.agentId, parentAgentId: file.parentAgentId } : {}),
    ...(file.projectName ? { projectName: file.projectName } : {}) };
  const events: SafeEvent[] = [];
  for (const block of message.content) {
    if (!block || typeof block !== "object") continue;
    const item = block as { type?: string; name?: string; id?: string; input?: Record<string, unknown> };
    if (item.type !== "tool_use" || typeof item.name !== "string") continue;
    const tool = item.name;
    if (!safeName(tool)) continue;
    if (["Agent", "Task", "SendMessage"].includes(tool)) {
      events.push({ ...base, kind: "plan", tool: "plan", ...(item.id && ID.test(item.id) ? { eventId: item.id } : {}) });
      continue;
    }
    if (tool === "SubagentHandback") {
      events.push({ ...base, kind: "session_end" });
      continue;
    }
    if (tool === "AskUserQuestion") {
      events.push({ ...base, kind: "input_required", tool: "input_required", ...(item.id && ID.test(item.id) ? { eventId: item.id } : {}) });
      continue;
    }
    const input = item.input ?? {};
    const command = typeof input.command === "string" ? input.command : "";
    const kind = tool === "Bash" ? commandKind(command) : undefined;
    const suffix = tool.includes("__") ? tool.split("__").at(-1)!.toLowerCase() : "";
    const normalizedTool = tool === "Bash" ? "commandExecution"
      : /^(read|get|search|list|fetch|query)$/.test(suffix) ? "Read"
      : /^(edit|update|write|create|apply|replace|delete)$/.test(suffix) ? "Edit" : tool;
    events.push({ ...base, kind: "tool_started", tool: normalizedTool,
      ...(item.id && ID.test(item.id) ? { eventId: item.id } : {}), ...(kind ? { commandKind: kind } : {}) });
  }
  if (!events.length && message.role === "assistant" && message.stop_reason === "end_turn")
    events.push({ ...base, kind: "session_idle" });
  return events;
}

function recordEvents(record: ClaudeRecord, file: WatchedFile): SafeEvent[] {
  if (record.type === "assistant") return toolEvent(record, file);
  if (record.type === "user" && record.message?.role === "user") {
    const content = record.message.content;
    const hasPrompt = typeof content === "string" || (Array.isArray(content) && content.some((item: any) => item?.type === "text"));
    if (hasPrompt) return [{ provider: "claude", sessionId: file.sessionId, kind: "plan", tool: "plan", time: Date.now(), confidence: "heuristic",
      ...(file.agentId ? { agentId: file.agentId, parentAgentId: file.parentAgentId } : {}), ...(file.projectName ? { projectName: file.projectName } : {}) }];
  }
  return [];
}

// Orca runs each Claude session under its own profile home, so ~/.claude alone misses those sessions.
// Orca's projects folder can be a symlink to ~/.claude/projects, so roots are compared by real path.
export function claudeLogRoots(): string[] {
  const real = (path: string) => { try { return realpathSync(path); } catch { return path; } };
  return [...new Set(claudeConfigDirs().map(dir => real(join(dir, "projects"))))];
}

export class ClaudeLogMonitor {
  private roots: string[];
  private apply: (event: SafeEvent) => void;
  private files = new Map<string, WatchedFile>();
  private timer: NodeJS.Timeout | undefined;
  private discoveryAt = 0;
  private presence: SessionPresence | undefined;
  private placeholders = new Set<string>();
  private lastStatus = new Map<string, "busy" | "idle">();
  private endTurnAt = new Map<string, number>();
  private idleAt = new Map<string, number>();
  private idleDue = new Map<string, number>();

  constructor(apply: (event: SafeEvent) => void, roots: string[] = claudeLogRoots(), presence?: SessionPresence) {
    this.apply = event => apply({ ...event, presenceSource: this.presence?.claude?.has(event.parentAgentId ?? event.sessionId) ? "registered" : "estimated" });
    this.roots = roots;
    this.presence = presence;
  }

  // Watched main sessions that no presence registration vouches for (found by the time window only).
  estimatedCount(): number {
    const registered = this.presence?.claude;
    return [...this.files.values()].filter(file => !file.agentId && !registered?.has(file.sessionId)).length;
  }

  start(): void { this.poll(); this.timer = setInterval(() => this.poll(), 1000); }
  close(): void { if (this.timer) clearInterval(this.timer); }

  private discover(now: number, registered?: Map<string, unknown>): void {
    if (now - this.discoveryAt < 5000) return;
    this.discoveryAt = now;
    const visit = (directory: string, depth: number): void => {
      let entries;
      try { entries = readdirSync(directory, { withFileTypes: true }); } catch { return; }
      for (const entry of entries) {
        let path = join(directory, entry.name);
        if (entry.isDirectory()) { if (depth < 3) visit(path, depth + 1); continue; }
        if (!entry.isFile() || !entry.name.endsWith(".jsonl")) continue;
        try { path = realpathSync(path); } catch { continue; }
        if (this.files.has(path)) continue;
        let stat;
        try { stat = statSync(path); } catch { continue; }
        if (now - stat.mtimeMs > ACTIVE_MS && !registered?.has(basename(path, ".jsonl"))) continue;
        this.openFile(path, stat.size, stat.mtimeMs, now);
      }
    };
    for (const root of this.roots) if (existsSync(root)) visit(root, 0);
  }

  private openFile(path: string, size: number, mtime: number, now: number): void {
    let fd;
    try { fd = openSync(path, "r"); } catch { return; }
    try {
      const offset = Math.max(0, size - MAX_READ);
      const bytes = Buffer.alloc(size - offset);
      const count = readSync(fd, bytes, 0, bytes.length, offset);
      const chunk = bytes.subarray(0, count).toString("utf8");
      const lines = chunk.split("\n");
      const hasTrailingNewline = chunk.endsWith("\n");
      const partial = hasTrailingNewline ? "" : lines.pop() ?? "";
      if (offset > 0) lines.shift();
      const first = lines.find(line => line.trim());
      if (!first) return;
      let identity: ClaudeRecord;
      try { identity = JSON.parse(first); } catch { return; }
      const parentId = String(identity.sessionId ?? identity.session_id ?? "");
      if (!ID.test(parentId)) return;
      const agentId = typeof identity.agentId === "string" && ID.test(identity.agentId) ? identity.agentId : undefined;
      const sessionId = agentId ? `${parentId}:${agentId}` : parentId;
      // The first record is often metadata without cwd, so take the first one that carries it.
      const cwdLine = lines.slice(0, 200).map(line => { try { return JSON.parse(line) as ClaudeRecord; } catch { return undefined; } }).find(record => typeof record?.cwd === "string");
      const cwd = typeof cwdLine?.cwd === "string" ? basename(cwdLine.cwd) : "";
      const file: WatchedFile = { path, sessionId, agentId, parentAgentId: agentId ? parentId : undefined,
        projectName: safeName(cwd) ? cwd : undefined, offset: offset + count, partial, decoder: new StringDecoder("utf8"), mtime, active: false };
      this.files.set(path, file);
      let latest: SafeEvent | undefined;
      for (const line of lines) {
        try {
          const record = JSON.parse(line) as ClaudeRecord;
          const events = recordEvents(record, file);
          if (events.length) latest = events.at(-1);
        } catch { /* ignore incomplete or non-JSON transcript lines */ }
      }
      if (latest) {
        file.active = latest.kind !== "session_idle";
        this.noteTurn(file, latest, now);
        this.apply(latest);
      } else {
        file.active = true;
        this.apply({ provider: "claude", sessionId, kind: "session_started", confidence: "heuristic", ...(agentId ? { agentId, parentAgentId: parentId } : {}), ...(file.projectName ? { projectName: file.projectName } : {}) });
      }
    } finally { closeSync(fd); }
  }

  poll(now = Date.now()): void {
    const registered = this.presence?.claude;
    this.discover(now, registered);
    for (const [path, file] of this.files) {
      let stat;
      try { stat = statSync(path); } catch { continue; }
      file.mtime = stat.mtimeMs;
      // A registered main session ends only when its registration closes; subagents follow their parent's close.
      const registrationId = file.parentAgentId ?? file.sessionId;
      const isRegistered = !!registered?.has(registrationId);
      if (isRegistered) file.wasRegistered = true;
      const closed = !!file.wasRegistered && !!registered && !isRegistered;
      const expired = !(isRegistered && !file.agentId) && now - stat.mtimeMs > ACTIVE_MS;
      if (closed || expired) {
        this.apply({ provider: "claude", sessionId: file.sessionId, kind: "session_end", confidence: "heuristic" });
        this.files.delete(path);
        continue;
      }
      if (stat.size <= file.offset) continue;
      let fd;
      try { fd = openSync(path, "r"); } catch { continue; }
      try {
        const size = Math.min(stat.size - file.offset, MAX_READ);
        const bytes = Buffer.alloc(size);
        const count = readSync(fd, bytes, 0, size, file.offset);
        file.offset += count;
        const lines = (file.partial + file.decoder.write(bytes.subarray(0, count))).split("\n");
        file.partial = lines.pop() ?? "";
        if (file.partial.length > MAX_READ) file.partial = "";
        for (const line of lines) {
          let record: ClaudeRecord;
          try { record = JSON.parse(line); } catch { continue; }
          for (const event of recordEvents(record, file)) {
            file.active = event.kind !== "session_idle";
            this.noteTurn(file, event, now);
            this.apply(event);
          }
        }
      } finally { closeSync(fd); }
    }
    this.inferCompletion(registered, now);
    this.syncPlaceholders(registered);
  }

  // end_turn is only a stop_reason the transcript already carries; any other main-session event reopens the turn.
  private noteTurn(file: WatchedFile, event: SafeEvent, now: number): void {
    if (file.agentId) return;
    this.idleDue.delete(file.sessionId);
    if (event.kind === "session_idle") this.endTurnAt.set(file.sessionId, now);
    else this.endTurnAt.delete(file.sessionId);
  }

  // Esc leaves no end_turn and an approval wait ends on tool_use, so neither pairs with busy->idle.
  private inferCompletion(registered: Map<string, { status: "idle" | "busy"; waiting: boolean }> | undefined, now: number): void {
    if (!registered) return;
    for (const id of this.lastStatus.keys()) if (!registered.has(id)) this.lastStatus.delete(id);
    for (const [id, registration] of registered) {
      const before = this.lastStatus.get(id);
      this.lastStatus.set(id, registration.status);
      if (registration.status === "busy") { this.idleAt.delete(id); this.idleDue.delete(id); }
      else if (before === "busy" && !registration.waiting) this.idleAt.set(id, now);
    }
    for (const times of [this.idleAt, this.endTurnAt])
      for (const [id, at] of times) if (now - at > COMPLETION_WINDOW_MS) times.delete(id);
    for (const id of this.idleAt.keys()) {
      if (!this.endTurnAt.has(id)) continue;
      this.idleAt.delete(id); this.endTurnAt.delete(id);
      this.apply({ provider: "claude", sessionId: id, kind: "turn_completed", success: true, confidence: "heuristic" });
      this.idleDue.set(id, now + IDLE_AFTER_COMPLETION_MS);
    }
    for (const [id, due] of this.idleDue) {
      if (now < due) continue;
      this.idleDue.delete(id);
      if (registered.has(id)) this.apply({ provider: "claude", sessionId: id, kind: "session_idle", confidence: "heuristic" });
    }
  }

  // A registered session with no transcript yet (or none found) still shows up; it leaves when its registration does.
  private syncPlaceholders(registered: Map<string, { cwd: string }> | undefined): void {
    const watched = new Set([...this.files.values()].map(file => file.sessionId));
    for (const sessionId of this.placeholders) {
      if (registered?.has(sessionId) && !watched.has(sessionId)) continue;
      this.placeholders.delete(sessionId);
      if (!watched.has(sessionId)) this.apply({ provider: "claude", sessionId, kind: "session_end", confidence: "heuristic" });
    }
    for (const [sessionId, registration] of registered ?? []) {
      if (watched.has(sessionId) || this.placeholders.has(sessionId)) continue;
      this.placeholders.add(sessionId);
      const project = basename(registration.cwd);
      this.apply({ provider: "claude", sessionId, kind: "session_started", confidence: "heuristic", ...(safeName(project) ? { projectName: project } : {}) });
    }
  }
}
