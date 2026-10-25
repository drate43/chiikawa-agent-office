export type Activity = "idle" | "researching" | "coding" | "planning" | "testing" | "debugging" | "reviewing" | "waiting_approval" | "unknown" | "completed";
export type Lifecycle = "running" | "waiting" | "completed" | "failed" | "interrupted" | "disconnected";
export type PlanStep = { step: string; status: "pending" | "in_progress" | "completed" | "failed" | "blocked" | "skipped" };
export type SafeEvent = { provider: "claude" | "codex" | "mock"; sessionId: string; kind: string;
  tool?: string; commandKind?: string; success?: boolean; time?: number; eventId?: string;
  threadId?: string; turnId?: string; agentId?: string; parentAgentId?: string; projectName?: string;
  taskTitle?: string; planSteps?: PlanStep[] };

// Only these coarse categories leave the adapter. Paths, prompts, commands and outputs do not.
export function commandKind(command: string): string {
  if (/\b(godot .*--headless|npm (test|run test|run check)|pytest|jest|vitest|cargo test|go test|bun test|tsc --noEmit)\b/i.test(command)) return "test";
  if (/\b(lldb|gdb)\b/i.test(command)) return "debug";
  if (/\b(rg|grep|find|ls|cat|sed|head|tail)\b/i.test(command)) return "read";
  return "other";
}

export function resolveActivity(event: SafeEvent): Activity | null {
  if (event.kind === "session_end") return "idle";
  if (event.kind === "turn_completed") return "completed";
  if (event.kind === "turn_failed" || event.kind === "turn_interrupted") return "idle";
  if (event.kind === "session_idle") return "idle";
  if (event.kind === "approval" || event.kind === "input_required") return "waiting_approval";
  if (event.kind === "review") return "reviewing";
  if (event.kind === "plan") return "planning";
  if (event.kind === "turn_started" || event.kind === "session_started") return "unknown";
  if (event.kind === "tool_failed") return null;
  if (event.kind !== "tool_started") return null;
  if (event.commandKind === "debug") return "debugging";
  if (event.commandKind === "test") return "testing";
  if (event.commandKind === "read") return "researching";
  if (/^(Read|Glob|Grep|WebSearch|WebFetch|webSearch|imageView)$/i.test(event.tool ?? "")) return "researching";
  if (/^(Edit|Write|MultiEdit|NotebookEdit|apply_patch|fileChange)$/i.test(event.tool ?? "")) return "coding";
  if (/^(TodoWrite|EnterPlanMode|ExitPlanMode|plan)$/i.test(event.tool ?? "")) return "planning";
  if (/review/i.test(event.tool ?? "")) return "reviewing";
  return "unknown";
}
