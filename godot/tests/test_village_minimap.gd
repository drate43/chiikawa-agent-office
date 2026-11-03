extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://minimap_fixture_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(10):
		await process_frame
	world.live_bridge.set_process(false)
	world.control_panel.resize_ui()
	var map = world.minimap
	_check(map.mouse_filter == Control.MOUSE_FILTER_IGNORE and map.focus_mode == Control.FOCUS_NONE, "map ignores mouse and focus")
	_check(map.world_to_map(Vector2.ZERO).is_equal_approx(map.map_rect().position), "world origin")
	_check(map.world_to_map(Vector2(world.WORLD_SIZE)).is_equal_approx(map.map_rect().end), "actual world extent")
	_check(map.world_to_map(Vector2(world.WORLD_SIZE) * 0.5).is_equal_approx(map.map_rect().get_center()), "world center")
	_check(is_equal_approx(map.map_rect().size.aspect(), float(world.WORLD_SIZE.x) / world.WORLD_SIZE.y), "map aspect ratio")
	_check(world.ZONES.size() == world.LAYOUT.zones.size() and world.paths.size() == world.LINKS.size(), "all layout zones and paths")
	_check(map.actor_points().size() == world.agents.size(), "only actual main characters")
	var old_position: Vector2 = world.agents[0].position
	world.agents[0].position = Vector2(1700, 500)
	_check(map.actor_points()[0].is_equal_approx(map.world_to_map(world.agents[0].global_position)), "moving character position")
	world.agents[0].position = old_position
	var resident := Node2D.new()
	world.add_child(resident)
	resident.position = Vector2(1780, 565)
	world.resident_manager.orca_residents["minimap_fixture"] = resident
	_check(map.actor_points(true).size() == 1, "resident appears without registry history")
	resident.position += Vector2(50, 20)
	_check(map.actor_points(true)[0].is_equal_approx(map.world_to_map(resident.global_position)), "resident movement")
	resident.queue_free()
	_check(map.actor_points(true).is_empty(), "queued departure is omitted immediately")
	await process_frame
	_check(map.actor_points(true).is_empty(), "freed resident reference is omitted")
	world.resident_manager.orca_residents.erase("minimap_fixture")
	for zoom in [0.8, 1.55]:
		world.camera.zoom = Vector2.ONE * zoom
		world.camera.position = Vector2(1850, 800)
		world.camera.force_update_scroll()
		await process_frame
		var inverse: Transform2D = root.get_canvas_transform().affine_inverse()
		var expected := Rect2(inverse * Vector2.ZERO, Vector2(900, 600) / zoom).intersection(Rect2(Vector2.ZERO, Vector2(world.WORLD_SIZE)))
		_check(map.camera_world_rect().is_equal_approx(expected), "camera canvas transform and clipping at zoom %s" % zoom)
	var map_bounds: Rect2 = map.get_global_rect()
	_check(map_bounds.position.x == 12 and map_bounds.end.y == 584 and not map_bounds.intersects(world.control_panel.controls_host.get_global_rect()), "900x600 lower left placement")
	world.camera_director.follow_selected = true
	var click := InputEventMouseButton.new()
	click.position = map_bounds.position + map.world_to_map(Vector2(1200, 500))
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	_check(world.camera.global_position.distance_to(Vector2(1200, 500)) < 1.0 and not world.camera_director.follow_selected, "map click moves camera and releases Follow")
	var motion := InputEventMouseMotion.new()
	motion.position = map_bounds.position + map.world_to_map(Vector2(1600, 600))
	root.push_input(motion, true)
	_check(world.camera.global_position.distance_to(Vector2(1600, 600)) < 1.0, "map drag moves camera")
	click.pressed = false
	root.push_input(click, true)
	var after_release: Vector2 = world.camera.global_position
	motion.position = map_bounds.position + map.world_to_map(Vector2(1700, 650))
	root.push_input(motion, true)
	_check(world.camera.global_position == after_release, "map drag stops on release")
	var old_zoom: Vector2 = world.camera.zoom
	var wheel := InputEventMouseButton.new()
	wheel.position = map_bounds.get_center()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	root.push_input(wheel, true)
	await process_frame
	_check(world.camera.zoom.x < old_zoom.x, "wheel passes through map to world camera")
	world.input_router.select_agent(1)
	world.control_panel.resize_ui()
	_check(not map_bounds.intersects(world.monitor_panel.get_global_rect()), "no monitor overlap")
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	_check(map.visible, "village view keeps map visible")
	world.village_view_mode = false
	world.control_panel.update_village_panels()
	_check(map.visible, "village view restores map")
	world.mock_demo.start_mock_village_demo()
	_check(not map.visible, "mock demo hides map")
	world.mock_demo.stop_mock_village_demo()
	_check(map.visible, "mock stop restores map")
	world.control_panel.controls_help.show()
	await process_frame
	_check(not map.visible, "help does not overlap map")
	world.control_panel.controls_help.hide()
	await process_frame
	_check(map.visible, "help close restores map")
	var buttons: Array[Rect2] = []
	for button_name in ["ZoomInButton", "ZoomOutButton", "ZoomFitButton"]:
		buttons.append(map.find_child(button_name, true, false).get_global_rect())
	_check(buttons.all(func(rect: Rect2) -> bool: return rect.size == Vector2(32, 32) and is_equal_approx(rect.position.x, buttons[0].position.x)), "zoom buttons are a 32x32 column")
	_check(buttons[0].end.y <= buttons[1].position.y and buttons[0].position.x >= map_bounds.position.x + map.map_rect().end.x, "column runs down, right of the map")
	# Interactive runs start folded; a folded map ignores clicks until the mouse opens it.
	_check(not map.hover_fold and map.expanded, "headless keeps the map open")
	map.hover_fold = true
	map.expanded = false
	click.pressed = true
	click.position = map_bounds.position + map.world_to_map(Vector2(300, 300))
	var before_folded_click: Vector2 = world.camera.global_position
	map._input(click)
	_check(not map.dragging and world.camera.global_position == before_folded_click, "folded map ignores clicks")
	map.button_column.visible = map.expanded # what _process does; a folded map shows only its title bar
	_check(not map.button_column.visible, "folded map hides the zoom buttons")
	map.hover_fold = false
	map.expanded = true
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var path := "/private/tmp/chiikawa-minimap-900x600.png"
		_check(root.get_texture().get_image().save_png(path) == OK, "GUI capture " + path)
	if failures == 0:
		print("MINIMAP PASS: coordinates, actors, camera click/drag, zoom, 900x600 placement, view/demo/help lifecycle")
	quit(1 if failures else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("MINIMAP FAIL: " + message)
