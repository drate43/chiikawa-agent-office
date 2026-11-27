extends SceneTree

const Training := preload("res://scripts/idle_game/idle_training_ground.gd")
const MapExtension := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const Terrain := preload("res://scripts/idle_game/idle_open_ground.gd")
const RouteGraph := preload("res://scripts/idle_game/idle_route_graph.gd")
const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")

const WALK_CLEARANCE := 8.0


class TrainingCanvas extends Node2D:
	var ground := Training.new()
	var draw_count := 0

	func _draw() -> void:
		ground.draw(self)
		draw_count += 1


var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var full := MapExtension.build(base)
	var graph := RouteGraph.build(full.content.paths)
	var original_nodes := graph.get_point_count()
	var original_route := graph.get_id_path(2025, 2006)
	var canvas := TrainingCanvas.new()
	var ground := canvas.ground
	for mode in ["base", "east"]:
		ground.configure(graph, mode)
		check(not ground.enabled and ground.anchors.is_empty(), mode + " has no training facility")
		check(ground.hit_test(Vector2(2400, 250)) == "", mode + " has no training clicks")
	ground.configure(graph, "full")
	check(ground.enabled, "full map has all four training marks")
	var expected := {"practice": [2005, 2006], "recovery": [2031, 2030]}
	for role: String in expected:
		var ids: Array = expected[role]
		var plate: Rect2 = ground._signs[role]
		check(ground.hit_test(plate.get_center()) == role, role + " sign matches its foot markers")
		_check_footprint(plate, Terrain.water)
		for edge: Array in full.content.paths.edges:
			var start := graph.get_point_position(int(edge[0]))
			var end := graph.get_point_position(int(edge[1]))
			check(not PropLayout.segment_intersects_rect(start, end, plate.grow(WALK_CLEARANCE)),
				role + " sign clears the 8px walking band: " + str([edge, start, end, plate.grow(WALK_CLEARANCE)]))
		for index in range(ids.size()):
			var id := int(ids[index])
			var feet: Vector2 = ground.anchors[role][index]
			check(feet == graph.get_point_position(id), role + " marker matches the actor's actual foot")
			check(ground.hit_test(feet) == role, role + " actor foot is clickable")
			check(ground.hit_test(feet + Vector2(Training.MARK_RADIUS + 2.0, 0)) == "",
				role + " empty ground around the painted marker is not clickable")
			check(not graph.get_id_path(2025, id).is_empty() and not graph.get_id_path(id, 2025).is_empty(),
				role + " keeps approach and return via the existing entrance")
			var radius := Vector2.ONE * Training.MARK_RADIUS
			_check_footprint(Rect2(feet - radius, radius * 2.0), Terrain.water)
	var encounter: Rect2 = ground._signs.encounter
	check(ground.hit_test(encounter.get_center()) == "encounter", "creature sign selects the encounter")
	_check_footprint(encounter, Terrain.water)
	for edge: Array in full.content.paths.edges:
		var start := graph.get_point_position(int(edge[0]))
		var end := graph.get_point_position(int(edge[1]))
		check(not PropLayout.segment_intersects_rect(start, end, encounter.grow(WALK_CLEARANCE)),
			"encounter sign stays outside the walking band")
	check(graph.get_point_count() == original_nodes and graph.get_id_path(2025, 2006) == original_route,
		"rendering leaves the dedicated entrance and all graph nodes intact")
	check(ground.hit_test(Vector2(2693, 318)) == "", "creek is outside training input")

	root.add_child(canvas)
	await process_frame
	await process_frame
	check(canvas.draw_count > 0, "facility renders through the Godot canvas")
	ground.configure(graph, "base")
	check(not ground.enabled and ground.hit_test(Vector2(2500, 278)) == "",
		"switching away from full clears marks and clicks")
	ground.configure(RouteGraph.build(base.paths), "full")
	check(not ground.enabled and ground.anchors.is_empty(), "missing stage nodes leave the facility hidden")
	print("IDLE TRAINING GROUND: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)


func _check_footprint(footprint: Rect2, creek: PackedVector2Array) -> void:
	check(MapExtension.ZONES.battle.bounds.encloses(footprint), "all training art stays on the existing stage")
	# The broadest visible creek bank is 63 px. Include the walking buffer.
	var bank_clearance := footprint.grow(32.0 + WALK_CLEARANCE)
	for index in range(creek.size() - 1):
		check(not PropLayout.segment_intersects_rect(creek[index], creek[index + 1], bank_clearance),
			"training art clears the visible creek bank")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
