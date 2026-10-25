import { mkdirSync, readFileSync, renameSync, writeFileSync, existsSync } from "node:fs";
import { dirname } from "node:path";
import type { OrcaSnapshot } from "./orca_adapter.ts";

export type OrcaHistoryEntry = {
  entityType: "run" | "task" | "worker";
  runId: string; taskId: string | null; dispatchId: string | null; agent: string | null;
  eventType: "first_observed" | "state_changed";
  lifecycle: string; workerState: string | null; outcome: string | null;
  observedAt: null; receivedAt: string; lastReceivedAt: string; source: "orca";
};
export type OrcaPollingGap = { startedAt: string; endedAt: string | null };
export type OrcaHistorySnapshot = { entries: OrcaHistoryEntry[]; pollingGaps: OrcaPollingGap[] };

const terminal = new Set(["completed", "succeeded", "failed", "cancelled", "canceled"]);
const progress = (value: string | null): number => {
  if (value === null || value === "unknown") return 0;
  if (["pending", "queued", "ready"].includes(value)) return 1;
  if (["dispatched", "starting"].includes(value)) return 2;
  if (["active", "in_progress", "running", "blocked"].includes(value)) return 3;
  return terminal.has(value) ? 4 : 0;
};
const key = (entry: OrcaHistoryEntry): string => `${entry.entityType}:${entry.runId}:${entry.taskId ?? ""}:${entry.dispatchId ?? ""}`;
const signature = (entry: OrcaHistoryEntry): string => JSON.stringify([entry.lifecycle, entry.workerState, entry.outcome, entry.agent]);
const id = (value: unknown): string | null => typeof value === "string" && /^[\w.:-]{1,160}$/.test(value) ? value : null;
const status = (value: unknown): string | null => typeof value === "string" && /^[a-z_]{1,40}$/.test(value) ? value : null;
const time = (value: unknown): string | null => typeof value === "string" && /^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$/.test(value) ? value : null;

function storedEntry(value: unknown): OrcaHistoryEntry | null {
  if (value === null || typeof value !== "object" || Array.isArray(value)) return null;
  const row = value as Record<string, unknown>;
  const entityType = row.entityType;
  if (entityType !== "run" && entityType !== "task" && entityType !== "worker") return null;
  const runId = id(row.runId);
  const taskId = id(row.taskId);
  const dispatchId = id(row.dispatchId);
  const receivedAt = time(row.receivedAt);
  const lifecycle = status(row.lifecycle);
  if (!runId || !receivedAt || !lifecycle || (entityType !== "run" && !taskId) || (entityType === "worker" && !dispatchId)) return null;
  return { entityType, runId, taskId: entityType === "run" ? null : taskId,
    dispatchId: entityType === "worker" ? dispatchId : null,
    agent: entityType === "worker" ? status(row.agent) : null,
    eventType: row.eventType === "state_changed" ? "state_changed" : "first_observed",
    lifecycle, workerState: entityType === "worker" ? status(row.workerState) : null,
    outcome: entityType === "worker" ? status(row.outcome) : null,
    observedAt: null, receivedAt, lastReceivedAt: time(row.lastReceivedAt) ?? receivedAt, source: "orca" };
}

function storedGap(value: unknown): OrcaPollingGap | null {
  if (value === null || typeof value !== "object" || Array.isArray(value)) return null;
  const row = value as Record<string, unknown>;
  const startedAt = time(row.startedAt);
  if (!startedAt) return null;
  return { startedAt, endedAt: time(row.endedAt) };
}

export class OrcaHistory {
  private entries: OrcaHistoryEntry[] = [];
  private gaps: OrcaPollingGap[] = [];
  private readonly path: string;
  private readonly limit: number;
  private readonly now: () => Date;

  constructor(path: string, limit = 200, now: () => Date = () => new Date()) {
    this.path = path;
    this.limit = Math.max(1, Math.min(1000, Math.trunc(Number.isFinite(limit) ? limit : 200)));
    this.now = now;
    if (existsSync(path)) {
      const stored = JSON.parse(readFileSync(path, "utf8")) as Partial<OrcaHistorySnapshot>;
      if (Array.isArray(stored.entries)) this.entries = stored.entries.map(storedEntry).filter((entry): entry is OrcaHistoryEntry => entry !== null).slice(-this.limit);
      if (Array.isArray(stored.pollingGaps)) this.gaps = stored.pollingGaps.map(storedGap).filter((gap): gap is OrcaPollingGap => gap !== null).slice(-this.limit);
      // A restart itself leaves an interval in which Orca was not polled.
      const last = this.entries.at(-1)?.lastReceivedAt;
      if (last && this.gaps.at(-1)?.endedAt === null) return;
      if (last) this.gaps.push({ startedAt: last, endedAt: null });
    }
  }

  snapshot(): OrcaHistorySnapshot {
    return { entries: this.entries.map(entry => ({ ...entry })), pollingGaps: this.gaps.map(gap => ({ ...gap })) };
  }

  observe(snapshot: OrcaSnapshot): boolean {
    const receivedAt = this.now().toISOString();
    if (snapshot.connection === "disconnected") {
      if (this.gaps.at(-1)?.endedAt !== null) {
        this.gaps.push({ startedAt: receivedAt, endedAt: null });
        this.gaps = this.gaps.slice(-this.limit);
        this.save();
        return true;
      }
      return false;
    }
    let changed = false;
    const openGap = this.gaps.at(-1);
    if (openGap && openGap.endedAt === null) { openGap.endedAt = receivedAt; changed = true; }
    const candidates: OrcaHistoryEntry[] = [];
    for (const run of snapshot.runs) {
      const base = { runId: run.id, observedAt: null, receivedAt, lastReceivedAt: receivedAt, source: "orca" as const,
        eventType: "first_observed" as const };
      candidates.push({ ...base, entityType: "run", taskId: null, dispatchId: null, agent: null,
        lifecycle: run.derivedStatus, workerState: null, outcome: null });
      for (const task of run.tasks) candidates.push({ ...base, entityType: "task", taskId: task.id,
        dispatchId: null, agent: null, lifecycle: task.status, workerState: null, outcome: null });
      for (const worker of run.workers) candidates.push({ ...base, entityType: "worker", taskId: worker.taskId,
        dispatchId: worker.dispatchId, agent: worker.agent, lifecycle: worker.dispatchStatus,
        workerState: worker.workerState, outcome: worker.outcome });
    }
    for (const candidate of candidates) {
      let previous: OrcaHistoryEntry | undefined;
      for (let index = this.entries.length - 1; index >= 0; index -= 1) {
        if (key(this.entries[index]) === key(candidate)) { previous = this.entries[index]; break; }
      }
      if (previous && terminal.has(previous.outcome ?? previous.lifecycle) &&
        signature(previous) !== signature(candidate)) continue;
      if (previous && Math.max(progress(candidate.lifecycle), progress(candidate.outcome), progress(candidate.workerState)) <
        Math.max(progress(previous.lifecycle), progress(previous.outcome), progress(previous.workerState))) continue;
      if (previous && signature(previous) === signature(candidate)) {
        if (previous.lastReceivedAt !== receivedAt) { previous.lastReceivedAt = receivedAt; changed = true; }
        continue;
      }
      this.entries.push({ ...candidate, eventType: previous ? "state_changed" : "first_observed" });
      changed = true;
    }
    if (changed) {
      this.entries = this.entries.slice(-this.limit);
      this.save();
    }
    return changed;
  }

  private save(): void {
    mkdirSync(dirname(this.path), { recursive: true, mode: 0o700 });
    const temp = `${this.path}.${process.pid}.tmp`;
    writeFileSync(temp, JSON.stringify(this.snapshot()), { mode: 0o600 });
    renameSync(temp, this.path);
  }
}
