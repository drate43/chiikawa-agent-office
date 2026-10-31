extends SceneTree

# Session-to-character lifecycle (docs/CHARACTER_ASSIGNMENT.md): several windows in one project,
# end without completion -> free villager, reopen -> highest free priority, outage freeze, and
# Orca top-level/child mapped like Live sessions.
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _session(id: String, task: String) -> Dictionary:
	return {"key": "claude:" + id, "provider": "claude", "sessionId": id, "agentId": "", "parentAgentId": "",
		"projectName": "office", "state": "idle", "currentActivity": "idle", "lifecycle": "running",
		"connected": true, "connectionStatus": "connected", "lastEvent": "session_started", "eventSequence": 1,
		"taskProgress": {"projectName": "office", "taskTitle": task, "lifecycle": "running"}}


func _end(session: Dictionary) -> Dictionary:
	var ended := session.duplicate(true)
	ended.eventSequence = int(session.eventSequence) + 1
	ended.lastEvent = "session_end"
	ended.lifecycle = "disconnected"
	ended.connected = false
	ended.connectionStatus = "disconnected"
	ended.taskProgress.lifecycle = "interrupted"
	return ended


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("CHARACTER LIFECYCLE FAIL: " + message)


# Crowded routine name tags collapse to the character name on screen (docs/CHARACTER_ASSIGNMENT.md); the layout keeps the decided text.
func _label(world, index: int) -> String:
	return world.overview.actor_label_layout.get(index, {}).get("name", world.agent_labels[index].text)


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(8):
		await physics_frame
	_expect(_label(world, 0).ends_with("자유 주민"), "Unassigned character is not labeled a free villager")
	var a := _session("window_a", "배정 규칙")
	var b := _session("window_b", "문서 갱신")
	world.agent_slots.on_live_session(a.duplicate(true))
	world.agent_slots.on_live_session(b.duplicate(true))
	_expect(world.live_sessions.get(a.key) == 0 and world.live_sessions.get(b.key) == 1, "Two windows in one project did not get separate characters in cast order")
	_expect(_label(world, 0).contains("office") and _label(world, 0).contains("배정 규칙") and _label(world, 1).contains("문서 갱신"), "Assigned labels do not show project and task: " + _label(world, 0))
	_expect(_label(world, 2).ends_with("자유 주민"), "Free villager label changed")
	world.agent_slots.on_live_session(_end(a))
	_expect(not world.live_sessions.has(a.key) and world.actor_keys[0].is_empty() and world.agents[0].visible, "Interrupted end did not free the character on the map")
	_expect(world.controllers[0].agent_activity == "idle" and _label(world, 0).ends_with("자유 주민"), "Freed character did not rest as a free villager")
	var reopened := _session("window_a_reopened", "배정 규칙")
	world.agent_slots.on_live_session(reopened.duplicate(true))
	_expect(world.live_sessions.get(reopened.key) == 0, "Reopened window did not take the highest-priority free character")
	world.agent_slots.on_bridge_connection(false)
	_expect(world.live_sessions.get(reopened.key) == 0 and _label(world, 0).contains("연결 끊김"), "Bridge outage released instead of freezing")
	world.agent_slots.on_bridge_connection(true)
	for index in range(world.CHARACTER_CAST.size() - 3):
		world.agent_slots.on_live_session(_session("filler_%d" % index, "capacity fixture"))
	var parent_index: int = world.agent_slots.available_cast_index()
	var workers := [
		{"dispatchId": "lc_parent", "agent": "codex", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "lc_child", "parentDispatchId": "lc_parent", "agent": "codex", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]
	var run := [{"id": "lifecycle_run", "workers": workers, "tasks": []}]
	world.agent_slots.on_orca_snapshot(run, "connected")
	_expect(world.orca_slots.get("orca:lc_parent") == parent_index, "Orca top-level Worker was not mapped like a main session")
	_expect(world.resident_manager.orca_residents.has("orca:lc_child") and not world.orca_slots.has("orca:lc_child"), "Orca child with a full cast did not become a resident")
	world.agent_slots.on_live_session(_end(b))
	world.agent_slots.on_orca_snapshot(run, "connected")
	_expect(world.orca_slots.get("orca:lc_child") == 1 and not world.resident_manager.orca_residents.has("orca:lc_child"), "Orca child did not take the freed character like a Live sub")
	_expect(world.registry.records["orca:lc_child"].get("parentAgentId") == "lc_parent", "Orca child lost its confirmed parent")
	if failures == 0:
		print("CHARACTER LIFECYCLE PASS: same-project windows, labels, end -> free villager, reopen priority, outage freeze, Orca main/child")
	quit(1 if failures else 0)
