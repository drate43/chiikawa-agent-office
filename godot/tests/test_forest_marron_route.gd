extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(5):
		await physics_frame
	world.set_process(false)
	for index in range(1, world.agents.size()):
		world.controllers[index].clear_assignment()
		world.controllers[index].set_process(false)
		world.agents[index].set_physics_process(false)
		world.agents[index].global_position = Vector2(1000, 1100)
	var actor = world.agents[0]
	var controller = world.controllers[0]
	for expanded in [false, true]:
		if expanded:
			world.map_switcher.apply_map_comparison(true, false)
			for _frame in range(5):
				await physics_frame
		controller.clear_assignment()
		actor.global_position = world.ZONE_INFO.forest.roadEntry
		world.cast.assign_agent_state(0, "researching")
		var point = controller.action_point
		if point == null or controller.zone_name != "forest_marron" or point.kind != "MarronPatch":
			_fail("Researching chose a different forest destination")
			return
		if actor.route.is_empty() or actor.route[-1].distance_to(point.action_position) > 0.1:
			_fail("Route does not end at the reserved marron point")
			return
		var arrived := false
		for _frame in range(1200):
			await physics_frame
			if controller.behavior_state == "Working" and actor.global_position.distance_to(point.action_position) < 20.0:
				arrived = true
				break
		if not arrived:
			_fail("Actor did not walk to the marron branch")
			return
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(900, 600)
		world.camera_director.follow_selected = false
		world.camera.global_position = world.ZONES.forest_marron
		world.camera.zoom = Vector2.ONE * 2.2
		world.camera.force_update_scroll()
		for _frame in range(5):
			await process_frame
		RenderingServer.force_draw()
		if root.get_texture().get_image().save_png("/private/tmp/chiikawa-marron-branch.png") != OK:
			_fail("Could not capture the marron branch")
			return
	print("FOREST MARRON ROUTE PASS: base and expanded actors walked to the dedicated forest branch")
	quit(0)


func _fail(message: String) -> void:
	push_error("FOREST MARRON ROUTE FAIL: " + message)
	quit(1)
