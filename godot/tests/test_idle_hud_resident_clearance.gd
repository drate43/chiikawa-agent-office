extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE HUD CLEARANCE FAIL: " + message)


func _mouse(viewport: Viewport, point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	viewport.push_input(event, true)


func _click(viewport: Viewport, point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		viewport.push_input(event, true)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var baseline := args.has("before")
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var village := SCENE.instantiate()
	village.save_path = "/tmp/hud-clearance-%d.json" % OS.get_process_id()
	village.settings_path = village.save_path + ".cfg"
	village.live_bridge_enabled = false
	viewport.add_child(village)
	village.set_process(false)
	village.set_physics_process(false)
	var actor: Node2D = village.resident_nodes[1]
	actor.position = village.path_graph.get_point_position(5216)
	actor.play_action("rest", Vector2.DOWN)
	actor.show()
	var button: Button = village.decor_button
	for shape: Vector2i in [Vector2i(800, 500), Vector2i(1440, 810)]:
		viewport.size = shape
		await process_frame
		for zoom: float in [1.6, 3.0]:
			var controller: Node = village.camera_controller
			controller._set_zoom(controller.full_zoom * zoom)
			actor.position = village.path_graph.get_point_position(5216)
			var target := button.get_global_rect().get_center()
			controller.move_to(actor.sprite_bounds().get_center() -
				(target - Vector2(shape) / 2.0) / controller.camera.zoom)
			_mouse(viewport, Vector2(8, 8))
			button.release_focus()
			village._process(0.0)
			var body: Rect2 = viewport.canvas_transform * actor.sprite_bounds()
			_check(body.has_point(target), "resident behind button at %s × %.1f" % [shape, zoom])
			_check(button.modulate.a == 1.0 if baseline else button.modulate.a <= 0.15,
				"resident remains readable during normal observation")
			if args.size() == 2:
				await RenderingServer.frame_post_draw
				var path := "%s/%s_%dx%d_zoom%.1f.png" % [args[0], args[1], shape.x, shape.y, zoom]
				_check(viewport.get_texture().get_image().save_png(path) == OK, "capture " + path)
			_mouse(viewport, target)
			village._process(0.0)
			_check(is_equal_approx(button.modulate.a, 1.0), "pointer restores legibility")
			_click(viewport, target)
			_check(village.decor_panel.visible, "original button position opens decor panel")
			village.decor_panel.hide()
			button.grab_focus()
			_mouse(viewport, Vector2(8, 8))
			village._process(0.0)
			_check(is_equal_approx(button.modulate.a, 1.0), "keyboard focus restores legibility")
			button.release_focus()
			controller.move_to(actor.position)
			village._process(0.0)
			_check(is_equal_approx(button.modulate.a, 1.0), "uncovered target returns to full opacity")
			await _check_observation(village, viewport, actor, shape, zoom, args)
	var path: String = village.save_path
	viewport.free()
	for suffix in ["", ".bak", ".tmp", ".cfg"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE HUD CLEARANCE: ", "PASS" if failures == 0 else "%d FAIL" % failures)
	quit(1 if failures else 0)


func _check_observation(village: Node, viewport: Viewport, actor: Node2D, shape: Vector2i, zoom: float, args: PackedStringArray) -> void:
	village._layout_hud()
	var button: Button = village.observation_button
	var original := button.get_global_rect()
	var controller: Node = village.camera_controller
	controller.move_to(controller.bounds.get_center())
	actor.position += viewport.canvas_transform.affine_inverse() * original.get_center() - actor.sprite_bounds().get_center()
	var body: Rect2 = viewport.canvas_transform * actor.sprite_bounds()
	_check(body.has_point(original.get_center()), "resident crosses the observation target")
	button.grab_focus()
	_mouse(viewport, Vector2(8, 8))
	village._process(0.0)
	_check(button.get_global_rect() == original and is_equal_approx(button.modulate.a, 1.0), "focused target stays put")
	button.release_focus()
	_mouse(viewport, original.get_center())
	village._process(0.0)
	_check(button.get_global_rect() == original and is_equal_approx(button.modulate.a, 1.0), "hovered target stays put")
	_mouse(viewport, Vector2(8, 8))
	village._process(0.0)
	var visible_target := button.get_global_rect()
	if shape.x == 800:
		_check(not body.intersects(visible_target) and is_equal_approx(button.modulate.a, 1.0),
			"compact observation button clears the resident at full opacity")
	else:
		_check(visible_target == original and button.modulate.a <= 0.15, "desktop lower button remains stationary")
	_check(viewport.get_visible_rect().encloses(visible_target), "entire button stays inside viewport")
	if args.size() == 2:
		await RenderingServer.frame_post_draw
		var path := "%s/%s_observe_%dx%d_zoom%.1f.png" % [args[0], args[1], shape.x, shape.y, zoom]
		_check(viewport.get_texture().get_image().save_png(path) == OK, "capture " + path)
	_mouse(viewport, visible_target.get_center())
	village._process(0.0)
	_click(viewport, visible_target.get_center())
	_check(village.observation_mode, "clicking visible button enters observation mode")
	_click(viewport, visible_target.get_center())
	_check(not village.observation_mode, "clicking same target exits observation mode")
	button.release_focus()
