export type Activity = "idle" | "researching" | "coding" | "planning" | "testing" | "debugging" | "reviewing" | "waiting_approval" | "unknown" | "completed";
export type Lifecycle = "running" | "waiting" | "completed" | "failed" | "interrupted" | "disconnected";
export type PlanStep = { step: string; status: "pending" | "in_progress" | "completed" | "failed" | "blocked" | "skipped" };
export type Confidence = "explicit" | "heuristic";
// Set only by the log watchers: a live registration vouches for the session, or only the log window does. Hook sessions omit it.
export type PresenceSource = "registered" | "estimated";
export type SafeEvent = { provider: "claude" | "codex" | "mock"; sessionId: string; kind: string;
  tool?: string; commandKind?: string; success?: boolean; time?: number; eventId?: string; confidence?: Confidence;
  threadId?: string; turnId?: string; agentId?: string; parentAgentId?: string; agentType?: string; projectName?: string;
  taskTitle?: string; planSteps?: PlanStep[]; presenceSource?: PresenceSource };

export const safeName = (value: unknown): value is string => typeof value === "string" && /^[\w.:-]{1,64}$/.test(value);

// Only these coarse categories leave the adapter. Paths, prompts, commands and outputs do not.
export function commandKind(command: string): string {
  if (/\b(godot .*--headless|npm (test|run test|run check)|pytest|jest|vitest|cargo test|go test|bun test|tsc --noEmit)\b/i.test(command)) return "test";
  if (/\b(lldb|gdb)\b/i.test(command)) return "debug";
  if (/\b(rg|grep|find|ls|cat|sed|head|tail)\b/i.test(command)) return "read";
  return "other";
}

// explicit: event kind or exact tool name. heuristic: command-text classifier or the opt-in log watcher.
// An adapter-set confidence (the log watcher) wins; no activity means no confidence.
export function eventConfidence(event: SafeEvent): Confidence | undefined {
  if (resolveActivity(event) === null) return undefined;
  if (event.confidence) return event.confidence;
  return event.kind === "tool_started" && event.commandKind ? "heuristic" : "explicit";
}

export function withConfidence(event: SafeEvent | null): SafeEvent | null {
  const confidence = event && eventConfidence(event);
  return event && confidence ? { ...event, confidence } : event;
}

export function isEditingTool(tool?: string): boolean {
  return /^(Edit|Write|MultiEdit|NotebookEdit|apply_patch|fileChange)$/i.test(tool ?? "");
}

export function resolveActivity(event: SafeEvent): Activity | null {
  if (event.kind === "session_end") return "idle";
  if (event.kind === "turn_completed") return "completed";
  if (event.kind === "turn_failed" || event.kind === "turn_interrupted") return "idle";
  if (event.kind === "session_idle") return "idle";
  if (event.kind === "approval" || event.kind === "input_required") return "waiting_approval";
  if (event.kind === "review") return "reviewing";
  if (event.kind === "plan") return "planning";
  if (event.kind === "turn_started" || event.kind === "session_started" || event.kind === "wait_resolved") return "unknown";
  if (event.kind === "tool_failed") return null;
  if (event.kind !== "tool_started") return null;
  if (event.commandKind === "debug") return "debugging";
  if (event.commandKind === "test") return "testing";
  if (event.commandKind === "read") return "researching";
  if (event.tool === "commandExecution") return "unknown";
  if (/^(Read|Glob|Grep|WebSearch|WebFetch|webSearch|imageView)$/i.test(event.tool ?? "")) return "researching";
  if (isEditingTool(event.tool)) return "coding";
  if (/^(TodoWrite|EnterPlanMode|ExitPlanMode|plan)$/i.test(event.tool ?? "")) return "planning";
  if (/review/i.test(event.tool ?? "")) return "reviewing";
  return "unknown";
}
