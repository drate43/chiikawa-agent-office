import type { Activity, Lifecycle, PlanStep, SafeEvent } from "./activity.ts";

export type TaskProgress = {
  taskId: string; provider: SafeEvent["provider"]; sessionId: string;
  parentAgentId: string | null; projectName: string | null; taskTitle: string | null;
  currentActivity: Activity; currentStep: string | null; steps: PlanStep[];
  completedSteps: number | null; totalSteps: number | null;
  progressType: "explicit_plan" | "event_only" | "unknown"; lifecycle: Lifecycle;
  startedAt: number; updatedAt: number; lastEventAt: number;
  latestTool: string | null; latestToolResult: "running" | "completed" | "failed" | null;
  blockedReason: string | null; connectionStatus: "connected" | "disconnected";
};

export function advanceTaskProgress(previous: TaskProgress | undefined, event: SafeEvent,
  activity: Activity, lifecycle: Lifecycle, time: number): TaskProgress {
  const newTurn = event.kind === "turn_started" && (event.turnId === undefined ||
    previous?.taskId !== `${event.provider}:${event.sessionId}:${event.turnId}`);
  const prior = newTurn ? undefined : previous;
  const steps = event.kind === "plan" && event.planSteps?.length
    ? event.planSteps.map(step => ({ ...step, status: prior?.steps.find(old => old.step === step.step)?.status === "completed"
      ? "completed" as const : step.status })) : prior?.steps ?? [];
  const latestTool = event.kind === "tool_started" ? event.tool ?? prior?.latestTool ?? null : prior?.latestTool ?? null;
  const latestToolResult = event.kind === "tool_started" ? "running"
    : event.kind === "tool_completed" ? "completed"
    : event.kind === "tool_failed" ? "failed" : prior?.latestToolResult ?? null;
  const finalLifecycle = event.kind === "session_end" && prior &&
    ["completed", "failed", "interrupted"].includes(prior.lifecycle) ? prior.lifecycle : lifecycle;
  const blockedReason = event.kind === "session_end" && finalLifecycle === "completed" ? null
    : event.kind === "approval" ? "승인 필요"
    : event.kind === "input_required" ? "입력 필요"
    : event.kind === "tool_failed" ? "도구 오류"
    : lifecycle === "failed" ? "작업 오류"
    : lifecycle === "interrupted" ? "작업 중단"
    : lifecycle === "disconnected" ? "연결 끊김" : null;
  return {
    taskId: prior?.taskId ?? `${event.provider}:${event.sessionId}:${event.turnId ?? time}`,
    provider: event.provider, sessionId: event.sessionId,
    parentAgentId: event.parentAgentId ?? previous?.parentAgentId ?? null,
    projectName: event.projectName ?? previous?.projectName ?? null,
    taskTitle: event.taskTitle ?? prior?.taskTitle ?? null,
    currentActivity: event.kind === "session_end" && finalLifecycle === "completed" ? prior?.currentActivity ?? activity : activity,
    currentStep: steps.find(step => step.status === "in_progress")?.step ?? null,
    steps, completedSteps: steps.length ? steps.filter(step => step.status === "completed").length : null,
    totalSteps: steps.length || null, progressType: steps.length ? "explicit_plan" : "event_only",
    lifecycle: finalLifecycle, startedAt: prior?.startedAt ?? time, updatedAt: Date.now(), lastEventAt: time,
    latestTool, latestToolResult, blockedReason,
    connectionStatus: lifecycle === "disconnected" ? "disconnected" : "connected",
  };
}
