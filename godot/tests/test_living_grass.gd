extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	var world = main.get_node("World")
	for _frame in range(5):
		await physics_frame
	var weeds: Array = world.interactions["meadow"]
	var weed = weeds[0]
	var actor = world.agents[0]
	var controller = world.controllers[0]
	var capture := DisplayServer.get_name() != "headless"
	if weeds.size() < 2 or weed.regrow_seconds != weed.WEED_REGROW_SECONDS or weed.reservation_state != "available":
		_fail("Meadow weeds are not reusable living resources")
		return
	if capture:
		root.size = Vector2i(1280, 720)
		world.camera.global_position = weed.global_position
		world.camera.zoom = Vector2.ONE * 2.0
		world.control_panel.controls_panel.hide()
		world.monitor_panel.hide()
		if not await _capture(world, weed, "/private/tmp/chiikawa-grass-full.png"):
			return
	world.cast.assign_agent_state(0, "coding")
	if controller.action_point != weed or weed.reservation_state != "occupied" or weed.reserve(1, "coding"):
		_fail("The first weed was not exclusively reserved")
		return
	if not actor.route.is_empty():
		actor.route_index = actor.route.size() - 1
	actor.global_position = weed.action_position
	await physics_frame
	await create_timer(0.35).timeout
	if weed.animation_state != "working":
		_fail("Grass pulling did not start")
		return
	await create_timer(1.2).timeout
	if weed.reservation_state not in ["depleted", "regrowing"] or weed.reserved_by != -1 or weed.work_tween != null:
		_fail("Pulled weed was not depleted and released")
		return
	if controller.action_point == null or controller.action_point == weed or controller.action_point.kind != "Weed":
		_fail("Coding did not continue at another weed")
		return
	if actor.task_state != "coding" or controller.agent_activity != "coding" or weed.reserve(1, "coding"):
		_fail("Depletion changed the observed activity or allowed premature reuse")
		return
	if capture and not await _capture(world, weed, "/private/tmp/chiikawa-grass-pulled.png"):
		return
	controller.clear_assignment()
	weed._process(0.01)
	if weed.reservation_state != "regrowing" or weed.reserve(1, "coding"):
		_fail("Regrowing weed accepted a reservation")
		return
	if capture:
		await create_timer(weed.regrow_seconds * 0.5).timeout
		if not await _capture(world, weed, "/private/tmp/chiikawa-grass-regrowing.png"):
			return
		await create_timer(weed.regrow_seconds * 0.55).timeout
	else:
		weed._process(weed.regrow_seconds)
	if weed.reservation_state != "available" or not weed.reserve(0, "coding"):
		_fail("The weed did not regrow for reuse")
		return
	weed.release(0)
	if capture and not await _capture(world, weed, "/private/tmp/chiikawa-grass-regrown.png"):
		return
	for index in range(1, weeds.size()):
		if not weeds[index].reserve(100 + index, "coding"):
			_fail("A free weed could not be reserved for the all-busy check")
			return
	world.cast.assign_agent_state(0, "coding")
	if controller.action_point != weed:
		_fail("Coding did not return to the regrown weed")
		return
	if not actor.route.is_empty():
		actor.route_index = actor.route.size() - 1
	actor.global_position = weed.action_position
	await physics_frame
	await create_timer(1.6).timeout
	if controller.action_point != null or weed.reserved_by != -1 or not controller.waiting_for_resource or actor.task_state != "coding":
		_fail("Coding did not wait when every weed was occupied or depleted")
		return
	weed._process(weed.regrow_seconds)
	if controller.action_point != weed or weed.reserved_by != 0 or weed.reservation_state != "occupied":
		_fail("Regrowth did not resume waiting coding work")
		return
	print("LIVING GRASS PASS: exclusive reservation, depletion, next weed, activity, regrowth, reuse, all-busy wait")
	quit(0)


func _fail(message: String) -> void:
	push_error("LIVING GRASS FAIL: " + message)
	quit(1)


func _capture(world: Node, weed: Node2D, path: String) -> bool:
	root.size = Vector2i(1280, 720)
	world.camera_director.follow_selected = false
	world.camera.global_position = weed.global_position
	world.camera.zoom = Vector2.ONE * 2.0
	await process_frame
	await process_frame
	if root.get_texture().get_image().save_png(path) != OK:
		_fail("Could not capture grass frame: " + path)
		return false
	return true
