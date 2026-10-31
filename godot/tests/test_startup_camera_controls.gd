extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1440, 810)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/startup_camera_controls_%d.cfg" % OS.get_process_id()
	var settings := ConfigFile.new()
	settings.set_value("village", "map", "expanded_candidate")
	assert(settings.save(world.map_settings_path) == OK)
	root.add_child(main)
	world.live_bridge.set_process(false)
	for frame in range(12):
		await process_frame
	assert(world.expanded_map)
	var expected_startup_zoom: float = minf(0.85, world.get_viewport_rect().size.y / float(world.WORLD_SIZE.y))
	assert(is_equal_approx(world.camera.zoom.x, expected_startup_zoom), "Expected startup zoom %s, got %s" % [expected_startup_zoom, world.camera.zoom.x])
	assert(world.minimap.visible)
	assert(world.control_panel.controls_host.find_child("CameraControlsHint", true, false).visible)
	if DisplayServer.get_name() != "headless":
		var usable := DisplayServer.screen_get_usable_rect(DisplayServer.SCREEN_PRIMARY)
		var window_rect := Rect2i(root.position, root.size)
		assert(usable.encloses(window_rect))
		print("STARTUP WINDOW: %s within %s" % [window_rect, usable])
	var before_zoom: float = world.camera.zoom.x
	var wheel := InputEventMouseButton.new()
	wheel.position = Vector2(760, 370)
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	root.push_input(wheel, true)
	await process_frame
	assert(world.camera.zoom.x > before_zoom)
	var before_drag: Vector2 = world.camera.position
	var press := InputEventMouseButton.new()
	press.position = Vector2(760, 370)
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	root.push_input(press, true)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(790, 370)
	motion.relative = Vector2(30, 0)
	root.push_input(motion, true)
	var release := InputEventMouseButton.new()
	release.position = motion.position
	release.button_index = MOUSE_BUTTON_RIGHT
	root.push_input(release, true)
	await process_frame
	assert(world.camera.position.distance_to(before_drag) > 10.0)
	var mini_point: Vector2 = world.minimap.get_global_rect().position + world.minimap.map_rect().position + Vector2(20, 20)
	var click := InputEventMouseButton.new()
	click.position = mini_point
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	await process_frame
	assert(world.camera_director.follow_selected == false)
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw()
		var capture := ProjectSettings.globalize_path("res://../docs/images/captures/ui/navigation/village-startup-controls-1440x810.png")
		assert(root.get_texture().get_image().save_png(capture) == OK)
	print("STARTUP CAMERA PASS: expanded restore, viewport-fitted zoom %.3f, wheel, right drag, minimap" % expected_startup_zoom)
	quit(0)
