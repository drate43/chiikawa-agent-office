import assert from "node:assert/strict";
import { execFileSync, spawn } from "node:child_process";
import { mkdirSync, mkdtempSync, realpathSync, rmSync, symlinkSync, utimesSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { ClaudeLogMonitor } from "./claude_logs.ts";
import { CodexLogMonitor } from "./codex_logs.ts";
import { SessionPresence } from "./session_presence.ts";
import type { SafeEvent } from "./activity.ts";
import { SessionRegistry } from "./registry.ts";

const temp = realpathSync(mkdtempSync(join(tmpdir(), "chiikawa-presence-")));
const realPs = (command: string, args: string[]) => execFileSync(command, args, { encoding: "utf8" });
// Registration files store the process start as a UTC string like "Thu Oct 29 01:15:36 2026".
const procStart = (pid: number) => {
  const [weekday, day, month, year, time] = new Date(Date.parse(realPs("ps", ["-o", "lstart=", "-p", String(pid)]))).toUTCString().replace(",", "").split(" ");
  return `${weekday} ${month} ${Number(day)} ${time} ${year}`;
};
const register = (dir: string, pid: number, sessionId: string, start: string, status = "idle") =>
  writeFileSync(join(dir, `${pid}.json`), JSON.stringify({ pid, sessionId, cwd: "/work/village", procStart: start, status, startedAt: 1, updatedAt: 1 }));
const sleeper = () => spawn("sleep", ["60"], { stdio: "ignore" });
const stop = (proc: ReturnType<typeof sleeper>) => new Promise<void>(done => { proc.once("exit", () => done()); proc.kill(); });
const age = (path: string, minutes: number) => { const when = new Date(Date.now() - minutes * 60_000); utimesSync(path, when, when); };

// Presence: live pid, dead pid, procStart mismatch, broken JSON, missing folder.
const sessionsA = join(temp, "a", "sessions"), sessionsB = join(temp, "b", "sessions");
mkdirSync(sessionsA, { recursive: true }); mkdirSync(sessionsB, { recursive: true });
const gone = sleeper(); const gonePid = gone.pid!; await stop(gone);
const reused = sleeper();
register(sessionsA, process.pid, "live-session", procStart(process.pid), "busy");
register(sessionsA, gonePid, "dead-session", "Thu Oct 29 01:15:36 2026");
register(sessionsB, reused.pid!, "reused-pid", "Thu Jan 1 00:00:00 2026");
writeFileSync(join(sessionsB, "99999.json"), "{not json");
const presence = new SessionPresence([sessionsA, sessionsB, join(temp, "missing")], (command, args) => {
  if (command === "ps") return realPs(command, args);
  throw Object.assign(Error("no match"), { status: 1 });
});
presence.poll();
assert.deepEqual([...presence.claude!.keys()], ["live-session"]);
assert.equal(presence.claude!.get("live-session")!.status, "busy");
assert.equal(presence.codex!.size, 0, "pgrep exit 1 means no Codex process");
writeFileSync(join(sessionsA, `${process.pid}.json`), "{\"pid\":");
presence.poll();
assert.deepEqual([...presence.claude!.keys()], ["live-session"], "a torn write keeps the last good registration");
assert.equal(new SessionPresence([join(temp, "missing")]).claude, undefined);
const failing = new SessionPresence([sessionsA], () => { throw Error("boom"); });
failing.poll();
assert.equal(failing.claude!.size, 0, "unverifiable start time is not registered");
assert.equal(failing.codex, undefined, "command failures fall back instead of throwing");
await stop(reused);

// lsof fixture: only rollout paths survive.
const codexDir = join(temp, "codex", "2026", "10", "01");
mkdirSync(codexDir, { recursive: true });
const rollout = join(codexDir, "rollout-2026-10-01T00-00-00-0199aaaa-bbbb-cccc-dddd-eeeeffff0001.jsonl");
writeFileSync(rollout, "");
let openRollouts = [rollout];
const codexRun = (command: string, args: string[]) => {
  if (command === "pgrep") return "4242\nnot-a-pid\n";
  assert.deepEqual(args, ["-p", "4242", "-Fn"]);
  return ["p4242", "n/dev/null", `n${join(temp, "logs.sqlite")}`, ...openRollouts.map(path => `n${path}`), "n/tmp/rollout-gone.jsonl"].join("\n") + "\n";
};
const codexPresence = new SessionPresence([sessionsA], codexRun);
codexPresence.poll();
assert.deepEqual([...codexPresence.codex!], [rollout]);

// Claude monitor: two roots that are the same folder emit once.
const projects = join(temp, "projects");
mkdirSync(join(projects, "village"), { recursive: true });
symlinkSync(projects, join(temp, "projects-link"));
const line = (sessionId: string) => JSON.stringify({ type: "assistant", sessionId, cwd: "/work/village",
  message: { role: "assistant", content: [{ type: "tool_use", name: "Read", id: `t-${sessionId}`, input: {} }] } }) + "\n";
writeFileSync(join(projects, "village", "dup-session.jsonl"), line("dup-session"));
const dup: SafeEvent[] = [];
new ClaudeLogMonitor(e => dup.push(e), [projects, join(temp, "projects-link")]).poll();
assert.deepEqual(dup.map(e => `${e.sessionId}:${e.kind}`), ["dup-session:tool_started"]);
assert.equal(dup[0].presenceSource, "estimated", "no registration means the log window estimated it");

// A resting registered session outlives the 60 minute window and ends only when its process does.
const sessionsC = join(temp, "c", "sessions");
mkdirSync(sessionsC, { recursive: true });
const resting = sleeper(), fresh = sleeper();
register(sessionsC, resting.pid!, "resting-session", procStart(resting.pid!));
register(sessionsC, fresh.pid!, "no-transcript-session", procStart(fresh.pid!));
writeFileSync(join(projects, "village", "resting-session.jsonl"), line("resting-session"));
age(join(projects, "village", "resting-session.jsonl"), 61);
const withoutPresence: SafeEvent[] = [];
new ClaudeLogMonitor(e => withoutPresence.push(e), [projects]).poll();
assert.equal(withoutPresence.some(e => e.sessionId === "resting-session"), false, "unregistered sessions keep the time window");
const claudePresence = new SessionPresence([sessionsC], realPs);
claudePresence.poll();
const claudeEvents: SafeEvent[] = [];
const claudeMonitor = new ClaudeLogMonitor(e => claudeEvents.push(e), [projects], claudePresence);
claudeMonitor.poll();
claudeMonitor.poll(Date.now() + 70 * 60_000);
const summary = () => claudeEvents.filter(e => e.sessionId.endsWith("-session") && e.sessionId !== "dup-session").map(e => `${e.sessionId}:${e.kind}`).sort();
assert.deepEqual(summary(), ["no-transcript-session:session_started", "resting-session:tool_started"]);
assert.equal(claudeEvents.find(e => e.sessionId === "no-transcript-session")!.projectName, "village");
assert.deepEqual(claudeEvents.filter(e => ["resting-session", "no-transcript-session"].includes(e.sessionId)).map(e => e.presenceSource), ["registered", "registered"], "registered Claude sessions are tagged registered");
assert.equal(claudeEvents.find(e => e.sessionId === "dup-session")?.presenceSource, "estimated", "unregistered neighbour stays estimated");
await stop(resting); await stop(fresh);
claudePresence.poll();
claudeMonitor.poll();
claudeMonitor.poll();
assert.deepEqual(summary(), ["no-transcript-session:session_end", "no-transcript-session:session_started", "resting-session:session_end", "resting-session:tool_started"]);

// Codex: an open CLI rollout stays after its finished turn and old mtime; closing it ends the session.
writeFileSync(rollout, JSON.stringify({ type: "event_msg", timestamp: new Date().toISOString(), payload: { type: "task_complete" } }) + "\n");
age(rollout, 61);
const codexRoot = join(temp, "codex");
const codexControl: SafeEvent[] = [];
new CodexLogMonitor(e => codexControl.push(e), codexRoot).poll();
assert.equal(codexControl.length, 0, "unregistered rollouts keep the 5 minute window");
const codexEvents: SafeEvent[] = [];
const codexMonitor = new CodexLogMonitor(e => codexEvents.push(e), codexRoot, codexPresence);
codexMonitor.poll();
assert.deepEqual(codexEvents.map(e => e.kind), ["turn_completed"], "no session_end while the process is open");
assert.equal(codexEvents[0].presenceSource, "registered");
codexMonitor.poll(Date.now() + 70 * 60_000);
assert.deepEqual(codexEvents.map(e => e.kind), ["turn_completed"]);
openRollouts = [];
codexPresence.poll();
codexMonitor.poll();
assert.deepEqual(codexEvents.map(e => e.kind), ["turn_completed", "session_end"]);

// Registry keeps the source on the record; hook events (no source) neither set nor clear it.
const records: string[] = [];
const registry = new SessionRegistry(session => records.push(String(session.presenceSource)), 0);
registry.apply({ provider: "claude", sessionId: "p1", kind: "turn_started", presenceSource: "estimated" });
registry.apply({ provider: "claude", sessionId: "p1", kind: "tool_started", tool: "Read" });
registry.apply({ provider: "claude", sessionId: "p1", kind: "tool_started", tool: "Read", presenceSource: "registered" });
registry.apply({ provider: "claude", sessionId: "hook-only", kind: "turn_started" });
assert.deepEqual(records, ["estimated", "estimated", "registered", "undefined"]);
assert.equal(JSON.stringify(registry.snapshot().find(s => s.sessionId === "p1")).includes("registered"), true);

rmSync(temp, { recursive: true, force: true });
console.log("PRESENCE PASS: live/dead/reused pid, torn JSON, lsof fixture, realpath dedupe, resting session kept, close ends");
