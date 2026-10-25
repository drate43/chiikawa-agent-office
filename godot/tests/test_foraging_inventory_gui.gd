extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	for _frame in range(5):
		await physics_frame
	var actor = world.agents[0]
	var controller = world.controllers[0]
	controller.clear_assignment()
	world.cast.assign_agent_state(0, "researching")
	var gathered := false
	for _frame in range(1500):
		await physics_frame
		if controller.foraged_items == 1:
			gathered = true
			break
	if not gathered:
		_fail("Chiikawa did not reach a bush and gather an item")
		return
	if not await _capture(world, actor, "/private/tmp/chiikawa-inventory-gathered.png"):
		return
	controller.dwell_remaining = 0.0
	world.cast.assign_agent_state(0, "idle")
	if controller.action_point == null or controller.action_point.kind != "RestSpot":
		_fail("Idle did not reserve a rest spot")
		return
	world.camera.zoom = Vector2.ONE * 1.4
	world.camera.global_position = controller.action_point.action_position
	world.camera.force_update_scroll()
	var eating := false
	for _frame in range(1500):
		await physics_frame
		if controller.action_point != null and controller.action_point.food_visible:
			eating = true
			break
	if not eating or controller.foraged_items != 0 or controller.zone_name != "rest" or actor.global_position.distance_to(controller.action_point.action_position) > 32.0:
		_fail("Chiikawa did not walk to rest and consume the gathered item")
		return
	if not await _capture(world, actor, "/private/tmp/chiikawa-inventory-eating.png", 3):
		return
	var finished := false
	for _frame in range(180):
		await physics_frame
		if not controller.action_point.food_visible and controller.action_point.animation_state == "working":
			finished = true
			break
	if not finished or controller.foraged_items != 0:
		_fail("Food did not disappear after one meal while rest continued")
		return
	if not await _capture(world, actor, "/private/tmp/chiikawa-inventory-resting.png"):
		return
	print("FORAGING INVENTORY GUI PASS: natural travel, gathering, one meal, food cleared, rest continues")
	quit(0)


func _capture(world: Node, actor: Node2D, path: String, settle_frames: int = 12) -> bool:
	root.size = Vector2i(900, 600)
	world.camera_director.follow_selected = false
	world.camera.zoom = Vector2.ONE * 1.4
	world.camera.global_position = actor.global_position
	world.camera.force_update_scroll()
	for _frame in range(settle_frames):
		await process_frame
	var frame: Image
	for _attempt in range(60):
		await process_frame
		frame = root.get_texture().get_image()
		if frame.get_pixel(450, 300).r > 0.1:
			break
	if frame.get_pixel(450, 300).r <= 0.1:
		_fail("GUI viewport remained black: " + path)
		return false
	if frame.save_png(path) != OK:
		_fail("Could not save GUI frame: " + path)
		return false
	return true


func _fail(message: String) -> void:
	push_error("FORAGING INVENTORY GUI FAIL: " + message)
	quit(1)
