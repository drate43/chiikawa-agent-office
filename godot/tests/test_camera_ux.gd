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
	world.set_process(false)
	var failures: Array[String] = []
	# An empty world spot: a click on a character selects it and hides the controls panel (the roads changed which spot the demo walkers cross).
	var world_point := Vector2(690, 390)
	for candidate in [Vector2(690, 390), Vector2(400, 200), Vector2(900, 200), Vector2(400, 560), Vector2(900, 560), Vector2(300, 400)]:
		var at: Vector2 = world.camera.position + (candidate - Vector2(640, 360)) # zoom 1 below
		if world.agents.all(func(actor): return actor.global_position.distance_to(at) > 150.0):
			world_point = candidate
			break
	var controls_point: Vector2 = world.control_panel.controls_host.global_position + Vector2(140, 280)
	world.camera.zoom = Vector2.ONE
	world.camera_director.follow_selected = true
	var drag_start: Vector2 = world.camera.position
	await _left(world_point, true)
	if not world.camera_director.follow_selected or world.camera.position != drag_start:
		failures.append("Left press moved camera or cancelled Follow before drag")
	await _motion(world_point + Vector2(32, 18), Vector2(32, 18), MOUSE_BUTTON_MASK_LEFT)
	await _left(world_point + Vector2(32, 18), false)
	if world.camera.position.distance_to(drag_start) < 20.0 or world.camera_director.follow_selected:
		failures.append("Left drag did not pan camera and release Follow")
	var click_start: Vector2 = world.camera.position
	await _left(world_point, true)
	await _left(world_point, false)
	if world.camera.position.distance_to(click_start) > 0.1:
		failures.append("Left click panned camera")
	var panel_start: Vector2 = world.camera.position
	await _left(controls_point, true)
	await _motion(controls_point + Vector2(35, 20), Vector2(35, 20), MOUSE_BUTTON_MASK_LEFT)
	await _left(controls_point + Vector2(35, 20), false)
	if world.camera.position.distance_to(panel_start) > 0.1:
		failures.append("Panel left drag also panned camera")
	var initial_zoom: float = world.camera.zoom.x
	await _wheel(world_point, MOUSE_BUTTON_WHEEL_UP)
	var world_zoom: float = world.camera.zoom.x
	print("CAMERA UX world wheel: %.3f -> %.3f" % [initial_zoom, world_zoom])
	if world_zoom <= initial_zoom:
		failures.append("World wheel did not zoom camera")
	for index in range(20):
		await _wheel(world_point, MOUSE_BUTTON_WHEEL_DOWN)
	var fit_width_zoom: float = world.camera_director.zoom_limits().x
	if not is_equal_approx(world.camera.zoom.x, fit_width_zoom):
		failures.append("World wheel did not fit the map width")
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
	var fit := InputEventKey.new()
	fit.keycode = KEY_F
	fit.pressed = true
	root.push_input(fit, true)
	await process_frame
	var visible_size: Vector2 = Vector2(root.size) / world.camera.zoom
	if world.camera_director.follow_selected or world.camera.position.distance_to(Vector2(world.world_size) / 2.0) > 0.1 or visible_size.x < world.world_size.x or visible_size.y < world.world_size.y:
		failures.append("Key F did not frame the full map")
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


func _left(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	root.push_input(event, true)
	await process_frame


func _motion(point: Vector2, relative: Vector2, mask: int) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.relative = relative
	event.button_mask = mask
	root.push_input(event, true)
	await process_frame
