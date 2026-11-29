import { eventConfidence, isEditingTool, resolveActivity, type Activity, type Confidence, type Lifecycle, type PresenceSource, type SafeEvent } from "./activity.ts";
import { advanceTaskProgress, type TaskProgress } from "./task_progress.ts";

export type Session = { key: string; provider: string; sessionId: string; threadId?: string; turnId?: string;
  agentId?: string; parentAgentId?: string; agentType?: string; projectName?: string;
  state: Activity; currentActivity: Activity; lifecycle: Lifecycle; connected: boolean;
  connectionStatus: "connected" | "disconnected"; lastEvent: string; lastEventAt: number;
  eventSequence: number; updatedAt: number; testResult?: "passed" | "failed"; presenceSource?: PresenceSource;
  activitySource?: { event: string; provider: "claude" | "codex"; sessionId: string; observedAt?: number; confidence?: Confidence };
  taskProgress: TaskProgress };

export class SessionRegistry {
  private sessions = new Map<string, Session>();
  private pending = new Map<string, NodeJS.Timeout>();
  private seen = new Map<string, Set<string>>();
  private commands = new Map<string, Map<string, string>>();
  private activeTurns = new Map<string, string>();
  private failedTestTurns = new Map<string, string>();
  private closedTurns = new Set<string>();
  private emit: (session: Session) => void;
  private endGraceMs: number;
  constructor(emit: (session: Session) => void, endGraceMs = 15000) {
    this.emit = emit; this.endGraceMs = endGraceMs;
  }

  apply(event: SafeEvent): Activity | null {
    if (!/^[\w.:-]{1,160}$/.test(event.sessionId)) return null;
    const key = `${event.provider}:${event.sessionId}`;
    const previous = this.sessions.get(key);
    if (event.kind === "wait_resolved" && (previous?.lifecycle !== "waiting"
      || !["approval", "input_required"].includes(previous.lastEvent) || this.pending.has(key))) return null;
    if (event.kind === "session_end" && !previous) return null;
    // A transcript can flush its final idle line after process presence has ended.
    if (event.kind === "session_idle" && (previous?.lifecycle === "disconnected" || this.pending.has(key))) return null;
    const time = Number.isFinite(event.time) ? Number(event.time) : Date.now();
    if (previous && time < previous.lastEventAt) return null;
    // One Claude completion per turn: the hook Stop and the log-inferred completion can both arrive.
    if (event.provider === "claude") {
      if (event.kind === "turn_completed") { if (this.closedTurns.has(key)) return null; this.closedTurns.add(key); }
      else if (["plan", "tool_started", "turn_started", "approval", "input_required", "session_started"].includes(event.kind)) this.closedTurns.delete(key);
    }
    if (event.eventId) {
      const ids = this.seen.get(key) ?? new Set<string>();
      const marker = `${event.kind}:${event.eventId}`;
      if (ids.has(marker)) return null;
      ids.add(marker);
      if (ids.size > 100) ids.delete(ids.values().next().value!);
      this.seen.set(key, ids);
    }
    if (event.kind === "tool_started" && event.eventId && event.commandKind) {
      const commands = this.commands.get(key) ?? new Map<string, string>();
      commands.set(event.eventId, event.commandKind);
      if (commands.size > 100) commands.delete(commands.keys().next().value!);
      this.commands.set(key, commands);
    }
    const startedKind = event.eventId ? this.commands.get(key)?.get(event.eventId) : undefined;
    if (event.eventId && event.kind !== "tool_started") this.commands.get(key)?.delete(event.eventId);
    const testResult = event.kind === "tool_completed" || event.kind === "tool_failed"
      ? (event.commandKind ?? startedKind) === "test" && typeof event.success === "boolean"
        ? event.success ? "passed" : "failed" : undefined
      : undefined;
    if (event.provider === "codex") {
      const activeTurn = this.activeTurns.get(key);
      if (event.kind === "turn_started" || event.kind === "session_started") {
        this.failedTestTurns.delete(key);
        if (event.turnId) this.activeTurns.set(key, event.turnId);
        else this.activeTurns.delete(key);
      } else if (event.turnId && event.turnId !== activeTurn) {
        this.failedTestTurns.delete(key);
        this.activeTurns.set(key, event.turnId);
      }
    }
    const currentTurn = event.turnId ?? this.activeTurns.get(key);
    const contextualDebugging = event.provider === "codex" && event.kind === "tool_started"
      && isEditingTool(event.tool) && !!currentTurn && this.failedTestTurns.get(key) === currentTurn;
    if (testResult === "failed" && event.provider === "codex" && currentTurn) this.failedTestTurns.set(key, currentTurn);
    else if (testResult === "passed" || ["turn_completed", "turn_failed", "turn_interrupted", "session_idle", "session_end"].includes(event.kind))
      this.failedTestTurns.delete(key);
    if (["turn_completed", "turn_failed", "turn_interrupted", "session_idle", "session_end"].includes(event.kind))
      this.activeTurns.delete(key);
    const pending = this.pending.get(key);
    if (pending) { clearTimeout(pending); this.pending.delete(key); }
    const observedActivity = contextualDebugging ? "debugging" : resolveActivity(event);
    // Codex 0.163 emits the explicit idle status just BEFORE turn/completed.
    // Preserve only that same turn's observed runtime status, never infer idle.
    const preserveIdle = event.provider === "codex" && event.kind === "turn_completed"
      && previous?.lastEvent === "session_idle" && !!event.turnId && event.turnId === previous.turnId;
    const state = preserveIdle ? previous.state : observedActivity ?? previous?.state ?? "unknown";
    const activitySource = preserveIdle ? undefined : observedActivity === null ? previous?.activitySource
      : event.provider !== "mock" && !["unknown", "idle"].includes(observedActivity)
        ? { event: event.kind, provider: event.provider, sessionId: event.sessionId,
          ...(Number.isFinite(event.time) ? { observedAt: event.time } : {}),
          ...(contextualDebugging ? { confidence: "heuristic" as const }
            : eventConfidence(event) ? { confidence: eventConfidence(event) } : {}) }
        : undefined;
    const lifecycle: Lifecycle = preserveIdle ? "waiting" : event.kind === "session_end" ? "disconnected"
      : event.kind === "turn_completed" ? "completed"
      : event.kind === "turn_failed" ? "failed"
      : event.kind === "turn_interrupted" ? "interrupted"
      : event.kind === "approval" || event.kind === "input_required" || event.kind === "session_idle" ? "waiting"
      : event.kind === "tool_completed" ? previous?.lifecycle ?? "running" : "running";
    const next: Session = {
      key, provider: event.provider, sessionId: event.sessionId,
      threadId: event.threadId ?? previous?.threadId, turnId: event.turnId ?? previous?.turnId,
      agentId: event.agentId ?? previous?.agentId, parentAgentId: event.parentAgentId ?? previous?.parentAgentId,
      agentType: event.agentType ?? previous?.agentType,
      projectName: event.projectName ?? previous?.projectName,
      state, currentActivity: state, lifecycle, connected: lifecycle !== "disconnected",
      connectionStatus: lifecycle === "disconnected" ? "disconnected" : "connected",
      lastEvent: preserveIdle ? "session_idle" : event.kind, lastEventAt: preserveIdle ? previous.lastEventAt : time, eventSequence: (previous?.eventSequence ?? 0) + 1,
      ...(activitySource ? { activitySource } : {}),
      ...(testResult ? { testResult } : {}),
      ...((event.presenceSource ?? previous?.presenceSource) ? { presenceSource: event.presenceSource ?? previous?.presenceSource } : {}),
      updatedAt: Date.now(),
      taskProgress: advanceTaskProgress(previous?.taskProgress, event, preserveIdle ? "completed" : state, preserveIdle ? "completed" : lifecycle, time,
        ["turn_completed", "turn_failed", "turn_interrupted", "session_idle"].includes(previous?.lastEvent ?? "")),
    };
    const commit = () => { this.sessions.set(key, next); this.pending.delete(key); this.emit(next); };
    if (event.kind === "session_end" && previous?.lifecycle === "completed" && this.endGraceMs > 0)
      this.pending.set(key, setTimeout(commit, this.endGraceMs));
    else commit();
    return observedActivity;
  }

  snapshot(): Session[] { return [...this.sessions.values()].filter(session => session.connected); }
  close(): void { for (const timer of this.pending.values()) clearTimeout(timer); this.pending.clear(); }
}
