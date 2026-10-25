import { existsSync, openSync, readSync, readdirSync, closeSync, statSync } from "node:fs";
import { homedir } from "node:os";
import { join, resolve } from "node:path";
import { StringDecoder } from "node:string_decoder";
import type { SafeEvent } from "./activity.ts";
import { commandKind } from "./activity.ts";

type RecordLine = { type?: string; timestamp?: string; payload?: Record<string, any> };
const MAX_READ = 1024 * 1024;
const ACTIVE_MS = 5 * 60 * 1000;
const SESSION_ID = /([0-9a-f]{8}-[0-9a-f-]{27,})\.jsonl$/i;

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
  if (/request_user_input|ask_user|request_approval/i.test(name)) return { ...base, kind: "approval" };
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
  private files = new Map<string, { offset: number; partial: string; decoder: StringDecoder; skipFirst: boolean; sessionId: string; active: boolean; mtime: number }>();
  private timer: NodeJS.Timeout | undefined;

  constructor(apply: (event: SafeEvent) => void, root = process.env.CODEX_SESSIONS_DIR ?? resolve(process.env.CODEX_HOME ?? join(homedir(), ".codex"), "sessions")) {
    this.apply = apply;
    this.root = root;
  }

  start(): void {
    this.poll();
    this.timer = setInterval(() => this.poll(), 1000);
  }

  close(): void { if (this.timer) clearInterval(this.timer); }

  poll(now = Date.now()): void {
    const paths: string[] = [];
    for (let daysAgo = 0; daysAgo <= 1; daysAgo++) {
      const day = new Date(now - daysAgo * 86400000);
      const dir = join(this.root, String(day.getFullYear()), String(day.getMonth() + 1).padStart(2, "0"), String(day.getDate()).padStart(2, "0"));
      if (existsSync(dir)) for (const file of readdirSync(dir)) if (SESSION_ID.test(file)) paths.push(join(dir, file));
    }
    for (const path of paths) {
      let stat;
      try { stat = statSync(path); } catch { continue; }
      const id = path.match(SESSION_ID)?.[1];
      if (!id || now - stat.mtimeMs > ACTIVE_MS) continue;
      let file = this.files.get(path);
      if (!file) {
        const offset = Math.max(0, stat.size - MAX_READ);
        file = { offset, partial: "", decoder: new StringDecoder("utf8"), skipFirst: offset > 0,
          sessionId: id, active: false, mtime: stat.mtimeMs };
        this.files.set(path, file);
      }
      if (stat.size < file.offset) { file.offset = 0; file.partial = ""; file.decoder = new StringDecoder("utf8"); file.skipFirst = false; }
      file.mtime = stat.mtimeMs;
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
          this.apply(event);
          if (event.kind === "turn_completed" || event.kind === "turn_interrupted")
            this.apply({ provider: "codex", sessionId: id, kind: "session_end", time: event.time });
        }
      } finally { closeSync(fd); }
    }
    for (const [path, file] of this.files) {
      if (now - file.mtime <= ACTIVE_MS) continue;
      if (file.active) this.apply({ provider: "codex", sessionId: file.sessionId, kind: "session_end" });
      this.files.delete(path);
    }
  }
}
