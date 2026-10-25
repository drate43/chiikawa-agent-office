import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { tmpdir } from "node:os";
import { OrcaHistory } from "./orca_history.ts";
import type { OrcaSnapshot } from "./orca_adapter.ts";

const dir = mkdtempSync(join(tmpdir(), "orca-history-"));
const path = join(dir, "history.json");
let tick = 0;
const now = () => new Date(Date.UTC(2026, 9, 24, 0, 0, tick++));
const worker = (dispatchId: string, taskId: string) => ({ dispatchId, taskId, agent: "codex",
  workerState: "ready", dispatchStatus: "dispatched", outcome: "in_progress", activity: "unknown",
  parentDispatchId: null, lastEventAt: null, attentionCategories: [], requiresAction: false });
const initial: OrcaSnapshot = { type: "orca_snapshot", connection: "connected", runs: [{
  id: "run_1", objective: "secret objective", derivedStatus: "active",
  tasks: [{ id: "task_1", title: "private task", status: "dispatched", parentId: null },
    { id: "task_2", title: "private task", status: "dispatched", parentId: null }],
  workers: [worker("dispatch_1", "task_1"), worker("dispatch_2", "task_2")],
}] };

try {
  const history = new OrcaHistory(path, 20, now);
  assert.equal(history.observe(initial), true);
  assert.equal(history.snapshot().entries.length, 5);
  assert.deepEqual(history.snapshot().entries.filter(entry => entry.entityType === "worker")
    .map(entry => entry.dispatchId), ["dispatch_1", "dispatch_2"]);
  const first = history.snapshot().entries[0].receivedAt;
  assert.equal(history.observe(initial), true, "duplicate observation extends the observation interval");
  assert.equal(history.snapshot().entries.length, 5, "duplicate snapshot adds no transition");
  assert.equal(history.snapshot().entries[0].receivedAt, first);
  assert.notEqual(history.snapshot().entries[0].lastReceivedAt, first);

  const running: OrcaSnapshot = structuredClone(initial);
  running.runs[0].tasks[0].status = "in_progress";
  history.observe(running);
  history.observe(initial);
  assert.equal(history.snapshot().entries.length, 6, "dispatched cannot regress an active task");

  const settled: OrcaSnapshot = structuredClone(initial);
  settled.runs[0].tasks[0].status = "completed";
  settled.runs[0].tasks[1].status = "failed";
  settled.runs[0].derivedStatus = "failed";
  Object.assign(settled.runs[0].workers[0], { workerState: "settled", dispatchStatus: "completed", outcome: "succeeded" });
  Object.assign(settled.runs[0].workers[1], { workerState: "settled", dispatchStatus: "completed", outcome: "failed" });
  history.observe(settled);
  assert.deepEqual(history.snapshot().entries.filter(entry => entry.entityType === "worker" && entry.eventType === "state_changed")
    .map(entry => entry.outcome), ["succeeded", "failed"]);
  history.observe(initial);
  assert.equal(history.snapshot().entries.length, 11, "older active projection cannot regress terminal state");
  const cancelled: OrcaSnapshot = structuredClone(initial);
  cancelled.runs[0].workers.push({ ...worker("dispatch_3", "task_2"), outcome: "cancelled", workerState: "settled", dispatchStatus: "cancelled" });
  history.observe(cancelled);
  assert.equal(history.snapshot().entries.find(entry => entry.dispatchId === "dispatch_3")?.outcome, "cancelled");

  history.observe({ ...initial, connection: "disconnected" });
  const openGap = history.snapshot().pollingGaps.at(-1);
  assert.equal(openGap?.endedAt, null);
  history.observe(settled);
  assert.ok(history.snapshot().pollingGaps.at(-1)?.endedAt);
  assert.equal(history.snapshot().entries.length, 12, "connection recovery invents no state transition");
  assert.equal(statSync(path).mode & 0o777, 0o600);
  const disk = readFileSync(path, "utf8");
  for (const secret of ["objective", "private", "activity", "attention", "spec", "sessionId", "prompt", "token"]) {
    assert.equal(disk.includes(secret), false, `${secret} must not persist`);
  }
  const restored = new OrcaHistory(path, 20, now);
  assert.equal(restored.snapshot().entries.length, 12);
  assert.equal(restored.snapshot().pollingGaps.at(-1)?.endedAt, null, "restart opens an observation gap");
  restored.observe(settled);
  assert.equal(restored.snapshot().entries.length, 12);
  assert.ok(restored.snapshot().pollingGaps.at(-1)?.endedAt);

  const tampered = JSON.parse(readFileSync(path, "utf8")) as { entries: Array<Record<string, unknown>>; pollingGaps: unknown[] };
  tampered.entries[0].prompt = "private prompt";
  tampered.entries[0].observedAt = "invented time";
  tampered.entries[0].source = "untrusted";
  writeFileSync(path, JSON.stringify(tampered));
  const sanitized = new OrcaHistory(path, 20, now).snapshot();
  assert.equal(sanitized.entries.length, 12);
  assert.equal(JSON.stringify(sanitized).includes("private prompt"), false, "persisted data must be sanitized again on load");
  assert.equal(sanitized.entries[0].observedAt, null);
  assert.equal(sanitized.entries[0].source, "orca");

  const capped = new OrcaHistory(join(dir, "capped.json"), 3, now);
  capped.observe(initial);
  assert.equal(capped.snapshot().entries.length, 3);
  capped.observe({ ...initial, connection: "disconnected" });
  capped.observe(initial);
  assert.ok(capped.snapshot().entries.length <= 3);
  assert.ok(capped.snapshot().pollingGaps.length <= 3);
  console.log("Orca history tests passed");
} finally {
  rmSync(dir, { recursive: true, force: true });
}
