import assert from "node:assert/strict";
import { claudeAdapter, codexAdapter, mockAdapter } from "./adapters.ts";
import { updateClaudeHooks } from "./claude_hooks.ts";
import { resolveActivity } from "./activity.ts";
import { SessionRegistry } from "./registry.ts";
import { CodexLogMonitor, codexLogEvent } from "./codex_logs.ts";
import { mkdtempSync, mkdirSync, writeFileSync, appendFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const read = claudeAdapter({ session_id: "a", hook_event_name: "PreToolUse", tool_name: "Bash", tool_input: { command: "rg secret src" } });
assert.equal(resolveActivity(read!), "researching");
assert.equal(JSON.stringify(read).includes("secret"), false);
assert.equal(resolveActivity(claudeAdapter({ session_id: "a", hook_event_name: "PermissionRequest" })!), "waiting_approval");
assert.equal(resolveActivity(claudeAdapter({ session_id: "a", hook_event_name: "PostToolUseFailure" })!), null);
assert.equal(resolveActivity(claudeAdapter({ session_id: "a", hook_event_name: "PreToolUse", tool_name: "Bash", tool_input: { command: "lldb ./app" } })!), "debugging");
assert.equal(resolveActivity(codexAdapter({ type: "item.started", thread_id: "b", item: { type: "command_execution", command: "godot --headless --path ./godot" } })!), "testing");
assert.equal(resolveActivity(codexAdapter({ method: "item/started", params: { threadId: "c", item: { type: "fileChange", changes: [{ path: "private.ts", diff: "source" }] } } })!), "coding");
assert.equal(resolveActivity(claudeAdapter({ session_id: "a", hook_event_name: "PreToolUse", tool_name: "Bash", tool_input: { command: "pwd" } })!), "unknown", "an unclassified shell command does not imply code editing");
assert.equal(JSON.stringify(codexAdapter({ method: "item/started", params: { threadId: "c", item: { type: "fileChange", changes: [{ path: "private.ts", diff: "source" }] } } })).includes("private.ts"), false);
assert.equal(resolveActivity(codexAdapter({ method: "item/commandExecution/requestApproval", params: { threadId: "c", command: "private" } })!), "waiting_approval");
assert.equal(resolveActivity(codexAdapter({ type: "turn.completed", thread_id: "b" })!), "completed");
assert.equal(resolveActivity(codexAdapter({ method: "turn/completed", params: { threadId: "b", turn: { status: "failed" } } })!), "idle");
assert.equal(resolveActivity(codexAdapter({ type: "item.completed", thread_id: "b", item: { type: "command_execution", status: "failed" } })!), null);
const examUpdates: Array<{ testResult?: string; state: string }> = [];
// Actual 0.163 notification order: idle precedes successful turn completion.
const idleRegistry = new SessionRegistry(() => {}, 0);
const idleEvent = (method: string, params: object) => idleRegistry.apply(codexAdapter({ method, params: { threadId: "idle-order", ...params } })!);
idleEvent("turn/started", { turn: { id: "t1" } });
idleEvent("thread/status/changed", { status: { type: "idle" } });
const idleObservedAt = idleRegistry.snapshot()[0].lastEventAt;
idleEvent("turn/completed", { turn: { id: "t1", status: "completed" } });
assert.deepEqual([idleRegistry.snapshot()[0].currentActivity, idleRegistry.snapshot()[0].lastEvent, idleRegistry.snapshot()[0].lifecycle], ["idle", "session_idle", "waiting"]);
assert.equal(idleRegistry.snapshot()[0].taskProgress.lifecycle, "completed");
assert.equal(idleRegistry.snapshot()[0].lastEventAt, idleObservedAt);
assert.equal(idleRegistry.snapshot()[0].activitySource, undefined);
idleEvent("turn/started", { turn: { id: "t2" } });
assert.equal(idleRegistry.snapshot()[0].lastEvent, "turn_started");
assert.equal(idleRegistry.snapshot()[0].currentActivity, "unknown");
idleEvent("turn/completed", { turn: { id: "t2", status: "completed" } });
assert.equal(idleRegistry.snapshot()[0].lastEvent, "turn_completed");
assert.equal(idleRegistry.snapshot()[0].lifecycle, "completed");
idleEvent("thread/status/changed", { status: { type: "idle" } });
idleEvent("turn/completed", { turn: { id: "other-turn", status: "completed" } });
assert.equal(idleRegistry.snapshot()[0].lastEvent, "turn_completed");
// Claude has no turn_started: the first event after a turn closed restarts startedAt; waits inside a turn do not.
const turnRegistry = new SessionRegistry(() => {}, 0);
const claudeAt = (kind: string, time: number) => turnRegistry.apply({ provider: "claude", sessionId: "turns", kind, tool: "Read", time });
const claudeStarted = () => turnRegistry.snapshot()[0].taskProgress.startedAt;
claudeAt("tool_started", 1000); claudeAt("approval", 2000); claudeAt("tool_started", 3000);
assert.equal(claudeStarted(), 1000, "an approval wait stays in the same turn");
claudeAt("turn_completed", 4000);
assert.equal(claudeStarted(), 1000, "completion keeps the turn's start for its duration");
claudeAt("plan", 9000);
assert.equal(claudeStarted(), 9000, "the next prompt after Stop starts a new turn");
claudeAt("session_idle", 10000); claudeAt("turn_completed", 10500);
assert.equal(claudeStarted(), 9000, "a late Stop after the log's end_turn closes the same turn");
claudeAt("tool_started", 20000);
assert.equal(claudeStarted(), 20000, "the next event after end_turn starts a new turn");
const lateIdleRegistry = new SessionRegistry(() => {}, 0);
const lateIdle = (kind: string) => lateIdleRegistry.apply({ provider: "claude", sessionId: "late-idle", kind });
lateIdle("tool_started");
lateIdle("session_end");
lateIdle("session_idle");
assert.equal(lateIdleRegistry.snapshot().length, 0, "a late idle log line cannot resurrect a closed Claude session");
lateIdle("tool_started");
assert.equal(lateIdleRegistry.snapshot()[0].lifecycle, "running", "a new tool can reopen the same Claude session");
lateIdleRegistry.close();
const graceRegistry = new SessionRegistry(() => {}, 1);
for (const kind of ["tool_started", "turn_completed", "session_end", "session_idle"])
  graceRegistry.apply({ provider: "claude", sessionId: "late-idle-grace", kind });
await new Promise(resolve => setTimeout(resolve, 10));
assert.equal(graceRegistry.snapshot().length, 0, "a late idle line cannot cancel a pending Claude session end");
graceRegistry.close();
idleEvent("thread/status/changed", { status: { type: "idle" } });
idleEvent("turn/completed", { turn: { id: "other-turn", status: "failed" } });
assert.equal(idleRegistry.snapshot()[0].lifecycle, "failed");
idleEvent("thread/status/changed", { status: { type: "idle" } });
idleEvent("thread/status/changed", { status: { type: "notLoaded" } });
assert.equal(idleRegistry.snapshot().length, 0);
idleRegistry.close();
const exams = new SessionRegistry(session => examUpdates.push({ testResult: session.testResult, state: session.state }), 0);
exams.apply(codexAdapter({ method: "item/started", params: { threadId: "exam", item: { id: "test-1", type: "commandExecution", command: "npm test" } } })!);
exams.apply(codexAdapter({ method: "item/completed", params: { threadId: "exam", item: { id: "test-1", type: "commandExecution", status: "failed", exitCode: 1 } } })!);
assert.deepEqual(examUpdates.at(-1), { testResult: "failed", state: "testing" });
exams.apply(codexAdapter({ method: "item/started", params: { threadId: "exam", item: { id: "test-2", type: "commandExecution", command: "npm test" } } })!);
exams.apply(codexAdapter({ method: "item/completed", params: { threadId: "exam", item: { id: "test-2", type: "commandExecution", status: "completed", exitCode: 0 } } })!);
assert.deepEqual(examUpdates.at(-1), { testResult: "passed", state: "testing" });
exams.apply(codexAdapter({ method: "item/completed", params: { threadId: "exam", item: { id: "unknown", type: "commandExecution", status: "completed" } } })!);
assert.equal(examUpdates.at(-1)?.testResult, undefined);
exams.close();
const debugUpdates: Array<any> = [];
const debugRegistry = new SessionRegistry(session => debugUpdates.push(session), 0);
const debugEvent = (sessionId: string, method: string, params: object) => {
  const event = codexAdapter({ method, params: { threadId: sessionId, ...params } })!;
  return debugRegistry.apply(event);
};
debugEvent("fix", "turn/started", { turn: { id: "turn-1" } });
debugEvent("fix", "item/started", { turnId: "turn-1", item: { id: "test-a", type: "commandExecution", command: "npm test" } });
debugEvent("fix", "item/completed", { turnId: "turn-1", item: { id: "test-a", type: "commandExecution", status: "failed", exitCode: 1 } });
assert.equal(debugUpdates.at(-1).testResult, "failed");
debugEvent("fix", "item/started", { turnId: "turn-1", item: { id: "read-a", type: "webSearch" } });
assert.equal(debugUpdates.at(-1).state, "researching");
assert.equal(debugEvent("fix", "item/started", { turnId: "turn-1", item: { id: "edit-a", type: "fileChange", changes: [{ path: "private.ts", diff: "private patch" }] } }), "debugging");
assert.equal(debugUpdates.at(-1).state, "debugging");
assert.equal(debugUpdates.at(-1).activitySource.confidence, "heuristic");
assert.equal(JSON.stringify(debugUpdates.at(-1)).includes("private patch"), false);
assert.equal(debugEvent("other", "item/started", { turnId: "turn-1", item: { type: "fileChange" } }), "coding", "failed tests are session-scoped");
debugEvent("fix", "item/started", { turnId: "turn-1", item: { id: "test-b", type: "commandExecution", command: "npm test" } });
debugEvent("fix", "item/completed", { turnId: "turn-1", item: { id: "test-b", type: "commandExecution", status: "completed", exitCode: 0 } });
assert.equal(debugEvent("fix", "item/started", { turnId: "turn-1", item: { type: "fileChange" } }), "coding", "passed test clears debug context");
debugEvent("fix", "item/started", { turnId: "turn-1", item: { id: "test-c", type: "commandExecution", command: "npm test" } });
debugEvent("fix", "item/completed", { turnId: "turn-1", item: { id: "test-c", type: "commandExecution", status: "failed", exitCode: 1 } });
debugEvent("fix", "turn/started", { turn: { id: "turn-2" } });
assert.equal(debugEvent("fix", "item/started", { turnId: "turn-2", item: { type: "fileChange" } }), "coding", "new turn clears debug context");
debugEvent("fix", "item/started", { turnId: "turn-2", item: { id: "test-d", type: "commandExecution", command: "npm test" } });
debugEvent("fix", "item/completed", { turnId: "turn-2", item: { id: "test-d", type: "commandExecution", status: "failed" } });
assert.equal(debugUpdates.at(-1).testResult, undefined);
assert.equal(debugEvent("fix", "item/started", { turnId: "turn-2", item: { type: "fileChange" } }), "coding", "tool failure without an exit code does not count");
debugEvent("fix", "item/started", { turnId: "turn-2", item: { id: "test-e", type: "commandExecution", command: "npm test" } });
debugEvent("fix", "item/completed", { turnId: "turn-2", item: { id: "test-e", type: "commandExecution", status: "failed", exitCode: 1 } });
debugEvent("fix", "turn/completed", { turn: { id: "turn-2", status: "completed" } });
assert.equal(debugEvent("fix", "item/started", { turnId: "turn-2", item: { type: "fileChange" } }), "coding", "completed turn clears debug context");
debugEvent("fix", "turn/started", { turn: { id: "turn-3" } });
debugEvent("fix", "item/started", { turnId: "turn-3", item: { id: "test-f", type: "commandExecution", command: "npm test" } });
debugEvent("fix", "item/completed", { turnId: "turn-3", item: { id: "test-f", type: "commandExecution", status: "failed", exitCode: 1 } });
debugRegistry.apply({ provider: "codex", sessionId: "fix", kind: "session_idle", turnId: "turn-3" });
assert.equal(debugEvent("fix", "item/started", { turnId: "turn-3", item: { type: "fileChange" } }), "coding", "idle clears debug context");
debugRegistry.apply(claudeAdapter({ session_id: "claude-fix", hook_event_name: "PreToolUse", tool_name: "Bash", tool_use_id: "claude-test", tool_input: { command: "npm test" } })!);
debugRegistry.apply(claudeAdapter({ session_id: "claude-fix", hook_event_name: "PostToolUseFailure", tool_name: "Bash", tool_use_id: "claude-test" })!);
debugRegistry.apply(claudeAdapter({ session_id: "claude-fix", hook_event_name: "PreToolUse", tool_name: "Edit" })!);
assert.equal(debugUpdates.at(-1).state, "coding", "Claude failure hook cannot confirm a failed test exit code");
debugRegistry.close();
const sources: Array<any> = [];
const sourced = new SessionRegistry(session => sources.push(session), 0);
sourced.apply({ provider: "codex", sessionId: "source", kind: "session_started", time: 10 });
assert.equal(sources.at(-1).activitySource, undefined);
sourced.apply({ provider: "codex", sessionId: "source", kind: "tool_started", tool: "commandExecution", commandKind: "test", time: 20 });
assert.deepEqual(sources.at(-1).activitySource, { event: "tool_started", provider: "codex", sessionId: "source", observedAt: 20, confidence: "heuristic" });
sourced.apply({ provider: "codex", sessionId: "source", kind: "tool_completed", time: 21 });
assert.deepEqual(sources.at(-1).activitySource, sources.at(-2).activitySource);
sourced.apply({ provider: "codex", sessionId: "source", kind: "tool_started", tool: "commandExecution", commandKind: "debug" });
assert.deepEqual(sources.at(-1).activitySource, { event: "tool_started", provider: "codex", sessionId: "source", confidence: "heuristic" });
sourced.apply({ provider: "codex", sessionId: "source", kind: "turn_started" });
assert.equal(sources.at(-1).activitySource, undefined);
sourced.apply({ provider: "claude", sessionId: "source", kind: "tool_started", tool: "Read", time: 30 });
assert.deepEqual(sources.at(-1).activitySource, { event: "tool_started", provider: "claude", sessionId: "source", observedAt: 30, confidence: "explicit" });
sourced.close();
// confidence: explicit kind/tool, heuristic commandKind, none when no activity; eventId stays provider-only.
assert.equal(claudeAdapter({ session_id: "c1", hook_event_name: "PermissionRequest" })!.confidence, "explicit");
assert.equal(claudeAdapter({ session_id: "c1", hook_event_name: "PreToolUse", tool_name: "Read", tool_use_id: "t1" })!.confidence, "explicit");
const bash = claudeAdapter({ session_id: "c1", hook_event_name: "PreToolUse", tool_name: "Bash", tool_use_id: "t2", tool_input: { command: "npm test" } })!;
assert.equal(bash.confidence, "heuristic"); assert.equal(bash.eventId, "t2");
const failed = claudeAdapter({ session_id: "c1", hook_event_name: "PostToolUseFailure", tool_name: "Bash", tool_use_id: "t3" })!;
assert.equal(failed.confidence, undefined); assert.equal("confidence" in failed, false);
assert.equal(claudeAdapter({ session_id: "c1", hook_event_name: "Stop" })!.eventId, undefined, "no synthesized eventId");
assert.equal(codexLogEvent({ type: "event_msg", payload: { type: "task_started" } }, "log1")!.confidence, "heuristic");
const updates: string[] = [];
const registry = new SessionRegistry(session => updates.push(`${session.key}:${session.state}`), 0);
registry.apply(mockAdapter("one", "session_started"));
registry.apply(mockAdapter("two", "tool_started", "Edit"));
registry.apply(mockAdapter("one", "approval"));
assert.deepEqual(updates, ["mock:one:unknown", "mock:two:coding", "mock:one:waiting_approval"]);
assert.equal(registry.snapshot().length, 2);
registry.apply(mockAdapter("one", "session_end"));
assert.equal(registry.snapshot().length, 1);
registry.close();

const details: string[] = [];
const ordered = new SessionRegistry(session => details.push(`${session.state}:${session.lifecycle}:${session.eventSequence}`), 0);
ordered.apply({ provider: "codex", sessionId: "ordered", kind: "tool_started", tool: "fileChange", time: 200, eventId: "x" });
ordered.apply({ provider: "codex", sessionId: "ordered", kind: "tool_started", tool: "fileChange", time: 200, eventId: "x" });
ordered.apply({ provider: "codex", sessionId: "ordered", kind: "tool_started", tool: "webSearch", time: 100, eventId: "old" });
ordered.apply({ provider: "codex", sessionId: "ordered", kind: "tool_failed", time: 201, eventId: "y" });
ordered.apply({ provider: "codex", sessionId: "ordered", kind: "turn_failed", time: 202 });
assert.deepEqual(details, ["coding:running:1", "coding:running:2", "idle:failed:3"]);
ordered.close();
assert.equal(resolveActivity(codexAdapter({ method: "thread/status/changed", params: { threadId: "c", status: { type: "active", activeFlags: ["waitingOnApproval"] } } })!), "waiting_approval");
assert.equal(resolveActivity(codexAdapter({ method: "item/started", params: { threadId: "c", item: { type: "enteredReviewMode", id: "review-1" } } })!), "reviewing");
assert.equal(codexAdapter({ method: "item/started", params: { threadId: "c", item: { type: "agentMessage", id: "message-1" } } }), null);
assert.equal(claudeAdapter({ session_id: "parent", agent_id: "child", hook_event_name: "SubagentStart" })?.sessionId, "parent:child");
const typedChild = claudeAdapter({ session_id: "parent", agent_id: "child", agent_type: "Explore", hook_event_name: "SubagentStart", prompt: "private prompt", cwd: "/private/path/sample" })!;
assert.equal(typedChild.agentType, "Explore");
assert.equal(typedChild.parentAgentId, "parent");
assert.equal(JSON.stringify(typedChild).includes("private"), false, "agent_type carries only the name, never prompt or path");
assert.equal(claudeAdapter({ session_id: "parent", agent_id: "child", agent_type: "review my /secret path please", hook_event_name: "SubagentStart" })?.agentType, undefined);
const typedSessions: Array<any> = [];
const typedRegistry = new SessionRegistry(session => typedSessions.push(session), 0);
typedRegistry.apply(typedChild);
typedRegistry.apply(claudeAdapter({ session_id: "parent", agent_id: "child", hook_event_name: "PreToolUse", tool_name: "Read" })!);
assert.equal(typedSessions.at(-1).agentType, "Explore", "agent type survives later hooks without it");
typedRegistry.close();
const planUpdates: Array<any> = [];
const planned = new SessionRegistry(session => planUpdates.push(session), 0);
planned.apply({ provider: "codex", sessionId: "planned", kind: "session_started", projectName: "sample" });
planned.apply(codexAdapter({ method: "turn/started", params: { threadId: "planned", turn: { id: "turn-a" } } })!);
assert.equal(planUpdates.at(-1).taskProgress.projectName, "sample");
const plan = (statuses: string[]) => codexAdapter({ method: "turn/plan/updated", params: {
  threadId: "planned", turnId: "turn-a", plan: statuses.map((status, index) => ({ step: `단계 ${index + 1}`, status })) } })!;
planned.apply(plan(["completed", "completed", "inProgress", "pending"]));
assert.equal(planUpdates.at(-1).taskProgress.progressType, "explicit_plan");
assert.equal(planUpdates.at(-1).taskProgress.completedSteps, 2);
assert.equal(planUpdates.at(-1).taskProgress.totalSteps, 4);
assert.equal(planUpdates.at(-1).taskProgress.currentStep, "단계 3");
planned.apply(plan(["pending", "pending", "completed", "pending"]));
assert.equal(planUpdates.at(-1).taskProgress.completedSteps, 3, "confirmed completed steps survive a plan refresh");
planned.apply(codexAdapter({ method: "item/tool/requestUserInput", params: { threadId: "planned" } })!);
assert.equal(planUpdates.at(-1).taskProgress.blockedReason, "입력 필요");
planned.apply(codexAdapter({ method: "turn/completed", params: { threadId: "planned", turn: { id: "turn-a", status: "completed" } } })!);
assert.equal(planUpdates.at(-1).taskProgress.lifecycle, "completed");
planned.apply({ provider: "codex", sessionId: "planned", kind: "session_end" });
assert.equal(planUpdates.at(-1).taskProgress.lifecycle, "completed");
assert.equal(planUpdates.at(-1).taskProgress.blockedReason, null);
assert.equal(planUpdates.at(-1).taskProgress.connectionStatus, "disconnected");
planned.apply(codexAdapter({ method: "turn/started", params: { threadId: "planned", turn: { id: "turn-b" } } })!);
assert.equal(planUpdates.at(-1).taskProgress.progressType, "event_only");
assert.equal(planUpdates.at(-1).taskProgress.completedSteps, null);
assert.equal(planUpdates.at(-1).taskProgress.steps.length, 0);
planned.close();

const waitUpdates: any[] = [];
const waiting = new SessionRegistry(session => waitUpdates.push(session));
const activeStatus = (activeFlags: string[]) => codexAdapter({
  method: "thread/status/changed", params: { threadId: "waiting", status: { type: "active", activeFlags } }
})!;
waiting.apply(activeStatus([]));
assert.equal(waitUpdates.length, 0, "an ordinary active notification does not create a session");
for (const [flag, event] of [["waitingOnApproval", "approval"], ["waitingOnUserInput", "input_required"]]) {
  waiting.apply(activeStatus([flag]));
  assert.equal(waitUpdates.at(-1).lastEvent, event);
  assert.equal(waitUpdates.at(-1).lifecycle, "waiting");
  waiting.apply(activeStatus([]));
  assert.equal(waitUpdates.at(-1).lastEvent, "wait_resolved");
  assert.equal(waitUpdates.at(-1).lifecycle, "running");
  assert.equal(waitUpdates.at(-1).taskProgress.blockedReason, null);
}
waiting.close();
const originalHooks = { hooks: { Stop: [{ hooks: [{ type: "command", command: "echo existing" }] }] }, other: true };
const installedHooks = updateClaudeHooks(originalHooks, "install");
assert.equal(installedHooks.hooks.Stop.length, 2);
assert.deepEqual(updateClaudeHooks(installedHooks, "remove"), originalHooks);

const id = "01a1636f-b728-7bf1-bc5c-32c6a0cff12f";
const event = codexLogEvent({ type: "response_item", payload: { type: "custom_tool_call", name: "exec", input: "tools.exec_command({cmd:'rg secret src'})" } }, id);
assert.equal(resolveActivity(event!), "researching");
assert.equal(JSON.stringify(event).includes("secret"), false);
assert.equal(resolveActivity(codexLogEvent({ type: "response_item", payload: { type: "custom_tool_call", name: "exec", input: "tools.apply_patch(private source)" } }, id)!), "coding");
assert.equal(codexLogEvent({ type: "response_item", payload: { type: "message", content: "private prompt" } }, id), null);

// Question tools wait for an answer, not authorization. Raw input stays local.
for (const name of ["request_user_input", "functions.request_user_input", "ask_user"]) {
  const question = codexLogEvent({ type: "response_item", payload: {
    type: "function_call", name, arguments: "private question sentinel" } }, id)!;
  assert.equal(question.kind, "input_required");
  assert.equal(question.confidence, "heuristic");
  assert.equal(JSON.stringify(question).includes("private question sentinel"), false);
}
assert.equal(codexLogEvent({ type: "response_item", payload: {
  type: "function_call", name: "request_approval", arguments: "private command" } }, id)!.kind, "approval");
const claudeQuestion = claudeAdapter({ session_id: "question-hook", hook_event_name: "PreToolUse",
  tool_name: "AskUserQuestion", tool_use_id: "question-1", tool_input: { questions: ["private question sentinel"] } })!;
assert.equal(claudeQuestion.kind, "input_required");
assert.equal(claudeQuestion.eventId, "question-1");
assert.equal(claudeQuestion.confidence, "explicit");
assert.equal(JSON.stringify(claudeQuestion).includes("private question sentinel"), false);
assert.equal(claudeAdapter({ session_id: "question-hook", hook_event_name: "PermissionRequest",
  tool_name: "Bash" })!.kind, "approval");
assert.equal(claudeAdapter({ session_id: "question-hook", hook_event_name: "PermissionRequest",
  tool_name: "AskUserQuestion" })!.kind, "input_required");
assert.equal(claudeAdapter({ session_id: "question-hook", hook_event_name: "PostToolUse",
  tool_name: "AskUserQuestion", tool_use_id: "question-1" })!.kind, "tool_completed");
assert.equal(claudeAdapter({ session_id: "question-hook", hook_event_name: "PostToolUseFailure",
  tool_name: "AskUserQuestion", tool_use_id: "question-1" })!.kind, "tool_failed");

const failedHookTest = claudeAdapter({ session_id: "failed-test-hook", hook_event_name: "PostToolUseFailure",
  tool_name: "Bash", tool_use_id: "test-1", tool_input: { command: "npm test" }, error: "private error sentinel" })!;
assert.equal(failedHookTest.success, false);
assert.equal(failedHookTest.commandKind, "test");
assert.equal(JSON.stringify(failedHookTest).includes("private error sentinel"), false);
const hookRegistry = new SessionRegistry(() => {});
hookRegistry.apply(failedHookTest);
assert.equal(hookRegistry.snapshot()[0].testResult, "failed");
assert.equal(hookRegistry.snapshot()[0].lifecycle, "running", "a failed tool is not a failed whole turn");
hookRegistry.close();

const temp = mkdtempSync(join(tmpdir(), "chiikawa-codex-log-"));
try {
  const now = Date.now();
  const date = new Date(now);
  const dir = join(temp, String(date.getFullYear()), String(date.getMonth() + 1).padStart(2, "0"), String(date.getDate()).padStart(2, "0"));
  mkdirSync(dir, { recursive: true });
  const path = join(dir, `rollout-test-${id}.jsonl`);
  const seen: string[] = [];
  const monitor = new CodexLogMonitor(e => seen.push(`${e.kind}:${resolveActivity(e)}`), temp);
  writeFileSync(path, JSON.stringify({ type: "event_msg", payload: { type: "task_started" } }) + "\n");
  monitor.poll(now);
  assert.deepEqual(seen, ["turn_started:unknown"]);
  appendFileSync(path, JSON.stringify({ type: "response_item", payload: { type: "custom_tool_call", name: "exec", input: "tools.exec_command({cmd:'npm test'})" } }).slice(0, -1));
  monitor.poll(now);
  assert.equal(seen.length, 1);
  appendFileSync(path, "}\n" + JSON.stringify({ type: "event_msg", payload: { type: "task_complete" } }) + "\n");
  monitor.poll(now);
  assert.deepEqual(seen.slice(-3), ["tool_started:testing", "turn_completed:completed", "session_end:idle"]);
  monitor.close();
  const childId = "01a177f4-c1f5-7a51-bf20-f47366534bd1";
  const parentId = "01a16b76-3e94-7343-97de-f81994651ea8";
  const identityPath = join(dir, `rollout-child-${childId}.jsonl`);
  const meta = { type: "session_meta", payload: { id: childId, parent_thread_id: parentId,
    agent_path: "/root/usagi_wave", agent_role: "worker", privatePrompt: "secret",
    source: { subagent: { thread_spawn: { parent_thread_id: parentId, agent_path: "/root/usagi_wave" } } },
    padding: "x".repeat(20_000) } };
  writeFileSync(identityPath, JSON.stringify(meta) + "\n" + "x".repeat(1024 * 1024) + "\n"
    + JSON.stringify({ type: "event_msg", payload: { type: "task_started" } }) + "\n");
  const childEvents: Array<Record<string, any>> = [];
  const childMonitor = new CodexLogMonitor(e => childEvents.push(e), temp);
  childMonitor.poll(now);
  const childStart = childEvents.find(event => event.sessionId === childId && event.kind === "turn_started");
  assert.equal(childStart?.agentId, childId, "child identity survives a tail read");
  assert.equal(childStart?.parentAgentId, parentId);
  assert.equal(childStart?.agentType, "worker");
  assert.equal(JSON.stringify(childEvents).includes("secret"), false);
  childMonitor.close();
  const guardianId = "01a177f4-c1f5-7a51-bf20-f47366534bd2";
  writeFileSync(join(dir, `rollout-guardian-${guardianId}.jsonl`), JSON.stringify({ type: "session_meta",
    payload: { id: guardianId, parent_thread_id: parentId, agent_path: "/root/guardian",
      source: { subagent: { other: "guardian" } } } }) + "\n"
    + JSON.stringify({ type: "event_msg", payload: { type: "task_started" } }) + "\n");
  const guardianEvents: Array<Record<string, any>> = [];
  const guardianMonitor = new CodexLogMonitor(e => guardianEvents.push(e), temp);
  guardianMonitor.poll(now);
  assert.equal(guardianEvents.find(event => event.sessionId === guardianId), undefined, "guardian does not occupy a character slot");
  guardianMonitor.close();
  const oldDay = new Date(now - 3 * 86400000);
  const oldDir = join(temp, String(oldDay.getFullYear()), String(oldDay.getMonth() + 1).padStart(2, "0"), String(oldDay.getDate()).padStart(2, "0"));
  mkdirSync(oldDir, { recursive: true });
  const oldId = "01a16b76-3e94-7343-97de-f81994651ea8";
  writeFileSync(join(oldDir, `rollout-old-${oldId}.jsonl`), JSON.stringify({ type: "session_meta", payload: { id: oldId } }) + "\n"
    + JSON.stringify({ type: "event_msg", payload: { type: "task_started" } }) + "\n");
  const oldEvents: Array<Record<string, any>> = [];
  const oldMonitor = new CodexLogMonitor(e => oldEvents.push(e), temp);
  oldMonitor.poll(now);
  assert.equal(oldEvents.find(event => event.sessionId === oldId)?.kind, "turn_started", "active session from an older day is discovered");
  oldMonitor.close();
} finally { rmSync(temp, { recursive: true, force: true }); }
console.log("BRIDGE PASS: normalization, privacy, plan steps, event-only reset, independent sessions, ordering, lifecycle, hook merge, Codex log append/partial/complete");
