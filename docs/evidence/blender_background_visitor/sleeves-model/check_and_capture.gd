extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var folder := arguments[0]
	var capture_name := arguments[1]
	var transparent := DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT)
	var no_focus := DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS)
	var borderless := DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS)
	if not transparent or not no_focus or not borderless:
		push_error("Capture host must be transparent, borderless and unable to take focus")
		quit(1)
		return
	root.transparent_bg = true
	DisplayServer.register_additional_output(self)
	print("Capture host transparent/no-focus/borderless: ", transparent, "/", no_focus, "/", borderless)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1440, 810)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var village: Node2D = load("res://scenes/idle_village.tscn").instantiate()
	village.save_path = folder.path_join("isolated-save.json")
	village.settings_path = folder.path_join("isolated-settings.cfg")
	village.live_bridge_enabled = false
	viewport.add_child(village)
	village.process_mode = Node.PROCESS_MODE_DISABLED
	var stall: Rect2 = village.armor_hub._booth_rects.pochette
	var guest: Sprite2D = village.get_node_or_null("PochettePajamaVisitor")
	if guest == null or not guest.is_visible_in_tree():
		push_error("Pajama visitor missing from normal village")
		quit(1)
		return
	var expected_path := "res://assets/candidates/blender_background_visitor/front_sleeves/background_visitor_0001.png"
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(expected_path.get_base_dir().path_join("sprites.json")))
	var entry: Dictionary = manifest.assets.background_visitor.frames[0]
	if guest.texture.resource_path != expected_path or FileAccess.get_sha256(expected_path) != entry.sha256 \
			or guest.offset != -Vector2(entry.pivot[0], entry.pivot[1]):
		push_error("The normal scene uses a different front asset or pivot")
		quit(1)
		return
	var point: Vector2 = guest.to_global(Vector2.ZERO)
	var img := guest.texture.get_image()
	var silhouette := img.get_used_rect()
	var painted_foot := guest.to_global(Vector2(-guest.offset.x, silhouette.end.y - 1.0) + guest.offset)
	var min_route_distance := INF
	var graph: AStar2D = village.path_graph
	for node: int in graph.get_point_ids():
		for next: int in graph.get_point_connections(node):
			var nearest := Geometry2D.get_closest_point_to_segment(point, graph.get_point_position(node), graph.get_point_position(next))
			min_route_distance = minf(min_route_distance, point.distance_to(nearest))
	var fit: bool = not stall.has_point(point) and min_route_distance >= 45.0 and point.is_equal_approx(Vector2(974, 201)) \
		and absf(painted_foot.y - point.y) <= 1.0 and is_equal_approx(guest.scale.y, 0.27) \
		and silhouette.size.y * guest.scale.y >= 52.0 and silhouette.size.y * guest.scale.y <= 58.0
	print("STALL ", stall, " FOOT ", point, " PAINTED ", painted_foot, " WIDTH/HEIGHT ", Vector2(silhouette.size) * guest.scale, " ROUTE CLEARANCE ", min_route_distance, " FOLDED ", village.neighborhood_passers[0].role.art)
	if not fit:
		push_error("Stall placement has inadequate clearance or a displaced pivot")
		quit(1)
		return
	if not DisplayServer.get_name().matchn("headless"):
		var camera: Camera2D = village.get_node("Camera2D")
		camera.position_smoothing_enabled = false
		camera.position = stall.get_center()
		camera.zoom = Vector2.ONE * 1.4
		camera.force_update_scroll()
		await process_frame
		RenderingServer.force_draw(false)
		await process_frame
		RenderingServer.force_draw(false)
		if viewport.get_texture().get_image().save_png(folder.path_join(capture_name)) != OK:
			quit(1)
			return
	DisplayServer.unregister_additional_output(self)
	quit()
