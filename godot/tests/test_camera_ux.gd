extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for frame in range(12):
		await process_frame
	var failures: Array[String] = []
	var world_point := Vector2(690, 390)
	var controls_point: Vector2 = world.control_panel.controls_host.global_position + Vector2(140, 280)
	var initial_zoom: float = world.camera.zoom.x
	await _wheel(world_point, MOUSE_BUTTON_WHEEL_UP)
	var world_zoom: float = world.camera.zoom.x
	print("CAMERA UX world wheel: %.3f -> %.3f" % [initial_zoom, world_zoom])
	if world_zoom <= initial_zoom:
		failures.append("World wheel did not zoom camera")
	world.camera.zoom = Vector2.ONE
	await _wheel(controls_point, MOUSE_BUTTON_WHEEL_DOWN)
	print("CAMERA UX controls wheel: camera=%.3f" % world.camera.zoom.x)
	if not is_equal_approx(world.camera.zoom.x, 1.0):
		failures.append("Controls wheel also zoomed camera")
	world.input_router.select_agent(1)
	for frame in range(3):
		await process_frame
	var detail_scroll: ScrollContainer = world.monitor_panel.detail_view.detail.get_parent().get_parent()
	var monitor_point: Vector2 = detail_scroll.global_position + detail_scroll.size * 0.5
	world.camera.zoom = Vector2.ONE
	await _wheel(monitor_point, MOUSE_BUTTON_WHEEL_DOWN)
	print("CAMERA UX monitor wheel: camera=%.3f scroll=%d" % [world.camera.zoom.x, detail_scroll.scroll_vertical])
	if not is_equal_approx(world.camera.zoom.x, 1.0):
		failures.append("Monitor wheel also zoomed camera")
	world.agents[1].move_speed = 0.0
	world.camera.global_position = world.agents[1].global_position
	world.camera.zoom = Vector2.ONE * 1.4
	world.camera_director.follow_selected = true
	var position_before: Vector2 = world.camera.position
	var reset := InputEventKey.new()
	reset.keycode = KEY_0
	reset.pressed = true
	root.push_input(reset, true)
	await process_frame
	print("CAMERA UX key 0: camera=%.3f follow=%s position=%s" % [world.camera.zoom.x, world.camera_director.follow_selected, world.camera.position])
	if not is_equal_approx(world.camera.zoom.x, 1.0):
		failures.append("Key 0 did not reset zoom")
	if not world.camera_director.follow_selected or world.camera.position.distance_to(position_before) > 0.1:
		failures.append("Key 0 changed Follow or camera position")
	if DisplayServer.get_name() != "headless":
		var screenshot := "/private/tmp/chiikawa-camera-ux-verified.png"
		if root.get_texture().get_image().save_png(screenshot) != OK:
			failures.append("GUI screenshot failed")
		print("CAMERA UX screenshot: %s" % screenshot)
	if not failures.is_empty():
		for failure in failures:
			push_error("CAMERA UX FAIL: " + failure)
		quit(1)
		return
	print("CAMERA UX PASS: world zoom, panel isolation, reset, Follow and position")
	quit(0)


func _wheel(point: Vector2, button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = true
	root.push_input(event, true)
	await process_frame
