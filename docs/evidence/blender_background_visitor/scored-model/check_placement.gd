extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var folder := arguments[0]
	var candidate_path := arguments[1]
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(candidate_path))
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
	var asset: Dictionary = manifest.assets.values()[0]
	var entry: Dictionary = asset.frames[0]
	var candidate := Image.load_from_file(candidate_path.get_base_dir().path_join(entry.file))
	assert(candidate != null and not candidate.is_empty())
	var expected_pivot := -Vector2(entry.pivot[0], entry.pivot[1])
	if arguments.has("--normal-scene"):
		var texture_path := guest.texture.resource_path
		var expected_path := "res://assets/candidates/blender_background_visitor/front_scored/".path_join(entry.file)
		if guest.offset != expected_pivot or texture_path != expected_path \
				or FileAccess.get_sha256(texture_path) != entry.sha256:
			push_error("The normal scene uses a different asset or pivot from the scored sprite")
			quit(1)
			return
	else:
		guest.texture = ImageTexture.create_from_image(candidate)
		guest.offset = expected_pivot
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
	var fit: bool = not stall.has_point(point) and min_route_distance >= 45.0 and point.is_equal_approx(Vector2(974, 201)) and absf(painted_foot.y - point.y) <= 2.0
	print("STALL ", stall, " FOOT ", point, " PAINTED ", painted_foot, " WIDTH/HEIGHT ", Vector2(silhouette.size) * guest.scale, " ROUTE CLEARANCE ", min_route_distance, " FOLDED ", village.neighborhood_passers[0].role.art)
	if not fit:
		push_error("Stall placement has inadequate clearance or a displaced pivot")
		quit(1)
		return
	quit()
