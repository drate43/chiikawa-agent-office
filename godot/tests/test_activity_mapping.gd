extends SceneTree

var world


func _initialize() -> void:
	call_deferred("_run")


func _fail(message: String) -> void:
	push_error("ACTIVITY MAPPING FAIL: " + message)
	quit(1)


func _session(key: String, sequence: int, activity: String, lifecycle: String = "running", extra: Dictionary = {}) -> Dictionary:
	var session := {"key": key, "provider": "codex", "sessionId": key.substr(6), "currentActivity": activity, "state": activity,
		"lastEvent": "test", "lifecycle": lifecycle, "connected": true, "connectionStatus": "connected", "eventSequence": sequence}
	session.merge(extra, true)
	return session


func _settle(index: int) -> void:
	var controller = world.controllers[index]
	controller.dwell_remaining = 0.0
	if controller.action_point != null:
		controller.action_point.stop_work() # the weed tug guard is not under test here
	controller._process(2.0)
	if controller.action_point == null:
		return
	world.agents[index].global_position = controller.action_point.action_position
	world.agents[index]._arrive()
	controller._process(0.4)


func _attach(key: String, activity: String) -> int:
	world.agent_slots.on_live_session(_session(key, 1, activity))
	var index: int = world.live_sessions[key]
	world.controllers[index].clear_assignment()
	world.agent_slots.on_live_session(_session(key, 2, activity))
	_settle(index)
	return index


func _alerted(index: int) -> bool:
	return world.agents[index].reaction_kind == "startled" and world.controllers[index].behavior_state == "Reacting"


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(6):
		await physics_frame
	var npc = world.staff_npcs
	var armor = npc.figures.get("labor_armor")
	var pouch = npc.figures.get("pochette_armor")
	var ramen = npc.figures.get("ramen_armor")
	if armor == null or pouch == null or ramen == null or world.STATE_ZONES.waiting_approval != "central" or world.STATE_ZONES.idle != "rest":
		return _fail("Mapping or labor armor entry missing")
	if pouch.node.texture == null or ramen.node.texture == null or pouch.entry.zone != "hamlet" or ramen.entry.zone != "east_trail":
		return _fail("Shop armor candidate or location missing")
	var board: Dictionary = world.ZONE_INFO.central.requestBoard
	var records_before: Array = world.registry.records.keys()
	var slots_before := [world.live_sessions.duplicate(), world.orca_slots.duplicate()]

	# 1. Approval wait goes to the request board, not rest, and returns when resolved.
	var gestures: int = armor.node.gestures_played
	var key := "codex:board"
	var index := _attach(key, "waiting_approval")
	var controller = world.controllers[index]
	var point = controller.action_point
	if controller.zone_name != "central" or point == null or not point.interaction_id.begins_with("central_") or point.interaction_id != "central_%02d" % board.waitSlots[0] and point.interaction_id != "central_%02d" % board.waitSlots[1]:
		return _fail("Approval wait did not take a request-board slot: %s" % [point.interaction_id if point else "none"])
	if controller.behavior_state != "Resting" or world.agents[index].reaction_kind != "approval_wait" or point.food_visible or point.animation_state != "idle":
		return _fail("Approval wait pose is not distinct from rest")
	if armor.node.gestures_played != gestures + 1:
		return _fail("Armor did not gesture on approval arrival")
	world.agent_slots.on_live_session(_session(key, 3, "coding"))
	_settle(index)
	if controller.zone_name != "meadow" or world.agents[index].reaction_kind == "approval_wait":
		return _fail("Resolved approval did not leave the request board")
	world.agent_slots.on_live_session(_session(key, 4, "waiting_approval"))
	_settle(index)
	world.agent_slots.on_live_session(_session(key, 5, "idle", "waiting"))
	_settle(index)
	if not world.cast.waiting_roam.has(index) or world.agents[index].reaction_kind == "approval_wait":
		return _fail("Idle after approval did not resume roaming: %s %s %s %s" % [controller.zone_name, world.agents[index].reaction_kind, controller.behavior_state, controller.pending_activity])
	world.agent_slots.release_live_session(key)

	# 2. The armor also gestures at the reward counter, not at unrelated work.
	gestures = armor.node.gestures_played
	world.cast.assign_agent_state(1, "completed")
	_settle(1)
	if armor.node.gestures_played != gestures + 1:
		return _fail("Armor did not gesture on reward arrival")
	world.cast.assign_agent_state(1, "coding")
	_settle(1)
	if armor.node.gestures_played != gestures + 1:
		return _fail("Armor reacted to an unrelated activity")

	# 3. Failure reaction: once per confirmed failed transition, in place.
	key = "codex:fail"
	index = _attach(key, "coding")
	controller = world.controllers[index]
	var spot: Vector2 = world.agents[index].global_position
	var zone_before: String = controller.zone_name
	world.agent_slots.on_live_session(_session(key, 3, "idle", "failed"))
	if not _alerted(index) or controller.zone_name != zone_before or world.agents[index].global_position != spot:
		return _fail("Confirmed failure did not startle in place")
	controller._process(1.0)
	if not _alerted(index):
		return _fail("Reaction ended too early")
	controller._process(1.0)
	if world.agents[index].reaction_kind == "startled":
		return _fail("Reaction never ended")
	world.agent_slots.on_live_session(_session(key, 4, "idle", "failed"))
	if _alerted(index):
		return _fail("Repeated failed snapshot replayed the reaction")
	controller.dwell_remaining = 0.0
	controller.action_point.stop_work() # the weed tug guard is not under test here
	controller._process(2.0)
	if controller.zone_name != "rest":
		return _fail("Existing flow did not continue to rest after the reaction")
	world.agent_slots.release_live_session(key)

	# 4. No reaction for tool failure, interrupted, disconnect or unknown.
	for case in ["tool_failed", "interrupted", "disconnected", "unknown"]:
		key = "codex:" + case
		index = _attach(key, "coding")
		var next := _session(key, 3, "coding")
		match case:
			"tool_failed": next = _session(key, 3, "coding", "running", {"testResult": "failed", "lastEvent": "tool_failed"})
			"interrupted": next = _session(key, 3, "idle", "interrupted")
			"disconnected": next = _session(key, 3, "coding", "running", {"connected": false, "connectionStatus": "disconnected"})
			"unknown": next = _session(key, 3, "unknown", "unknown")
		world.agent_slots.on_live_session(next)
		if world.agents[index].reaction_kind == "startled":
			return _fail("Reaction played for " + case)
		world.agent_slots.release_live_session(key)

	# 5. Orca Worker failed: one reaction; stopped does not react.
	var workers := []
	for number in range(2):
		workers.append({"dispatchId": "ctx_fail_%d" % number, "taskId": "task_fail", "agent": "codex", "workerState": "ready",
			"dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "coding"})
	var run := {"id": "run_fail", "objective": "fixture", "derivedStatus": "running",
		"tasks": [{"id": "task_fail", "title": "fixture", "status": "dispatched"}], "workers": workers}
	world.agent_slots.on_orca_snapshot([run], "connected")
	var failed_index: int = world.orca_slots["orca:ctx_fail_0"]
	var stopped_index: int = world.orca_slots["orca:ctx_fail_1"]
	workers[0].workerState = "failed"
	workers[0].outcome = "failed"
	workers[1].workerState = "stopped"
	workers[1].outcome = "stopped"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _alerted(failed_index) or world.agents[stopped_index].reaction_kind == "startled":
		return _fail("Orca failed Worker did not react alone")
	world.controllers[failed_index]._process(2.0)
	world.agent_slots.on_orca_snapshot([run], "connected")
	if _alerted(failed_index):
		return _fail("Repeated Orca snapshot replayed the reaction")

	# 5b. Orca waiting: a confirmed approval wait uses the request board; a plain block rests.
	for orca_key in ["orca:ctx_fail_0", "orca:ctx_fail_1"]:
		world.agent_slots.release_orca_slot(orca_key)
		world.registry.records.erase(orca_key)
	world.agent_slots.orca_workers.clear()
	var wait_workers := []
	for number in range(2):
		wait_workers.append({"dispatchId": "ctx_wait_%d" % number, "taskId": "task_wait", "agent": "codex", "workerState": "ready",
			"dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "coding"})
	var wait_run := {"id": "run_wait", "objective": "fixture", "derivedStatus": "running",
		"tasks": [{"id": "task_wait", "title": "fixture", "status": "dispatched"}], "workers": wait_workers}
	world.agent_slots.on_orca_snapshot([wait_run], "connected")
	var approval_index: int = world.orca_slots["orca:ctx_wait_0"]
	var blocked_index: int = world.orca_slots["orca:ctx_wait_1"]
	wait_workers[0].requiresAction = true
	wait_workers[0].attentionCategories = ["approval"]
	wait_workers[1].workerState = "blocked"
	world.agent_slots.on_orca_snapshot([wait_run], "connected")
	_settle(approval_index)
	_settle(blocked_index)
	if world.controllers[approval_index].zone_name != "central" or world.controllers[blocked_index].agent_activity != "idle" or not world.cast.waiting_roam.has(blocked_index):
		return _fail("Orca waits not split: approval=%s blocked=%s" % [world.controllers[approval_index].zone_name, world.controllers[blocked_index].zone_name])
	world.agent_slots.on_orca_snapshot([wait_run], "connected")
	if world.controllers[approval_index].zone_name != "central" or world.controllers[approval_index].action_point == null:
		return _fail("Repeated Orca approval snapshot released the request-board slot")

	# 6. The NPC never touched agent state, and idles with a live tween.
	for orca_key in ["orca:ctx_wait_0", "orca:ctx_wait_1"]:
		world.agent_slots.release_orca_slot(orca_key)
		world.registry.records.erase(orca_key)
	world.agent_slots.orca_workers.clear()
	world.agent_slots.orca_completion_elapsed.clear()
	if world.orca_slots != slots_before[1] or world.live_sessions != slots_before[0]:
		return _fail("Slots changed")
	for record_key in world.registry.records:
		if not records_before.has(record_key) and not record_key.begins_with("codex:"):
			return _fail("Unexpected registry record: " + record_key)
	if world.registry.records.has("labor_armor") or world.registry.records.has("pochette_armor") or world.registry.records.has("ramen_armor") or not armor.node.idle_tween.is_valid():
		return _fail("NPC leaked into the registry or lost its idle loop")
	var pouch_gestures: int = pouch.node.gestures_played
	npc.on_arrival("idle", "hamlet")
	if pouch.node.gestures_played != pouch_gestures + 1 or ramen.node.gestures_played != 0:
		return _fail("Shop armor reacted outside its own role or zone")
	await create_timer(0.5).timeout
	if armor.node.bob == 0.0:
		return _fail("Idle loop did not move")
	print("ACTIVITY MAPPING PASS: request board routing and return, distinct wait pose, armor idle and gestures, one-shot failure reaction, tool/interrupted/disconnect/unknown/repeat exclusion, no registry or slot change")
	quit(0)
