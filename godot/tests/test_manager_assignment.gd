extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(6):
		await physics_frame
	var actor = world.agents[0]
	var controller = world.controllers[0]
	actor.controlled = false
	controller.clear_assignment()
	var armor = world.staff_npcs.figures.labor_armor.node
	var gestures: int = armor.gestures_played
	world.cast.assign_agent_state(0, "coding", true)
	if world.cast.active_manager_visits.get(0) != "coding" or controller.action_point != null or controller.agent_activity != "coding" or actor.task_state != "coding" or actor.route.is_empty():
		return _fail("Confirmed work did not begin a game-only manager visit")
	if actor.route[-1].distance_to(world.ZONE_INFO.central.requestBoard.position) > 70.0:
		return _fail("Manager route missed the request board")
	var route_before: PackedVector2Array = actor.route.duplicate()
	controller.request_activity("coding", true)
	if actor.route != route_before or world.cast.active_manager_visits.get(0) != "coding":
		return _fail("Repeated work snapshot interrupted the one-time visit")
	actor.global_position = route_before[-1]
	actor._arrive()
	if world.cast.active_manager_visits.has(0) or armor.gestures_played != gestures + 1 or controller.zone_name != "meadow" or controller.action_point == null or controller.action_point.kind != "Weed":
		return _fail("Manager handoff did not continue to the confirmed work zone")
	world.cast.assign_agent_state(0, "coding", true)
	if world.cast.requested_manager_visits.has(0) or armor.gestures_played != gestures + 1:
		return _fail("Duplicate work assignment replayed the handoff")
	controller.clear_assignment()
	world.cast.assign_agent_state(0, "planning", true)
	if world.cast.active_manager_visits.get(0) != "planning":
		return _fail("A new assignment could not start its own visit")
	world.cast.assign_agent_state(0, "testing")
	if world.cast.active_manager_visits.has(0) or controller.zone_name != "exam" or controller.action_point == null or controller.action_point.kind != "ExamDesk" or armor.gestures_played != gestures + 1:
		return _fail("Activity change did not cancel the manager visit")
	world.cast.assign_agent_state(0, "completed")
	if world.cast.active_manager_visits.has(0) or controller.zone_name != "central" or controller.action_point == null or armor.gestures_played != gestures + 1:
		return _fail("Completion incorrectly replayed assignment handoff")
	controller.clear_assignment()
	world.cast.assign_agent_state(0, "planning", true)
	actor.navigation_failed.emit()
	if world.cast.active_manager_visits.has(0) or controller.agent_activity != "idle" or actor.task_state != "idle":
		return _fail("Failed manager navigation kept a stale visit or observed activity")
	world.cast.assign_agent_state(0, "planning")
	if controller.zone_name != "study" or controller.action_point == null:
		return _fail("The same observed work could not recover after navigation failure")
	var key := "codex:manager_fail"
	var session := {"key": key, "provider": "codex", "sessionId": "manager_fail", "currentActivity": "coding", "state": "coding", "lastEvent": "session_started", "lifecycle": "running", "connected": true, "connectionStatus": "connected", "eventSequence": 1}
	world.agent_slots.on_live_session(session)
	if not world.live_sessions.has(key):
		return _fail("Live worker was not assigned to a character")
	var live_index: int = world.live_sessions[key]
	if world.cast.active_manager_visits.get(live_index) != "coding":
		return _fail("New known Live work did not visit the manager")
	var failed := session.duplicate()
	failed.lifecycle = "failed"
	failed.eventSequence = 2
	world.agent_slots.on_live_session(failed)
	if world.cast.active_manager_visits.has(live_index) or world.agents[live_index].reaction_kind != "startled" or world.controllers[live_index].agent_activity != "idle":
		return _fail("Failed Live work continued its manager visit")
	print("MANAGER ASSIGNMENT PASS: one-time known-work visit, duplicate guard, handoff, cancellation, navigation recovery, failed Live exclusion")
	quit(0)


func _fail(message: String) -> void:
	push_error("MANAGER ASSIGNMENT FAIL: " + message)
	quit(1)
