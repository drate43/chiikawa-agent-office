import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { OrcaAdapter, type OrcaCli, type OrcaSnapshot } from "./orca_adapter.ts";

const fixture = JSON.parse(readFileSync(new URL("./fixtures/orca.json", import.meta.url), "utf8")) as Record<string, unknown>;

function setup(missingProvider = false, initialRead: unknown = { source: "transcript", cursor: "next-page",
  transcript: { messages: [] } }) {
  const updates: OrcaSnapshot[] = [];
  const calls: string[] = [];
  let complete = false;
  let fail = false;
  let failRead = false;
  let read = initialRead;
  const cli: OrcaCli = async args => {
    calls.push(args.join(" "));
    if (fail) throw Error("CLI unavailable");
    if (args[0] === "run-list") return fixture.runs;
    if (args[0] === "task-list") return args[2] === "run_other" ? fixture.otherTasks : complete ? fixture.completedTasks : fixture.activeTasks;
    if (args[0] === "worker-list") return complete ? fixture.completedWorkers : fixture.activeWorkers;
    if (args[0] === "worker-show") return missingProvider ? fixture.workerShowMissingProvider : fixture.workerShow;
    if (args[0] === "worker-read") {
      if (failRead) throw Error("worker-read unavailable");
      return read;
    }
    throw Error(`Unexpected command: ${args.join(" ")}`);
  };
  return { adapter: new OrcaAdapter(snapshot => updates.push(snapshot), cli), updates, calls,
    setComplete: () => { complete = true; }, setFail: (value: boolean) => { fail = value; },
    setFailRead: (value: boolean) => { failRead = value; }, setRead: (value: unknown) => { read = value; } };
}

const active = setup();
await active.adapter.poll();
assert.equal(active.updates.length, 1);
assert.equal(active.adapter.snapshot().connection, "connected");
assert.equal(active.adapter.snapshot().runs.length, 1);
assert.equal(active.adapter.snapshot().runs[0].id, "run_project");
assert.deepEqual(active.adapter.snapshot().runs[0].tasks.map(task => task.id), ["task_child", "task_one"]);
assert.deepEqual(active.adapter.snapshot().runs[0].workers.map(worker => worker.dispatchId), ["dispatch_one"]);
assert.equal(active.adapter.snapshot().runs[0].derivedStatus, "active");
assert.equal(active.adapter.snapshot().runs[0].workers[0].agent, "codex");
assert.equal(active.adapter.snapshot().runs[0].workers[0].activity, "unknown");
assert.deepEqual(active.adapter.snapshot().runs[0].workers[0].attentionCategories, ["question"]);
assert.equal(active.adapter.snapshot().runs[0].workers[0].requiresAction, true);
assert.equal(active.adapter.snapshot().runs[0].workers[0].lastEventAt, null);
assert.equal(JSON.stringify(active.adapter.snapshot()).includes("spec"), false);
assert.equal(JSON.stringify(active.adapter.snapshot()).includes("sessionId"), false);
assert.equal(active.calls.filter(call => call.startsWith("worker-show")).length, 1);
assert.equal(active.calls.filter(call => call.startsWith("worker-read")).length, 1);
assert.match(active.calls.find(call => call.startsWith("worker-read")) ?? "", /--dispatch dispatch_one --source auto --limit 50/);

await active.adapter.poll();
assert.equal(active.updates.length, 1, "duplicate poll should not broadcast");
assert.equal(active.calls.filter(call => call.startsWith("worker-show")).length, 1, "agent lookup is cached");
assert.equal(active.calls.filter(call => call.startsWith("worker-read")).length, 1, "transcript reads are throttled");

active.setComplete();
await active.adapter.poll();
assert.equal(active.updates.length, 2);
assert.equal(active.adapter.snapshot().runs[0].derivedStatus, "completed");
assert.equal(active.adapter.snapshot().runs[0].workers[0].outcome, "succeeded");
assert.equal(active.adapter.snapshot().runs[0].workers[0].requiresAction, false);
assert.equal(active.adapter.snapshot().runs[0].workers[0].lastEventAt, null);
assert.equal(active.calls.filter(call => call.startsWith("worker-read")).length, 1, "settled workers are not read");

active.setFail(true);
await active.adapter.poll();
assert.equal(active.updates.length, 3);
assert.equal(active.adapter.snapshot().connection, "disconnected");
assert.equal(active.adapter.snapshot().runs[0].workers[0].outcome, "succeeded", "CLI failure preserves prior worker state");
await active.adapter.poll();
assert.equal(active.updates.length, 3, "repeated failure should not broadcast");
active.setFail(false);
await active.adapter.poll();
assert.equal(active.updates.length, 4);
assert.equal(active.adapter.snapshot().connection, "connected");

const missing = setup(true);
await missing.adapter.poll();
assert.equal(missing.adapter.snapshot().runs[0].workers[0].agent, null);
assert.equal(JSON.stringify(missing.adapter.snapshot()).includes("sessionId"), false);

const eventTime = Date.now();
const transcript = setup(false, { source: "transcript", sourceIdentity: "private-provider-session", cursor: "opaque-cursor",
  transcript: { messages: [
    { id: "user-private", role: "user", timestamp: eventTime, blocks: [{ type: "text", text: "private prompt" }] },
    { id: "read", role: "assistant", timestamp: eventTime - 3, blocks: [{ type: "tool-call", name: "read",
      input: { path: "/private/file" }, state: "completed" }] },
    { id: "edit", role: "assistant", timestamp: eventTime - 2, blocks: [{ type: "tool-call", name: "apply_patch",
      input: { patch: "private edit" }, state: "completed" }] },
    { id: "test", role: "assistant", timestamp: eventTime - 1, blocks: [{ type: "tool-call", name: "shell",
      input: { command: "npm test --prefix bridge" }, state: "completed", exitCode: 0 },
      { type: "tool-result", output: "private output" }] }
  ] } });
await transcript.adapter.poll();
const observed = transcript.adapter.snapshot().runs[0].workers[0];
assert.equal(observed.activity, "testing");
assert.deepEqual(observed.activityEvidence, { source: "official_worker_transcript", tool: "shell", confidence: "heuristic" });
assert.equal(observed.lastEventAt, eventTime - 1);
for (const secret of ["private-provider-session", "private prompt", "private edit", "private output", "/private/file", "opaque-cursor"]) {
  assert.equal(JSON.stringify(transcript.adapter.snapshot()).includes(secret), false);
}
await transcript.adapter.poll();
assert.equal(transcript.updates.length, 1, "duplicate transcript poll should not broadcast");
assert.equal(transcript.calls.filter(call => call.startsWith("worker-read")).length, 1);
transcript.setComplete();
await transcript.adapter.poll();
assert.equal(transcript.adapter.snapshot().runs[0].workers[0].activity, "unknown", "settlement clears transient activity");
assert.equal(transcript.adapter.snapshot().runs[0].workers[0].activityEvidence, null);

const terminal = setup(false, { source: "terminal", terminal: { lines: ["private terminal text"] },
  status: { worker: "ready", terminal: "running", liveness: "live" } });
await terminal.adapter.poll();
assert.equal(terminal.adapter.snapshot().connection, "connected");
assert.equal(terminal.adapter.snapshot().runs[0].workers[0].activity, "unknown");
assert.equal(terminal.adapter.snapshot().runs[0].workers[0].lastEventAt, null);
assert.equal(JSON.stringify(terminal.adapter.snapshot()).includes("private terminal text"), false);

const stale = setup(false, { source: "transcript", transcript: { messages: [
  { role: "assistant", timestamp: eventTime - 120000, blocks: [{ type: "tool-call", name: "apply_patch" }] }
] } });
await stale.adapter.poll();
assert.equal(stale.adapter.snapshot().runs[0].workers[0].activity, "unknown", "old tool use is not current activity");

for (const [name, command, expected] of [
  ["read", "", "researching"],
  ["Grep", "", "researching"],
  ["apply_patch", "", "coding"],
  ["Diff", "", "coding"],
  ["shell", "lldb --version", "debugging"],
  ["shell", "rg -n activity bridge", "researching"],
  ["shell", "npm test", "testing"],
] as const) {
  const caseAdapter = setup(false, { source: "transcript", transcript: { messages: [
    { role: "assistant", timestamp: eventTime, blocks: [{ type: "tool-call", name, input: { command } }] }
  ] } });
  await caseAdapter.adapter.poll();
  assert.equal(caseAdapter.adapter.snapshot().runs[0].workers[0].activity, expected, name);
}

const exited = setup(false, { source: "transcript", status: { liveness: "exited" }, transcript: { messages: [
  { role: "assistant", timestamp: eventTime, blocks: [{ type: "tool-call", name: "apply_patch" }] }
] } });
await exited.adapter.poll();
assert.equal(exited.adapter.snapshot().runs[0].workers[0].activity, "unknown", "terminal exit cannot leave stale activity");

const noEvidence = setup(false, { source: "transcript", transcript: { messages: [
  { role: "assistant", timestamp: eventTime, blocks: [{ type: "text", text: "private reasoning" }] },
  { role: "user", timestamp: eventTime, blocks: [{ type: "tool-call", name: "apply_patch" }] }
] } });
await noEvidence.adapter.poll();
assert.equal(noEvidence.adapter.snapshot().runs[0].workers[0].activity, "unknown");
assert.equal(noEvidence.adapter.snapshot().runs[0].workers[0].activityEvidence, null);

const housekeeping = setup(false, { source: "transcript", transcript: { messages: [
  { role: "assistant", timestamp: eventTime - 2, blocks: [{ type: "tool-call", name: "read", input: { path: "safe" } }] },
  { role: "assistant", timestamp: eventTime - 1, blocks: [{ type: "tool-call", name: "shell",
    input: { command: "orca orchestration ask --question status" } }] }
] } });
await housekeeping.adapter.poll();
assert.equal(housekeeping.adapter.snapshot().runs[0].workers[0].activity, "researching",
  "Orca coordination commands must not erase the last verified work activity");
assert.equal(housekeeping.adapter.snapshot().runs[0].workers[0].lastEventAt, eventTime - 2);

const originalNow = Date.now;
let clock = originalNow();
Date.now = () => clock;
try {
  const sourceChange = setup(false, { source: "transcript", sourceIdentity: "session-a", cursor: "cursor-a",
    transcript: { messages: [{ role: "assistant", timestamp: clock, blocks: [{ type: "tool-call", name: "apply_patch" }] }] } });
  await sourceChange.adapter.poll();
  assert.equal(sourceChange.adapter.snapshot().runs[0].workers[0].activity, "coding");
  clock += 12001;
  sourceChange.setRead({ source: "transcript", sourceIdentity: "session-b", cursor: "cursor-b",
    transcript: { messages: [] } });
  await sourceChange.adapter.poll();
  assert.equal(sourceChange.adapter.snapshot().runs[0].workers[0].activity, "unknown", "provider sessions are not merged");
  assert.equal(sourceChange.adapter.snapshot().runs[0].workers[0].lastEventAt, null);
  assert.match(sourceChange.calls.at(-1) ?? "", /worker-read .*--cursor cursor-a/);
} finally {
  Date.now = originalNow;
}

const failedRead = setup();
failedRead.setFailRead(true);
await failedRead.adapter.poll();
assert.equal(failedRead.adapter.snapshot().connection, "disconnected", "worker-read failure is not a successful empty read");
failedRead.setFailRead(false);
await failedRead.adapter.poll();
assert.equal(failedRead.adapter.snapshot().connection, "connected");

console.log("Orca adapter fixture tests passed");

// Task76: only actual planning tools establish planning, never generic Task status.
for (const name of ["TodoWrite", "Plan", "EnterPlanMode", "ExitPlanMode"]) {
  const planning = setup(false, { source: "transcript", transcript: { messages: [
    { role: "assistant", timestamp: Date.now(), blocks: [
      { type: "tool-call", name, input: {}, state: "completed" },
    ] },
  ] } });
  await planning.adapter.poll();
  const worker = planning.adapter.snapshot().runs[0].workers[0];
  assert.equal(worker.activity, "planning");
  assert.deepEqual(worker.activityEvidence, { source: "official_worker_transcript", tool: name.toLowerCase(), confidence: "explicit" });
  assert.equal(worker.outcome, "in_progress", "completed planning tool is not completed worker");
}
console.log("TASK76 planning tool evidence PASS; generic Task remains unknown");
