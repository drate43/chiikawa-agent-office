import assert from "node:assert/strict";
import { appendFileSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { claudeAdapter } from "./adapters.ts";
import { ClaudeLogMonitor } from "./claude_logs.ts";
import { SessionRegistry, type Session } from "./registry.ts";
import { SessionPresence, type Registration } from "./session_presence.ts";

// Hookless Claude completion: busy->idle in the registration AND end_turn in the transcript. Fake folders only.
const temp = mkdtempSync(join(tmpdir(), "chiikawa-completion-"));
const dir = join(temp, "projects", "village");
mkdirSync(dir, { recursive: true });
const path = (id: string) => join(dir, `${id}.jsonl`);
const write = (id: string, record: object) => appendFileSync(path(id), JSON.stringify({ sessionId: id, cwd: "/work/village", ...record }) + "\n");
const prompt = (id: string) => write(id, { type: "user", message: { role: "user", content: "go" } });
const endTurn = (id: string) => write(id, { type: "assistant", message: { role: "assistant", stop_reason: "end_turn", content: [{ type: "text", text: "done" }] } });
const toolUse = (id: string) => write(id, { type: "assistant", message: { role: "assistant", stop_reason: "tool_use", content: [{ type: "tool_use", name: "Bash", id: `t${Math.random()}`.replace(".", ""), input: { command: "ls" } }] } });

const ids = ["done", "esc", "approval", "hook-first", "hook-late", "two-turns", "unregistered", "idle-at-start", "parent"];
for (const id of ids) prompt(id);
writeFileSync(join(dir, "sub.jsonl"), JSON.stringify({ sessionId: "parent", agentId: "a1", type: "user", message: { role: "user", content: "x" } }) + "\n");

const presence = new SessionPresence([join(temp, "none")]);
const registrations = new Map<string, Registration>();
const status = (id: string, value: "busy" | "idle", waiting = false) => registrations.set(id, { pid: 1, sessionId: id, cwd: "/work/village", status: value, waiting });
for (const id of ids) if (id !== "unregistered") status(id, id === "idle-at-start" ? "idle" : "busy");
presence.claude = registrations;

const updates: Session[] = [];
const registry = new SessionRegistry(session => updates.push(session), 0);
const monitor = new ClaudeLogMonitor(event => registry.apply(event), [join(temp, "projects")], presence);
let now = Date.now();
const tick = (ms = 1000) => { now += ms; monitor.poll(now); };
const completions = (id: string) => updates.filter(s => s.sessionId === id && s.lastEvent === "turn_completed").length;
const last = (id: string) => updates.filter(s => s.sessionId === id).at(-1)!;
monitor.poll(now);

// done: end_turn then busy->idle gives one completion, then one session_idle settles it on waiting.
endTurn("done"); tick(); status("done", "idle"); tick();
assert.equal(completions("done"), 1);
assert.equal(last("done").lifecycle, "completed");
assert.equal(last("done").presenceSource, "registered");
tick(2000);
assert.deepEqual([last("done").lastEvent, last("done").lifecycle], ["session_idle", "waiting"]);
tick(5000);
assert.equal(updates.filter(s => s.sessionId === "done" && s.lastEvent === "session_idle").length, 2, "end_turn plus exactly one follow-up idle");

// Esc: idle without end_turn. Approval: transcript ends on tool_use, with or without waitingFor.
toolUse("esc"); toolUse("approval"); tick();
status("esc", "idle"); status("approval", "idle", true); tick(); tick(15000);
assert.equal(completions("esc"), 0, "an interrupted turn is not a completion");
assert.equal(completions("approval"), 0, "an approval wait is not a completion");

// Hook Stop arriving before or after the inferred completion: one completion per turn.
const stop = (id: string) => registry.apply(claudeAdapter({ session_id: id, hook_event_name: "Stop" })!);
stop("hook-first"); endTurn("hook-first"); endTurn("hook-late"); tick();
status("hook-first", "idle"); status("hook-late", "idle"); tick();
stop("hook-late");
assert.equal(completions("hook-first"), 1);
assert.equal(completions("hook-late"), 1);

// Two turns, one completion each, either order of the two signals.
endTurn("two-turns"); tick(); status("two-turns", "idle"); tick();
prompt("two-turns"); status("two-turns", "busy"); tick(); tick();
status("two-turns", "idle"); tick(); endTurn("two-turns"); tick();
assert.equal(completions("two-turns"), 2);

// Without a registration the old behaviour stays: end_turn is only session_idle.
endTurn("unregistered"); tick(); tick(5000);
assert.equal(completions("unregistered"), 0);
assert.deepEqual([last("unregistered").lastEvent, last("unregistered").presenceSource], ["session_idle", "estimated"]);

// Already idle when first seen: no transition, nothing invented.
endTurn("idle-at-start"); tick(); tick();
assert.equal(completions("idle-at-start"), 0);

// A subagent's end_turn does not complete its parent's turn.
appendFileSync(join(dir, "sub.jsonl"), JSON.stringify({ sessionId: "parent", agentId: "a1", type: "assistant", message: { role: "assistant", stop_reason: "end_turn", content: [] } }) + "\n");
tick(); status("parent", "idle"); tick();
assert.equal(completions("parent"), 0);
assert.equal(completions("parent:a1"), 0);

// The signals expire: end_turn 11s before busy->idle does not pair.
status("done", "busy"); prompt("done"); tick(); endTurn("done"); tick(); tick(11000); status("done", "idle"); tick();
assert.equal(completions("done"), 1);

monitor.close(); registry.close();
rmSync(temp, { recursive: true, force: true });
console.log("COMPLETION PASS: busy->idle+end_turn, Esc/approval excluded, hook dedup, two turns, follow-up idle, unregistered unchanged");
