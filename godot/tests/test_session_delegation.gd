extends SceneTree
# A main session with open child sessions is delegating, i.e. still working (docs/CHARACTER_ASSIGNMENT.md):
# no stroll and no long-rest nap after its own Stop, "서브 N개 작업 중" on the name tag and detail, back to
# the plain waiting judgment once every child ends. Child completion stays the child's own record and diary.
const AssignmentRules := preload("res://scripts/rules/assignment_rules.gd")
const MINUTE := 60.0 * 1000.0
var failures := 0
var sequence := 0


func _initialize() -> void:
	call_deferred("_run")


func _now() -> float:
	return Time.get_unix_time_from_system() * 1000.0


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("SESSION DELEGATION FAIL: " + message)


func _session(id: String, parent: String, event: String, state: String, lifecycle: String, minutes_ago: float = 0.0) -> Dictionary:
	sequence += 1
	var agent := id.get_slice(":", 1) if not parent.is_empty() else ""
	var ended := event == "session_end"
	return {"key": "claude:" + id, "provider": "claude", "sessionId": id, "agentId": agent, "parentAgentId": parent,
		"agentType": "Explore" if not parent.is_empty() else "", "projectName": "office", "state": state, "currentActivity": state,
		"lifecycle": "disconnected" if ended else lifecycle, "connected": not ended, "connectionStatus": "disconnected" if ended else "connected",
		"lastEvent": event, "eventSequence": sequence, "lastEventAt": _now() - minutes_ago * MINUTE,
		"taskProgress": {"projectName": "office", "taskTitle": "위임 검사", "lifecycle": lifecycle, "lastEventAt": _now() - minutes_ago * MINUTE}}


func _rules() -> void:
	var parent := {"provider": "claude", "sessionId": "p", "parentAgentId": ""}
	var child := func(lifecycle: String, event: String, status: String = "connected", provider: String = "claude", parent_id: String = "p") -> Dictionary:
		return {"provider": provider, "sessionId": "p:x", "parentAgentId": parent_id, "lifecycle": lifecycle, "lastEvent": event, "connectionStatus": status}
	_check(AssignmentRules.active_children({"a": child.call("running", "tool_started")}, parent) == 1, "running child not counted")
	_check(AssignmentRules.active_children({"a": child.call("completed", "turn_completed")}, parent) == 0, "completed child counted")
	_check(AssignmentRules.active_children({"a": child.call("disconnected", "session_end", "disconnected")}, parent) == 0, "ended child counted")
	_check(AssignmentRules.active_children({"a": child.call("running", "tool_started", "disconnected")}, parent) == 0, "disconnected child counted")
	_check(AssignmentRules.active_children({"a": child.call("running", "tool_started", "connected", "codex")}, parent) == 0, "other provider's child counted")
	_check(AssignmentRules.active_children({"a": child.call("running", "tool_started", "connected", "claude", "q")}, parent) == 0, "another parent's child counted")
	_check(AssignmentRules.active_children({"a": child.call("running", "tool_started")}, {"provider": "claude", "sessionId": "p:x", "parentAgentId": "p"}) == 0, "a child counted as a parent")


func _frames(count: int) -> void:
	for _frame in range(count):
		await physics_frame


func _run() -> void:
	_rules()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	await _frames(8)
	var slots = world.agent_slots
	var diary = world.debug_overlay.diary

	# Main works, hands two tasks to subagents, then ends its own turn (hook Stop) 20 min ago.
	slots.on_live_session(_session("boss", "", "tool_started", "coding", "running"))
	var index: int = world.live_sessions["claude:boss"]
	slots.on_live_session(_session("boss:c1", "boss", "session_started", "unknown", "running"))
	slots.on_live_session(_session("boss:c2", "boss", "tool_started", "researching", "running"))
	diary.observe_registry()
	slots.on_live_session(_session("boss", "", "turn_completed", "coding", "completed", 20.0))
	diary.observe_registry()
	var record_before: Dictionary = world.registry.records["claude:boss"].duplicate(true)
	await _frames(4)
	_check(slots.delegating.get("claude:boss", 0) == 2 and not world.cast.waiting_roam.has(index), "delegating main went strolling")
	_check(world.agent_labels[index].text.contains("서브 2개 작업 중"), "name tag lacks delegation: " + world.agent_labels[index].text)
	_check(world.controllers[index].agent_activity == "reviewing", "delegating main did not take the review spot: " + world.controllers[index].agent_activity)
	_check(not slots.long_resting.has("claude:boss") and not world.controllers[index].long_rest, "delegating main napped after 15+ min")
	world.monitor_panel.selected_key = "claude:boss"
	world.monitor_panel.refresh()
	_check(world.monitor_panel.detail_view.detail.text.contains("서브 2개 작업 중") and not world.monitor_panel.detail_view.detail.text.contains("쉬는 중"), "detail lacks delegation or shows rest")
	var record_after: Dictionary = world.registry.records["claude:boss"]
	_check(record_after.lifecycle == record_before.lifecycle and record_after.taskProgress == record_before.taskProgress and int(record_after.eventSequence) == int(record_before.eventSequence), "delegation staging changed the main record")

	# One child ends (SubagentStop): count follows, still working.
	var parent_done: int = diary.entries.filter(func(entry): return entry.kind == "done" and entry.id == "claude:boss").size()
	slots.on_live_session(_session("boss:c1", "boss", "turn_completed", "unknown", "completed"))
	diary.observe_registry()
	slots.on_live_session(_session("boss:c1", "boss", "session_end", "unknown", "completed"))
	diary.observe_registry()
	await _frames(2)
	_check(slots.delegating.get("claude:boss", 0) == 1 and world.agent_labels[index].text.contains("서브 1개 작업 중"), "child end did not update the count: " + world.agent_labels[index].text)
	_check(world.registry.records["claude:boss"].lifecycle == record_before.lifecycle, "child completion changed the main lifecycle")
	_check(diary.entries.filter(func(entry): return entry.kind == "done" and entry.id == "claude:boss").size() == parent_done, "child completion was written as the main's diary completion")
	_check(diary.entries.filter(func(entry): return entry.kind == "done" and entry.id == "claude:boss:c1").size() == 1, "child completion missing from its own diary line")

	# The last child disappears from the Bridge snapshot: back to the plain judgment (stroll, then nap).
	slots.on_live_snapshot(["claude:boss", "claude:boss:c1"])
	await _frames(2)
	_check(not slots.delegating.has("claude:boss"), "vanished child still held the main at work")
	await _frames(4)
	_check(slots.long_resting.has("claude:boss"), "main did not return to the long-rest judgment after its children ended")
	_check(world.agent_labels[index].text.contains("쉬는 중"), "name tag did not return to rest: " + world.agent_labels[index].text)

	# A new child wakes the napping main into delegation; its end without a nap returns to the stroll.
	slots.on_live_session(_session("boss", "", "turn_completed", "coding", "completed", 1.0))
	slots.on_live_session(_session("boss:c3", "boss", "tool_started", "coding", "running"))
	await _frames(2)
	_check(slots.delegating.get("claude:boss", 0) == 1 and not world.cast.waiting_roam.has(index), "new child did not resume delegation")
	slots.on_live_session(_session("boss:c3", "boss", "session_end", "unknown", "running"))
	await _frames(2)
	_check(not slots.delegating.has("claude:boss") and world.cast.waiting_roam.has(index) and world.agent_labels[index].text.contains("세션 대기 · 산책"), "main did not stroll after its child ended: " + world.agent_labels[index].text)

	# The main's own work wins over delegation.
	slots.on_live_session(_session("boss:c4", "boss", "tool_started", "coding", "running"))
	slots.on_live_session(_session("boss", "", "tool_started", "planning", "running"))
	_check(not slots.delegating.has("claude:boss") and world.controllers[index].agent_activity == "planning", "own work did not override delegation")
	if failures == 0:
		print("SESSION DELEGATION PASS: active child count rule, no stroll/nap while delegating, tag/detail count, child end/vanish returns, child completion kept apart, own work wins")
	quit(0 if failures == 0 else 1)
