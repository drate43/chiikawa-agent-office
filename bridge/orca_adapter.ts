import { execFile } from "node:child_process";
import { resolve } from "node:path";
import { promisify } from "node:util";
import { commandKind, type Activity } from "./activity.ts";

const execFileAsync = promisify(execFile);
const PROJECT_PATH = resolve(process.env.CHIIKAWA_ORCA_PROJECT_PATH?.trim()
  || "/Users/ymkim/Desktop/playground/chiikawa_agent_office");
const CLI_TIMEOUT_MS = 2000;
const MAX_RUN_PAGES = 2;
const MAX_SCANNED_RUNS = 20;
const MAX_MATCHED_RUNS = 10;
const MAX_WORKER_PAGES = 2;
const MAX_WORKERS_PER_RUN = 20;
const TRANSCRIPT_READ_INTERVAL_MS = 12000;
const ACTIVITY_MAX_AGE_MS = 60000;
const TRANSCRIPT_PAGE_SIZE = 50;

type JsonObject = Record<string, unknown>;
export type OrcaTask = { id: string; title: string | null; status: string; parentId: string | null };
export type OrcaWorker = {
  dispatchId: string; taskId: string | null; agent: string | null;
  workerState: string; dispatchStatus: string; outcome: string;
  activity: string; activityEvidence?: { source: "official_worker_transcript"; tool: string; confidence?: "explicit" | "heuristic" } | null;
  parentDispatchId: string | null; lastEventAt: number | null;
  attentionCategories: string[]; requiresAction: boolean;
};
export type OrcaRun = { id: string; objective: string | null; derivedStatus: string; tasks: OrcaTask[]; workers: OrcaWorker[] };
export type OrcaSnapshot = { type: "orca_snapshot"; runs: OrcaRun[]; connection: "connected" | "disconnected" };
export type OrcaCli = (args: string[]) => Promise<unknown>;

const object = (value: unknown): JsonObject => value !== null && typeof value === "object" && !Array.isArray(value) ? value as JsonObject : {};
const string = (value: unknown): string | null => typeof value === "string" ? value : null;
const rows = (value: unknown): unknown[] => Array.isArray(value) ? value : [];
const field = (value: unknown, key: string): unknown => object(value)[key];

function toolActivity(block: unknown): { activity: Activity; confidence?: "explicit" | "heuristic" } {
  const name = string(field(block, "name")) ?? "";
  if (/^(read|glob|grep|search|websearch|webfetch|imageview)$/i.test(name)) return { activity: "researching", confidence: "explicit" };
  if (/^(edit|write|multiedit|notebookedit|apply_patch|filechange|diff)$/i.test(name)) return { activity: "coding", confidence: "explicit" };
  if (/^(todowrite|enterplanmode|exitplanmode|plan)$/i.test(name)) return { activity: "planning", confidence: "explicit" };
  if (/review/i.test(name)) return { activity: "reviewing", confidence: "explicit" };
  if (/^(shell|bash|commandexecution|exec_command)$/i.test(name)) {
    const input = field(block, "input");
    const command = string(field(input, "command")) ?? string(field(input, "cmd")) ?? "";
    const kind = commandKind(command);
    if (kind === "test") return { activity: "testing", confidence: "heuristic" };
    if (kind === "debug") return { activity: "debugging", confidence: "heuristic" };
    if (kind === "read") return { activity: "researching", confidence: "heuristic" };
  }
  return { activity: "unknown" };
}

function safeToolName(name: string): string {
  if (/review/i.test(name)) return "review";
  return /^(read|glob|grep|search|websearch|webfetch|imageview|edit|write|multiedit|notebookedit|apply_patch|filechange|diff|todowrite|enterplanmode|exitplanmode|plan|shell|bash|commandexecution|exec_command)$/i.test(name)
    ? name.toLowerCase() : "unknown";
}

function isOrcaHousekeeping(block: unknown): boolean {
  const name = string(field(block, "name")) ?? "";
  if (!/^(shell|bash|commandexecution|exec_command)$/i.test(name)) return false;
  const input = field(block, "input");
  const command = string(field(input, "command")) ?? string(field(input, "cmd")) ?? "";
  return /\borca\s+orchestration\s+(check|ask|reply|send)\b/.test(command);
}

export const officialOrcaCli: OrcaCli = async args => {
  const { stdout } = await execFileAsync("orca", ["orchestration", ...args, "--json"], {
    timeout: CLI_TIMEOUT_MS, maxBuffer: 2 * 1024 * 1024,
  });
  const reply = JSON.parse(stdout) as unknown;
  if (field(reply, "ok") !== true) throw Error("Orca CLI reported failure");
  return field(reply, "result");
};

function hasProjectPath(spec: unknown): boolean {
  if (typeof spec !== "string") return false;
  let start = spec.indexOf(PROJECT_PATH);
  while (start !== -1) {
    const next = spec[start + PROJECT_PATH.length];
    if (next === undefined || /[\s/'"`:,;)}\]]/.test(next) ||
      (next === "." && (spec[start + PROJECT_PATH.length + 1] === undefined || /\s/.test(spec[start + PROJECT_PATH.length + 1])))) return true;
    start = spec.indexOf(PROJECT_PATH, start + 1);
  }
  return false;
}

function derivedStatus(tasks: OrcaTask[]): string {
  if (tasks.length === 0) return "unknown";
  if (tasks.every(task => task.status === "completed")) return "completed";
  if (tasks.some(task => task.status === "failed")) return "failed";
  if (tasks.some(task => ["dispatched", "in_progress", "running"].includes(task.status))) return "active";
  return "unknown";
}

export class OrcaAdapter {
  private readonly onChange: (snapshot: OrcaSnapshot) => void;
  private readonly onObservation: (snapshot: OrcaSnapshot) => void;
  private readonly cli: OrcaCli;
  private snapshotValue: OrcaSnapshot = { type: "orca_snapshot", runs: [], connection: "disconnected" };
  private agentCache = new Map<string, { agent: string | null; parentDispatchId: string | null }>();
  private transcriptCache = new Map<string, { cursor: string | null; sourceIdentity: string | null; checkedAt: number;
    activity: Activity; activityEvidence: OrcaWorker["activityEvidence"]; lastEventAt: number | null }>();
  private polling = false;
  private timer: NodeJS.Timeout | null = null;

  constructor(onChange: (snapshot: OrcaSnapshot) => void, cli: OrcaCli = officialOrcaCli,
    onObservation: (snapshot: OrcaSnapshot) => void = () => {}) {
    this.onChange = onChange;
    this.cli = cli;
    this.onObservation = onObservation;
  }

  snapshot(): OrcaSnapshot { return this.snapshotValue; }

  start(): void {
    if (this.timer) return;
    void this.poll();
    this.timer = setInterval(() => void this.poll(), 4000);
  }

  close(): void {
    if (this.timer) clearInterval(this.timer);
    this.timer = null;
  }

  async poll(): Promise<void> {
    if (this.polling) return;
    this.polling = true;
    try {
      const runRows: unknown[] = [];
      let cursor: string | null = null;
      for (let page = 0; page < MAX_RUN_PAGES; page += 1) {
        const result = await this.cli(["run-list", "--limit", "100", ...(cursor ? ["--cursor", cursor] : [])]);
        if (!Array.isArray(field(result, "runs"))) throw Error("Invalid Orca run-list response");
        runRows.push(...rows(field(result, "runs")));
        cursor = string(field(result, "nextCursor"));
        if (!cursor) break;
      }
      const runs: OrcaRun[] = [];
      for (const rawRun of runRows.slice(0, MAX_SCANNED_RUNS)) {
        const id = string(field(rawRun, "id"));
        if (!id) continue;
        const taskResult = await this.cli(["task-list", "--run", id]);
        if (!Array.isArray(field(taskResult, "tasks"))) throw Error("Invalid Orca task-list response");
        const taskRows = rows(field(taskResult, "tasks"));
        const projectTaskIds = new Set(taskRows.filter(task => hasProjectPath(field(task, "spec")))
          .map(task => string(field(task, "id"))).filter((id): id is string => id !== null));
        let addedChild = true;
        while (addedChild) {
          addedChild = false;
          for (const task of taskRows) {
            const id = string(field(task, "id"));
            const parentId = string(field(task, "parent_id"));
            if (id && parentId && projectTaskIds.has(parentId) && !projectTaskIds.has(id)) {
              projectTaskIds.add(id);
              addedChild = true;
            }
          }
        }
        const projectTasks = taskRows.filter(task => projectTaskIds.has(string(field(task, "id")) ?? ""));
        if (projectTasks.length === 0) continue;
        const tasks: OrcaTask[] = projectTasks.flatMap(task => {
          const taskId = string(field(task, "id"));
          return taskId ? [{ id: taskId, title: string(field(task, "task_title")) ?? string(field(task, "display_name")),
            status: string(field(task, "status")) ?? "unknown", parentId: string(field(task, "parent_id")) }] : [];
        }).sort((a, b) => a.id.localeCompare(b.id));
        const taskIds = new Set(tasks.map(task => task.id));
        const workerRows: unknown[] = [];
        let workerCursor: string | null = null;
        for (let page = 0; page < MAX_WORKER_PAGES; page += 1) {
          const result = await this.cli(["worker-list", "--run", id, "--include-remote", "--limit", "100", ...(workerCursor ? ["--cursor", workerCursor] : [])]);
          if (!Array.isArray(field(result, "workers"))) throw Error("Invalid Orca worker-list response");
          workerRows.push(...rows(field(result, "workers")));
          workerCursor = string(field(field(result, "page"), "nextCursor"));
          if (!workerCursor) break;
        }
        const workers: OrcaWorker[] = [];
        for (const rawWorker of workerRows.filter(worker => taskIds.has(string(field(worker, "taskId")) ?? "")).slice(0, MAX_WORKERS_PER_RUN)) {
          const dispatchId = string(field(rawWorker, "dispatchId"));
          if (!dispatchId) continue;
          let details = this.agentCache.get(dispatchId);
          if (!details) {
            const shown = await this.cli(["worker-show", "--dispatch", dispatchId]);
            const worker = field(shown, "worker");
            const dispatch = field(shown, "dispatch");
            details = { agent: string(field(field(worker, "startOptions"), "agent")),
              parentDispatchId: string(field(dispatch, "creatorDispatchId")) };
            this.agentCache.set(dispatchId, details);
          }
          const projection = field(rawWorker, "projection");
          const attention = field(projection, "attention");
          const active = string(field(rawWorker, "workerState")) === "ready" &&
            string(field(rawWorker, "dispatchStatus")) === "dispatched";
          let transcript = this.transcriptCache.get(dispatchId);
          const now = Date.now();
          if (active && (!transcript || now - transcript.checkedAt >= TRANSCRIPT_READ_INTERVAL_MS)) {
            const cursor = transcript?.cursor ?? null;
            let read: unknown;
            try {
              read = await this.cli(["worker-read", "--dispatch", dispatchId, "--source", "auto",
                "--limit", String(TRANSCRIPT_PAGE_SIZE), ...(cursor ? ["--cursor", cursor] : [])]);
            } catch (error) {
              if (transcript) transcript.cursor = null;
              throw error;
            }
            const readStatus = string(field(field(read, "status"), "liveness"));
            if (string(field(read, "source")) === "transcript" && readStatus !== "exited" && readStatus !== "unverifiable") {
              const messagesValue = field(field(read, "transcript"), "messages");
              if (!Array.isArray(messagesValue)) throw Error("Invalid Orca worker-read transcript response");
              const messages = rows(messagesValue);
              const sourceIdentity = string(field(read, "sourceIdentity"));
              const sameSource = transcript?.sourceIdentity === sourceIdentity;
              transcript = { cursor: string(field(read, "cursor")), sourceIdentity, checkedAt: now,
                activity: sameSource ? transcript?.activity ?? "unknown" : "unknown",
                activityEvidence: sameSource ? transcript?.activityEvidence ?? null : null,
                lastEventAt: sameSource ? transcript?.lastEventAt ?? null : null };
              for (const message of messages) {
                if (string(field(message, "role")) !== "assistant") continue;
                const timestamp = field(message, "timestamp");
                if (typeof timestamp !== "number" || !Number.isFinite(timestamp)) continue;
                for (const block of rows(field(message, "blocks"))) {
                  if (string(field(block, "type")) !== "tool-call") continue;
                  const { activity, confidence } = toolActivity(block);
                  if (activity === "unknown" && isOrcaHousekeeping(block)) continue;
                  transcript.activity = activity;
                  transcript.activityEvidence = activity === "unknown" ? null : {
                    source: "official_worker_transcript", tool: safeToolName(string(field(block, "name")) ?? ""), confidence };
                  transcript.lastEventAt = activity === "unknown" ? null : timestamp;
                }
              }
            } else {
              transcript = { cursor: null, sourceIdentity: null, checkedAt: now,
                activity: "unknown", activityEvidence: null, lastEventAt: null };
            }
            this.transcriptCache.set(dispatchId, transcript);
          }
          const recent = active && transcript?.lastEventAt !== null && transcript?.lastEventAt !== undefined &&
            now - transcript.lastEventAt <= ACTIVITY_MAX_AGE_MS;
          workers.push({ dispatchId, taskId: string(field(rawWorker, "taskId")), agent: details.agent,
            workerState: string(field(rawWorker, "workerState")) ?? "unknown",
            dispatchStatus: string(field(rawWorker, "dispatchStatus")) ?? "unknown",
            outcome: string(field(projection, "outcome")) ?? "unknown",
            activity: recent ? transcript!.activity : "unknown",
            activityEvidence: recent ? transcript!.activityEvidence : null,
            parentDispatchId: details.parentDispatchId,
            lastEventAt: recent ? transcript!.lastEventAt : null,
            attentionCategories: rows(field(attention, "categories")).filter((category): category is string => typeof category === "string"),
            requiresAction: field(attention, "requiresAction") === true });
        }
        workers.sort((a, b) => a.dispatchId.localeCompare(b.dispatchId));
        runs.push({ id, objective: string(field(rawRun, "objective")), derivedStatus: derivedStatus(tasks), tasks, workers });
        if (runs.length >= MAX_MATCHED_RUNS) break;
      }
      runs.sort((a, b) => a.id.localeCompare(b.id));
      this.update({ type: "orca_snapshot", runs, connection: "connected" });
    } catch {
      this.update({ ...this.snapshotValue, connection: "disconnected" });
    } finally {
      this.polling = false;
    }
  }

  private update(next: OrcaSnapshot): void {
    this.onObservation(next);
    if (JSON.stringify(next) === JSON.stringify(this.snapshotValue)) return;
    this.snapshotValue = next;
    this.onChange(next);
  }
}
