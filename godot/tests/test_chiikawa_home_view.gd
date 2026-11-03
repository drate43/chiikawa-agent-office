extends SceneTree

const CAPTURE := "res://../docs/images/captures/world/homes/chiikawa-home-interior-1280x720.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var gui := DisplayServer.get_name() != "headless"
	if gui:
		root.size = Vector2i(1280, 720)
		DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://chiikawa_home_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.camera.position = world.ZONES.hamlet
	world.camera.zoom = Vector2.ONE * 1.5
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	for _frame in range(3):
		await process_frame
	var before_position: Vector2 = world.camera.position
	var before_zoom: Vector2 = world.camera.zoom
	var room = world.house_interior
	if gui:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = root.get_canvas_transform() * world.get_node("VillageArt").chiikawa_home_rect().get_center()
		event.pressed = true
		Input.parse_input_event(event)
		await process_frame
	else:
		room.open_house("chiikawa_home")
	if not room.room.visible or room.room_kind != "chiikawa_home" or not room.occupant_key.is_empty():
		_fail("Chiikawa home did not open as an unoccupied view")
		return
	if gui:
		for _frame in range(3):
			await process_frame
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAPTURE.get_base_dir()))
		RenderingServer.force_draw()
		if root.get_texture().get_image().save_png(ProjectSettings.globalize_path(CAPTURE)) != OK:
			_fail("Could not save room GUI capture")
			return
	room.close()
	if room.room.visible or world.camera.position != before_position or world.camera.zoom != before_zoom:
		_fail("Returning from the house changed the camera")
		return
	print("CHIIKAWA HOME VIEW PASS: house click/open, no invented occupant, camera return; GUI=" + str(gui))
	quit(0)


func _fail(message: String) -> void:
	push_error("CHIIKAWA HOME VIEW FAIL: " + message)
	quit(1)
