extends "res://tests/test_idle_interior_view.gd"


func _drag(viewport: Viewport, start: Vector2, distance: Vector2) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.position = start
	button.global_position = start
	button.pressed = true
	viewport.push_input(button, true)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = start + distance
	motion.global_position = motion.position
	motion.relative = distance
	viewport.push_input(motion, true)
	button.position = motion.position
	button.global_position = motion.position
	button.pressed = false
	viewport.push_input(button, true)


func _wheel(viewport: Viewport, at: Vector2, direction: MouseButton) -> void:
	var wheel := InputEventMouseButton.new()
	wheel.button_index = direction
	wheel.position = at
	wheel.global_position = at
	wheel.pressed = true
	viewport.push_input(wheel, true)
	wheel.pressed = false
	viewport.push_input(wheel, true)


func _capture(id: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	await process_frame
	RenderingServer.force_draw()
	_check(root.get_texture().get_image().save_png(args[0].path_join(id + ".png")) == OK, "Saved " + id)


func _run() -> void:
	var world := VILLAGE.instantiate()
	world.save_path = "/tmp/idle-interior-zoom-%d.json" % OS.get_process_id()
	world.settings_path = world.save_path + ".cfg"
	world.live_bridge_enabled = false
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	var panel: PanelContainer = world.venue_panel
	var camera: Camera2D = world.camera_controller.camera
	for window_size: Vector2i in [Vector2i(800, 500), Vector2i(1440, 810)]:
		root.size = window_size
		for room: String in ["home", "ramen"]:
			world.venue_visits.cancel("chiikawa")
			world.environment_elapsed_offset = 560
			var state: Dictionary = world.resident_states[0]
			state.action = "home" if room == "home" else "eat"
			state.phase = "travel"
			state.route = PackedVector2Array([world.resident_nodes[0].position])
			state.route_index = 0
			world._tick_resident(0, 0.25)
			world.venue_selector.select(1 if room == "home" else 0)
			world._open_venue_panel()
			for frame in 3: await process_frame
			var camera_position := camera.position
			var camera_zoom := camera.zoom
			var actor: AnimatedSprite2D = world.venue_actors[0]
			var fit_scale := actor.global_scale
			var image_size: Vector2 = world.venue_image.get_global_rect().size
			var viewport_bounds := Rect2(Vector2.ZERO, Vector2(root.size))
			var fit_center: Vector2 = panel.room_center
			var id := "%s_%dx%d" % [room, window_size.x, window_size.y]
			for button: Button in [panel.zoom_out, panel.zoom_in, panel.fit_button, panel.close_button]:
				_check(viewport_bounds.encloses(button.get_global_rect()), "All viewing controls fit " + id)
			await _capture("fit_" + id)
			_click(root, panel.zoom_in.get_global_rect().get_center())
			_click(root, panel.zoom_in.get_global_rect().get_center())
			_check(is_equal_approx(panel.zoom, 2.25), "Two visible zoom-in clicks reach 225% " + id)
			_check(actor.global_scale.is_equal_approx(fit_scale * 2.25)
				and world.venue_image.get_global_rect().size.is_equal_approx(image_size * 2.25),
				"Resident and room contents enlarge together " + id)
			var stage_rect: Rect2 = panel.stage.get_global_rect()
			var drag: Vector2 = (stage_rect.get_center() - actor.global_position).limit_length(stage_rect.size.y * 0.45)
			_drag(root, stage_rect.get_center(), drag)
			_check(not fit_center.is_equal_approx(panel.room_center), "Dragging pans inside " + id)
			var message: Label = actor.get_node("RoomMessage")
			_check(stage_rect.encloses(message.get_global_rect()) and stage_rect.has_point(actor.global_position),
				"Resident and arrival cue fit the zoomed view " + id)
			await _capture("zoom_" + id)
			var anchor := stage_rect.get_center() + Vector2(6, 4)
			var room_point: Vector2 = world.venue_image.get_global_transform().affine_inverse() * anchor
			_wheel(root, anchor, MOUSE_BUTTON_WHEEL_UP)
			_check(is_equal_approx(panel.zoom, 3.0) and panel.zoom_in.disabled, "Wheel reaches maximum zoom " + id)
			_check((world.venue_image.get_global_transform() * room_point).distance_to(anchor) < 1, "Wheel keeps the pointed detail anchored " + id)
			_wheel(root, anchor, MOUSE_BUTTON_WHEEL_DOWN)
			_click(root, panel.zoom_out.get_global_rect().get_center())
			_check(panel.zoom < 2.0 and panel.zoom > 1.0, "Wheel and visible minus button reduce zoom " + id)
			_click(root, panel.fit_button.get_global_rect().get_center())
			_check(is_equal_approx(panel.zoom, 1.0) and panel.room_center.is_equal_approx(fit_center)
				and panel.zoom_out.disabled, "One click resets scale and pan " + id)
			_check(camera.position == camera_position and camera.zoom == camera_zoom, "Indoor gestures leave outdoor camera in place " + id)
			_click(root, panel.close_button.get_global_rect().get_center())
			_check(not panel.visible, "Return button closes room " + id)
	world.venue_selector.select(1)
	world._open_venue_panel()
	world.live_sessions.on_connection(true)
	world.live_sessions.on_snapshot([])
	world.live_sessions.on_session({"key": "codex:room-zoom", "provider": "codex", "sessionId": "room-zoom",
		"eventSequence": 1, "lastEvent": "turn_started", "lifecycle": "running", "currentActivity": "coding",
		"connected": true, "taskProgress": {"startedAt": 1}})
	world.tick_game(0.25)
	for frame in 3: await process_frame
	for window_size: Vector2i in [Vector2i(800, 500), Vector2i(1440, 810)]:
		root.size = window_size
		for frame in 3: await process_frame
		var badge: Label = panel.village_work
		var old_font_size := badge.get_theme_font_size("font_size")
		_click(root, panel.zoom_in.get_global_rect().get_center())
		_check(badge.visible and badge.text.contains("AI · Codex") and panel.get_global_rect().encloses(badge.get_global_rect())
			and not panel.stage.get_global_rect().intersects(badge.get_global_rect())
			and badge.get_theme_font_size("font_size") == old_font_size, "Active village work remains readable outside zoomed picture")
		await _capture("work_%dx%d" % [window_size.x, window_size.y])
	_key(root, KEY_ESCAPE)
	_check(not panel.visible, "Escape exits while zoomed")
	var save_path: String = world.save_path
	world.free()
	for suffix in ["", ".tmp", ".bak", ".cfg"]:
		DirAccess.remove_absolute(save_path + suffix)
	print("IDLE INTERIOR ZOOM ", "PASS" if failures == 0 else "%d FAIL" % failures)
	quit(0 if failures == 0 else 1)
