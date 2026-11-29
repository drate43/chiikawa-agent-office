import { commandKind, safeName, withConfidence, type SafeEvent } from "./activity.ts";
import { basename } from "node:path";

export const claudeAdapter = (raw: Record<string, any>): SafeEvent | null => withConfidence(claudeEvent(raw));
export const codexAdapter = (raw: Record<string, any>): SafeEvent | null => withConfidence(codexEvent(raw));

function claudeEvent(raw: Record<string, any>): SafeEvent | null {
  const sessionId = raw.session_id;
  if (typeof sessionId !== "string" || !sessionId) return null;
  const name = raw.hook_event_name;
  const agentId = typeof raw.agent_id === "string" ? raw.agent_id : undefined;
  // agent_type is a subagent name such as "Explore"; anything that does not look like a name is dropped.
  const agentType = typeof raw.agent_type === "string" && safeName(raw.agent_type) ? raw.agent_type : undefined;
  const base = { provider: "claude" as const, sessionId: agentId ? `${sessionId}:${agentId}` : sessionId,
    agentId, parentAgentId: agentId ? sessionId : undefined, agentType,
    projectName: typeof raw.cwd === "string" ? basename(raw.cwd) : undefined, time: Date.now() };
  if (name === "SubagentStart" && agentId) return { ...base, kind: "session_started" };
  if (name === "SubagentStop" && agentId) return { ...base, kind: "session_end" };
  if (name === "SessionStart") return { ...base, kind: "session_started" };
  if (name === "SessionEnd") return { ...base, kind: "session_end" };
  if (name === "Stop") return { ...base, kind: "turn_completed", success: true };
  if ((name === "PreToolUse" || name === "PermissionRequest") && raw.tool_name === "AskUserQuestion") return { ...base, kind: "input_required",
    tool: "AskUserQuestion", eventId: typeof raw.tool_use_id === "string" ? raw.tool_use_id : undefined };
  if (name === "PermissionRequest") return { ...base, kind: "approval" };
  if (name === "PostToolUse") return { ...base, kind: "tool_completed", eventId: typeof raw.tool_use_id === "string" ? raw.tool_use_id : undefined };
  if (name === "PreToolUse" || name === "PostToolUseFailure") {
    const tool = String(raw.tool_name ?? "");
    return { ...base, kind: name === "PreToolUse" ? "tool_started" : "tool_failed", tool,
      ...(name === "PostToolUseFailure" ? { success: false } : {}),
      eventId: typeof raw.tool_use_id === "string" ? raw.tool_use_id : undefined,
      commandKind: tool === "Bash" ? commandKind(String(raw.tool_input?.command ?? "")) : undefined };
  }
  return null;
}

function codexEvent(raw: Record<string, any>): SafeEvent | null {
  const method = String(raw.method ?? raw.type ?? "");
  const params = raw.params ?? {};
  const sessionId = String(params.threadId ?? params.thread?.id ?? params.turn?.threadId ?? raw.thread_id ?? "");
  if (!sessionId) return null;
  const base = { provider: "codex" as const, sessionId, threadId: sessionId,
    turnId: typeof params.turnId === "string" ? params.turnId : typeof params.turn?.id === "string" ? params.turn.id : undefined,
    projectName: typeof params.thread?.cwd === "string" ? basename(params.thread.cwd) : undefined, time: Date.now() };
  if (method === "thread/started" || method === "thread.started") return { ...base, kind: "session_started" };
  if (method === "turn/started" || method === "turn.started") return { ...base, kind: "turn_started" };
  if (method === "turn/plan/updated") {
    const planSteps = Array.isArray(params.plan) ? params.plan
      .filter((step: any) => typeof step?.step === "string" && step.step.trim() &&
        ["pending", "inProgress", "completed"].includes(step.status))
      .map((step: any) => ({ step: step.step.slice(0, 160),
        status: step.status === "inProgress" ? "in_progress" as const : step.status })) : [];
    return { ...base, kind: "plan", planSteps };
  }
  if (method === "turn.failed") return { ...base, kind: "turn_failed", success: false };
  if (method === "turn/completed" || method === "turn.completed") {
    const status = params.turn?.status ?? raw.turn?.status;
    return { ...base, kind: status === "failed" ? "turn_failed" : status === "interrupted" ? "turn_interrupted" : "turn_completed", success: status === undefined ? true : status === "completed" };
  }
  if (method === "thread/status/changed") {
    const status = params.status ?? {};
    if (status.type === "notLoaded") return { ...base, kind: "session_end" };
    if (status.type === "systemError") return { ...base, kind: "turn_failed", success: false };
    if (status.type === "idle") return { ...base, kind: "session_idle" };
    if (status.type === "active" && Array.isArray(status.activeFlags)) {
      if (status.activeFlags.includes("waitingOnUserInput")) return { ...base, kind: "input_required" };
      if (status.activeFlags.includes("waitingOnApproval")) return { ...base, kind: "approval" };
      if (status.activeFlags.length === 0) return { ...base, kind: "wait_resolved" };
    }
  }
  if (method === "item/tool/requestUserInput") return { ...base, kind: "input_required" };
  if (method.endsWith("/requestApproval")) return { ...base, kind: "approval" };
  if (method === "item/started" || method === "item.started" || method === "item/completed" || method === "item.completed") {
    const item = params.item ?? raw.item ?? {};
    const tool = String(item.type ?? "").replace("command_execution", "commandExecution").replace("file_change", "fileChange").replace("web_search", "webSearch");
    const exitCode = item.exitCode ?? item.exit_code;
    if (["userMessage", "agentMessage", "reasoning", "plan", ""].includes(tool)) return null;
    if (method.endsWith("completed") && tool === "commandExecution") return { ...base,
      kind: item.status === "failed" || exitCode > 0 ? "tool_failed" : "tool_completed",
      tool, eventId: typeof item.id === "string" ? item.id : undefined,
      commandKind: typeof item.command === "string" ? commandKind(item.command) : undefined,
      success: typeof exitCode === "number" ? exitCode === 0 : undefined };
    if (method.endsWith("completed") && (item.status === "failed" || exitCode > 0)) return { ...base, kind: "tool_failed", tool, eventId: typeof item.id === "string" ? item.id : undefined };
    if (!method.endsWith("started")) return null;
    if (tool === "enteredReviewMode") return { ...base, kind: "review", eventId: typeof item.id === "string" ? item.id : undefined };
    return { ...base, kind: "tool_started", tool, eventId: typeof item.id === "string" ? item.id : undefined,
      commandKind: tool === "commandExecution" ? commandKind(String(item.command ?? "")) : undefined };
  }
  return null;
}

export function mockAdapter(sessionId: string, kind: string, tool?: string): SafeEvent {
  return { provider: "mock", sessionId, kind, tool, time: Date.now() };
}
