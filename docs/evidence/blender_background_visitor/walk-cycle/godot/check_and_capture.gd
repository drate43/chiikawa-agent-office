extends SceneTree

var _failures := 0
var _village: Node2D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var render := DisplayServer.get_name() != "headless"
	if render:
		if not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT) \
				or not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS) \
				or not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS):
			push_error("Expected transparent, borderless, no-focus capture host")
			quit(1)
			return
		root.transparent_bg = true
		DisplayServer.register_additional_output(self)
		print("Capture host transparent/no-focus/borderless: true/true/true")

	var viewport := SubViewport.new()
	viewport.size = Vector2i(1440, 810)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var village: Node2D = load("res://scenes/idle_village.tscn").instantiate()
	village.save_path = OS.get_temp_dir().path_join("pajama-walk-save-%d.json" % OS.get_process_id())
	village.settings_path = village.save_path + ".cfg"
	village.live_bridge_enabled = false
	viewport.add_child(village)
	_village = village
	village.process_mode = Node.PROCESS_MODE_DISABLED
	var guest: Sprite2D = village.get_node("PochettePajamaVisitor")
	var stall: Rect2 = village.armor_hub._booth_rects.pochette
	var camera: Camera2D = village.get_node("Camera2D")
	camera.position_smoothing_enabled = false
	camera.position = stall.get_center()
	camera.zoom = Vector2.ONE * 1.4
	camera.force_update_scroll()

	var start := Vector2(974.0, 201.0)
	var finish := start + Vector2(10.1142, 0.0)
	var graph: AStar2D = village.path_graph
	var minimum_distance := INF
	var art_root := "res://assets/candidates/blender_background_visitor/"
	var feet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		get_script().resource_path.get_base_dir().path_join("../art/support-feet.json")))
	var art_ready := guest.texture.resource_path.begins_with(art_root + "walk_cycle/idle/")
	_check(guest.is_visible_in_tree() and guest.position.is_equal_approx(start), "Initial position")
	_check(village.neighborhood_passers[0].role.art == "folded_book", "Existing passer")
	if not art_ready:
		_check("--allow-fallback" in OS.get_cmdline_user_args(), "Final walk assets are required")
		_check(guest.texture.resource_path.begins_with(art_root + "front_arms/"), "Fallback art")
		village.tick_game(8.5)
		_check(guest.position.is_equal_approx(start), "Fallback remains stationary")
		if render:
			await _capture(viewport, folder.path_join("fallback-idle.png"))
	else:
		_check(feet.fps == 6, "Authored frame rate")
		var idle_path := art_root + "walk_cycle/idle/background_visitor_0001.png"
		_check(guest.texture.resource_path == idle_path, "Front rest pose")
		var idle_manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(idle_path.get_base_dir().path_join("sprites.json")))
		var idle_entry: Dictionary = idle_manifest.assets.background_visitor.frames[0]
		_check(FileAccess.get_sha256(idle_path) == idle_entry.sha256, "Rest frame hash")
		_check(guest.offset == -Vector2(idle_entry.pivot[0], idle_entry.pivot[1]), "Rest pivot")
		if render:
			await _capture(viewport, folder.path_join("world-idle.png"))
		village.tick_game(4.0)
		for direction in ["right", "left"]:
			for index in range(4):
				village.tick_game(0.5 / 6.0 if index == 0 else 1.0 / 6.0)
				var progress := (index + 0.5) / 4.0
				var expected := start.lerp(finish, progress) if direction == "right" else finish.lerp(start, progress)
				var directory := art_root + "walk_cycle/" + String(direction) + "/"
				var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(directory + "sprites.json"))
				var entry: Dictionary = manifest.assets.background_visitor.frames[index]
				var image_path := directory + String(entry.file)
				_check(guest.position.is_equal_approx(expected), "Walk position %s %s" % [direction, index])
				_check(guest.texture.resource_path == image_path and not guest.flip_h, "Independent source frame")
				_check(FileAccess.get_sha256(image_path) == entry.sha256, "Frame hash")
				_check(guest.offset == -Vector2(entry.pivot[0], entry.pivot[1]), "Authored pivot")
				var silhouette := guest.texture.get_image().get_used_rect()
				var foot_error := absf((silhouette.end.y - 1 + guest.offset.y) * guest.scale.y)
				_check(foot_error <= 1.0, "Painted ground contact")
				var support_delta: Array = feet.directions[direction].support_deltas_px[index]
				var world_delta := (finish.x - start.x) / 4.0
				if direction == "left":
					world_delta = -world_delta
				_check(absf(world_delta + support_delta[0] * guest.scale.x) < 0.01, "Planted foot spacing")
				if render:
					await _capture(viewport, folder.path_join("world-walk-%s-%02d.png" % [direction, index + 1]))
			village.tick_game(0.5 / 6.0 + 0.01)
			var endpoint := finish if direction == "right" else start
			_check(guest.position.is_equal_approx(endpoint), "Rest endpoint")
			_check(guest.texture.resource_path.begins_with(art_root + "walk_cycle/idle/"), "Rest pose")
			if direction == "right":
				if render:
					await _capture(viewport, folder.path_join("world-rest-after-right.png"))
				village.tick_game(2.99)

	for step in range(12):
		var point := start.lerp(finish, float(step) / 11.0)
		_check(point.distance_to(village.armor_hub.anchors.pochette.entrance) >= 100.0, "Entrance clearance")
		_check(not stall.has_point(point), "Outside stall at %s" % point)
		for node in graph.get_point_ids():
			for next in graph.get_point_connections(node):
				var nearest := Geometry2D.get_closest_point_to_segment(point, graph.get_point_position(node), graph.get_point_position(next))
				minimum_distance = minf(minimum_distance, point.distance_to(nearest))

	_check(minimum_distance >= 45.0, "Route clearance")
	print("Art ready: ", art_ready, " | stall: ", stall, " | minimum route clearance: ", minimum_distance, " | failures: ", _failures)
	if render:
		DisplayServer.unregister_additional_output(self)
	quit(1 if _failures else 0)


func _capture(viewport: SubViewport, path: String) -> void:
	for resident in _village.resident_nodes:
		resident.set_label_density(true)
	var reactions: Dictionary = _village.armor_reactions
	_village.armor_reactions = {}
	_village.queue_redraw()
	await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	RenderingServer.force_draw(false)
	_check(viewport.get_texture().get_image().save_png(path) == OK, "Capture " + path)
	_village.armor_reactions = reactions
	_village.queue_redraw()


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error(description)
