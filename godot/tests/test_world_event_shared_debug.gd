extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "user://shared_event_debug_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	world.social_director.social_cooldown = 9999.0
	for index in range(3):
		world.cast.stop_waiting_roam(index)
		world.controllers[index].clear_assignment()
		world.agents[index].clear_reaction()
		world.agents[index].set_sleeping(false)
		world.agents[index].controlled = false
		world.agents[index].visible = index < 2
	world.agents[0].position = Vector2(1000, 915)
	world.agents[1].position = Vector2(1120, 915)
	world.world_events.global_cooldown = 0.0
	var records_before: Dictionary = world.registry.records.duplicate(true)
	if not world.world_events.try_start("C"):
		return _fail("Two unassigned residents did not start event C")
	var overlay = world.debug_overlay
	if overlay.village_events.size() != 1 or overlay.village_events[0].characters != ["chiikawa", "hachiware"]:
		return _fail("Unassigned event start is missing from the shared log")
	overlay.toggle()
	var shown: String = overlay.body.get_parsed_text()
	if not shown.contains("가상 마을 연출") or not shown.contains("chiikawa, hachiware"):
		return _fail("F2 does not show the shared event without a selected session")
	world.cast.assign_agent_state(0, "coding")
	if not world.world_events.active.is_empty() or overlay.village_events.size() != 2:
		return _fail("Event cancellation was not logged")
	var end: Dictionary = overlay.village_events[1]
	if end.status != "중단" or end.reason != "activity_changed" or end.characters != ["chiikawa", "hachiware"]:
		return _fail("Cancellation lost its original shared ownership or reason")
	overlay.refresh()
	shown = overlay.body.get_parsed_text()
	if not shown.contains("중단") or not shown.contains("activity_changed"):
		return _fail("F2 does not show the cancellation reason")
	if world.registry.records != records_before:
		return _fail("A fictional village event changed the real event registry")
	print("WORLD EVENT SHARED DEBUG PASS: unassigned start, F2 display, mid-event assignment, cancellation reason, registry unchanged")
	main.free()
	quit(0)


func _fail(message: String) -> void:
	push_error("WORLD EVENT SHARED DEBUG FAIL: " + message)
	quit(1)
