extends SceneTree

# Synthetic trackpad events only: headless Godot has no real trackpad, so feel (direction/speed) needs a human check.
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://camera_gestures_fixture_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(10):
		await process_frame
	world.live_bridge.set_process(false)
	world.control_panel.resize_ui()
	var director = world.camera_director
	var camera: Camera2D = world.camera
	var world_point := Vector2(400, 300)
	_check(world.control_panel.controls_host.get_global_rect().has_point(world_point) == false and world.monitor_panel.get_global_rect().has_point(world_point) == false, "gesture point is over the world")

	# Pinch: zooms like the wheel, keeps Follow, clamps to the wheel limits.
	camera.zoom = Vector2.ONE * 0.6
	director.follow_selected = true
	await _push(_magnify(world_point, 1.2))
	_check(is_equal_approx(camera.zoom.x, 0.72), "pinch out zooms in (%s)" % camera.zoom.x)
	_check(director.follow_selected, "pinch keeps Follow like the wheel")
	for _i in range(30):
		await _push(_magnify(world_point, 1.3))
	_check(is_equal_approx(camera.zoom.x, director.ZOOM_MAX), "pinch clamps at max zoom")
	for _i in range(30):
		await _push(_magnify(world_point, 0.7))
	_check(is_equal_approx(camera.zoom.x, director.zoom_limits().x), "pinch clamps at min zoom")

	# Two-finger pan: moves like a drag, releases Follow, stays inside the world.
	camera.zoom = Vector2.ONE
	camera.global_position = Vector2(1000, 600)
	director.follow_selected = true
	await _push(_pan(world_point, Vector2(1, 0)))
	_check(camera.global_position.is_equal_approx(Vector2(1000 + director.PAN_GESTURE_SPEED, 600)), "pan moves camera along delta (%s)" % camera.global_position)
	_check(not director.follow_selected and not world.monitor_panel.follow_button.button_pressed, "pan releases Follow like a drag")
	for _i in range(200):
		await _push(_pan(world_point, Vector2(5, 5)))
	var half_view: Vector2 = world.get_viewport_rect().size / (camera.zoom * 2.0)
	_check(camera.global_position.is_equal_approx(Vector2(world.world_size) - half_view), "pan clamps at the world edge (%s)" % camera.global_position)
	await _push(_pan(world_point, Vector2(-1, 0)))
	_check(camera.global_position.x < Vector2(world.world_size).x - half_view.x, "pan back moves immediately after hitting the edge")

	# Camera modes give way to manual gestures.
	director.auto_camera_tour = true
	await _push(_pan(world_point, Vector2(1, 0)))
	_check(not director.auto_camera_tour, "pan stops T tour")
	director.auto_camera_tour = true
	await _push(_magnify(world_point, 1.1))
	_check(not director.auto_camera_tour, "pinch stops T tour")

	# Gestures over UI panels do not move the camera.
	var before: Vector2 = camera.global_position
	var before_zoom: Vector2 = camera.zoom
	var panel_point: Vector2 = world.monitor_panel.get_global_rect().get_center()
	await _push(_pan(panel_point, Vector2(3, 3)))
	await _push(_magnify(panel_point, 1.3))
	_check(camera.global_position == before and camera.zoom == before_zoom, "gestures over the monitor stay in the UI")

	# Zoom buttons on the minimap.
	var zoom_in: Button = world.minimap.find_child("ZoomInButton", true, false)
	var zoom_out: Button = world.minimap.find_child("ZoomOutButton", true, false)
	var fit: Button = world.minimap.find_child("ZoomFitButton", true, false)
	_check(zoom_in != null and zoom_out != null and fit != null, "zoom buttons exist")
	if zoom_in != null:
		var map_bounds: Rect2 = world.minimap.get_global_rect()
		for button in [zoom_in, zoom_out, fit]:
			_check(map_bounds.encloses(button.get_global_rect()) and not button.get_global_rect().intersects(Rect2(map_bounds.position + world.minimap.map_rect().position, world.minimap.map_rect().size)), "%s inside the minimap, outside the map" % button.name)
		camera.zoom = Vector2.ONE
		director.follow_selected = true
		await _click(zoom_in.get_global_rect().get_center())
		_check(is_equal_approx(camera.zoom.x, director.ZOOM_STEP), "+ button zooms in (%s)" % camera.zoom.x)
		_check(director.follow_selected, "+ button keeps Follow")
		await _click(zoom_out.get_global_rect().get_center())
		_check(is_equal_approx(camera.zoom.x, 1.0), "- button zooms out")
		camera.zoom = Vector2.ONE * director.ZOOM_MAX
		await process_frame
		_check(zoom_in.disabled and not zoom_out.disabled, "+ disabled at max zoom")
		camera.zoom = Vector2.ONE * director.zoom_limits().x
		await process_frame
		_check(zoom_out.disabled and not zoom_in.disabled, "- disabled at min zoom")
		await _click(fit.get_global_rect().get_center())
		var fit_zoom := minf(900.0 / world.world_size.x, 600.0 / world.world_size.y) * 0.96
		_check(is_equal_approx(camera.zoom.x, fit_zoom) and camera.position.is_equal_approx(Vector2(world.world_size) / 2.0), "fit button matches F")
		_check(root.gui_get_focus_owner() == null, "buttons do not steal keyboard focus")
	var guide: Label = world.control_panel.controls_help.find_child("Guide", true, false)
	_check("핀치" in guide.text and "두 손가락" in guide.text, "F1 guide lists trackpad controls")
	if failures == 0:
		print("CAMERA GESTURES PASS: synthetic pinch/pan zoom+move, clamp, Follow/tour release, UI isolation, minimap zoom buttons, F1 guide")
	quit(1 if failures else 0)


func _magnify(at: Vector2, factor: float) -> InputEventMagnifyGesture:
	var event := InputEventMagnifyGesture.new()
	event.position = at
	event.factor = factor
	return event


func _pan(at: Vector2, delta: Vector2) -> InputEventPanGesture:
	var event := InputEventPanGesture.new()
	event.position = at
	event.delta = delta
	return event


func _push(event: InputEvent) -> void:
	# A real trackpad moves the pointer first, which sets the hovered control.
	var motion := InputEventMouseMotion.new()
	motion.position = event.position
	root.push_input(motion, true)
	root.push_input(event, true)
	await process_frame


func _click(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion, true)
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = at
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		root.push_input(click, true)
	await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("CAMERA GESTURES FAIL: " + message)
