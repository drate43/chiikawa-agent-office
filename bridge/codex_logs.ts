import { existsSync, openSync, readSync, readdirSync, closeSync, realpathSync, statSync } from "node:fs";
import { homedir } from "node:os";
import { join, resolve } from "node:path";
import { StringDecoder } from "node:string_decoder";
import type { SafeEvent } from "./activity.ts";
import { commandKind, safeName } from "./activity.ts";
import type { SessionPresence } from "./session_presence.ts";

type RecordLine = { type?: string; timestamp?: string; payload?: Record<string, any> };
const MAX_READ = 1024 * 1024;
const MAX_META_LINE = 64 * 1024;
const ACTIVE_MS = 5 * 60 * 1000;
const SESSION_ID = /([0-9a-f]{8}-[0-9a-f-]{27,})\.jsonl$/i;
const THREAD_ID = /^[0-9a-f]{8}-[0-9a-f-]{27,}$/i;

type CodexIdentity = Pick<SafeEvent, "agentId" | "parentAgentId" | "agentType">;

function codexLogIdentity(record: RecordLine, sessionId: string): CodexIdentity | null {
  if (record.type !== "session_meta") return {};
  const payload = record.payload ?? {};
  if (payload.source?.subagent?.other === "guardian") return null;
  const spawn = payload.source?.subagent?.thread_spawn;
  if (!spawn || payload.id !== sessionId || !THREAD_ID.test(payload.parent_thread_id ?? "")
    || spawn.parent_thread_id !== payload.parent_thread_id || spawn.agent_path !== payload.agent_path) return {};
  return {
    agentId: sessionId,
    parentAgentId: payload.parent_thread_id,
    ...(safeName(payload.agent_role) ? { agentType: payload.agent_role } : {}),
  };
}

function readIdentity(path: string, sessionId: string): CodexIdentity | null | undefined {
  let fd;
  try { fd = openSync(path, "r"); } catch { return undefined; }
  try {
    const bytes = Buffer.alloc(MAX_META_LINE);
    const count = readSync(fd, bytes, 0, bytes.length, 0);
    const end = bytes.subarray(0, count).indexOf(10);
    if (end < 0) return count === bytes.length ? {} : undefined;
    return codexLogIdentity(JSON.parse(bytes.subarray(0, end).toString("utf8")), sessionId);
  } catch { return {}; }
  finally { closeSync(fd); }
}

// Rollout records can contain prompts and tool output. Return only coarse metadata.
export function codexLogEvent(record: RecordLine, sessionId: string): SafeEvent | null {
  const payload = record.payload ?? {};
  const base = { provider: "codex" as const, confidence: "heuristic" as const, sessionId, time: Date.parse(record.timestamp ?? "") || Date.now() };
  if (record.type === "event_msg") {
    if (payload.type === "task_started") return { ...base, kind: "turn_started" };
    if (payload.type === "task_complete") return { ...base, kind: "turn_completed", success: true };
    if (payload.type === "turn_aborted") return { ...base, kind: "turn_interrupted", success: false };
  }
  if (record.type !== "response_item") return null;
  if (payload.type !== "function_call" && payload.type !== "custom_tool_call") return null;
  const name = String(payload.name ?? "");
  const input = String(payload.arguments ?? payload.input ?? "");
  if (/request_user_input|ask_user/i.test(name)) return { ...base, kind: "input_required" };
  if (/request_approval/i.test(name)) return { ...base, kind: "approval" };
  if (/apply_patch|write_file|edit_file/i.test(name) || /tools\.apply_patch\s*\(/.test(input))
    return { ...base, kind: "tool_started", tool: "fileChange" };
  if (/web|search|browse|view_image/i.test(name) || /tools\.(web__run|view_image)\s*\(/.test(input))
    return { ...base, kind: "tool_started", tool: "webSearch" };
  if (/plan|todo/i.test(name)) return { ...base, kind: "plan" };
  if (/exec|shell|command/i.test(name))
    return { ...base, kind: "tool_started", tool: "commandExecution", commandKind: commandKind(input) };
  return null;
}

export class CodexLogMonitor {
  private root: string;
  private apply: (event: SafeEvent) => void;
  private files = new Map<string, { offset: number; partial: string; decoder: StringDecoder; skipFirst: boolean; sessionId: string; identity: CodexIdentity; active: boolean; mtime: number;
    registered: boolean; wasRegistered: boolean; announce: boolean; emitted: boolean }>();
  private timer: NodeJS.Timeout | undefined;
  private olderPaths = new Set<string>();
  private lastOlderScan = 0;
  private presence: SessionPresence | undefined;

  constructor(apply: (event: SafeEvent) => void, root = process.env.CODEX_SESSIONS_DIR ?? resolve(process.env.CODEX_HOME ?? join(homedir(), ".codex"), "sessions"), presence?: SessionPresence) {
    this.apply = event => apply({ ...event, presenceSource: [...this.files.values()].some(file => file.sessionId === event.sessionId && file.registered) ? "registered" : "estimated" });
    this.root = root;
    this.presence = presence;
  }

  // Watched rollouts that no open Codex CLI process vouches for (found by the time window only).
  estimatedCount(): number { return [...this.files.values()].filter(file => !file.registered).length; }

  start(): void {
    this.poll();
    this.timer = setInterval(() => this.poll(), 1000);
  }

  close(): void { if (this.timer) clearInterval(this.timer); }

  poll(now = Date.now()): void {
    let paths = new Set<string>();
    const open = this.presence?.codex;
    // A Codex conversation can keep writing to a rollout created days ago.
    // Discover older active files periodically, then poll only those paths each second.
    if (!this.lastOlderScan || now - this.lastOlderScan >= 60_000) {
      this.lastOlderScan = now;
      this.olderPaths.clear();
      if (existsSync(this.root)) for (const year of readdirSync(this.root)) {
        const yearPath = join(this.root, year);
        if (!/^\d{4}$/.test(year)) continue;
        for (const month of readdirSync(yearPath)) {
          const monthPath = join(yearPath, month);
          if (!/^\d{2}$/.test(month)) continue;
          for (const day of readdirSync(monthPath)) {
            const dayPath = join(monthPath, day);
            if (!/^\d{2}$/.test(day)) continue;
            for (const file of readdirSync(dayPath)) {
              if (!SESSION_ID.test(file)) continue;
              const path = join(dayPath, file);
              try { if (now - statSync(path).mtimeMs <= ACTIVE_MS) this.olderPaths.add(path); } catch { /* file disappeared */ }
            }
          }
        }
      }
    }
    for (const path of this.olderPaths) paths.add(path);
    for (let daysAgo = 0; daysAgo <= 1; daysAgo++) {
      const day = new Date(now - daysAgo * 86400000);
      const dir = join(this.root, String(day.getFullYear()), String(day.getMonth() + 1).padStart(2, "0"), String(day.getDate()).padStart(2, "0"));
      if (existsSync(dir)) for (const file of readdirSync(dir)) if (SESSION_ID.test(file)) paths.add(join(dir, file));
    }
    for (const path of open ?? []) if (SESSION_ID.test(path)) paths.add(path);
    // The same rollout can be reached through different paths; watch it once.
    paths = new Set([...paths].map(path => { try { return realpathSync(path); } catch { return path; } }));
    for (const path of paths) {
      let stat;
      try { stat = statSync(path); } catch { continue; }
      const id = path.match(SESSION_ID)?.[1];
      const registered = !!open?.has(path);
      if (!id || (!registered && now - stat.mtimeMs > ACTIVE_MS)) continue;
      let file = this.files.get(path);
      if (!file) {
        const offset = Math.max(0, stat.size - MAX_READ);
        const identity = readIdentity(path, id);
        if (identity == null) continue;
        file = { offset, partial: "", decoder: new StringDecoder("utf8"), skipFirst: offset > 0,
          sessionId: id, identity, active: false, mtime: stat.mtimeMs,
          registered, wasRegistered: registered, announce: registered, emitted: false };
        this.files.set(path, file);
      }
      if (stat.size < file.offset) { file.offset = 0; file.partial = ""; file.decoder = new StringDecoder("utf8"); file.skipFirst = false; }
      file.mtime = stat.mtimeMs;
      file.registered = registered;
      if (registered) file.wasRegistered = true;
      if (stat.size === file.offset) continue;
      let fd;
      try { fd = openSync(path, "r"); } catch { continue; }
      try {
        const size = Math.min(stat.size - file.offset, MAX_READ);
        const bytes = Buffer.alloc(size);
        const count = readSync(fd, bytes, 0, size, file.offset);
        file.offset += count;
        let lines = (file.partial + file.decoder.write(bytes.subarray(0, count))).split("\n");
        file.partial = lines.pop() ?? "";
        if (file.skipFirst && lines.length) { lines = lines.slice(1); file.skipFirst = false; }
        if (file.partial.length > MAX_READ) file.partial = "";
        for (const line of lines) {
          let record: RecordLine;
          try { record = JSON.parse(line); } catch { continue; }
          const event = codexLogEvent(record, id);
          if (!event) continue;
          file.active = event.kind !== "turn_completed";
          this.apply({ ...event, ...file.identity });
          file.emitted = true;
          // An open session stays after its turn; only its process closing ends it.
          if (!file.registered && (event.kind === "turn_completed" || event.kind === "turn_interrupted"))
            this.apply({ provider: "codex", sessionId: id, kind: "session_end", time: event.time });
        }
      } finally { closeSync(fd); }
    }
    for (const [path, file] of this.files) {
      if (file.announce && !file.emitted) this.apply({ provider: "codex", sessionId: file.sessionId, kind: "session_started", confidence: "heuristic", time: file.mtime, ...file.identity });
      file.announce = false;
      if (file.wasRegistered && open && !open.has(path)) {
        this.apply({ provider: "codex", sessionId: file.sessionId, kind: "session_end" });
        this.files.delete(path);
        continue;
      }
      if (file.registered || now - file.mtime <= ACTIVE_MS) continue;
      if (file.active) this.apply({ provider: "codex", sessionId: file.sessionId, kind: "session_end" });
      this.files.delete(path);
    }
  }
}
