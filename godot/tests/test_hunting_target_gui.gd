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
	var target = world.interactions["battle"][0]
	var actor = world.agents[0]
	var controller = world.controllers[0]
	controller.clear_assignment()
	world.camera_director.follow_selected = false
	world.camera.zoom = Vector2.ONE * 1.55
	world.camera.global_position = target.global_position
	world.camera.force_update_scroll()
	if not await _capture(world, "/private/tmp/chiikawa-hunting-target-ready.png"):
		return
	var markers: Array[String] = []
	target.action_marker.connect(func(_id: String, marker: String) -> void: markers.append(marker))
	world.cast.assign_agent_state(0, "debugging")
	var reacted := false
	for _frame in range(1500):
		await physics_frame
		if markers.has("react"):
			reacted = true
			break
	if not reacted or actor.global_position.distance_to(target.action_position) > 32.0 or not target.visible:
		_fail("Chiikawa did not walk to the visible target and trigger its reaction")
		return
	if not await _capture(world, "/private/tmp/chiikawa-hunting-target-react.png", 2):
		return
	var hidden := false
	for _frame in range(120):
		await physics_frame
		if not target.visible and target.cycle_sequence == 1:
			hidden = true
			break
	if not hidden or target.reserved_by != -1 or controller.agent_activity != "debugging":
		_fail("Target did not disappear and release the debugging actor")
		return
	if not await _capture(world, "/private/tmp/chiikawa-hunting-target-hidden.png", 2):
		return
	var returned := false
	for _frame in range(240):
		await physics_frame
		if target.visible and target.reservation_state == "available":
			returned = true
			break
	if not returned:
		_fail("Target did not return after the cooldown")
		return
	if not await _capture(world, "/private/tmp/chiikawa-hunting-target-returned.png", 2):
		return
	print("HUNTING TARGET GUI PASS: natural walk, visible reaction, disappearance, return")
	quit(0)


func _capture(world: Node, path: String, settle_frames: int = 12) -> bool:
	root.size = Vector2i(900, 600)
	world.camera.force_update_scroll()
	for _frame in range(settle_frames):
		await process_frame
	var frame: Image
	for _attempt in range(60):
		await process_frame
		frame = root.get_texture().get_image()
		if frame.get_pixel(450, 300).r > 0.1:
			break
	if frame.get_pixel(450, 300).r <= 0.1 or frame.save_png(path) != OK:
		_fail("Could not capture a rendered GUI frame: " + path)
		return false
	return true


func _fail(message: String) -> void:
	push_error("HUNTING TARGET GUI FAIL: " + message)
	quit(1)
