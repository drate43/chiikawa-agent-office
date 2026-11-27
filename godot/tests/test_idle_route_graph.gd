extends SceneTree

const Routes := preload("res://scripts/idle_game/idle_route_graph.gd")
const MapModes := preload("res://scripts/idle_game/idle_map_modes.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE ROUTE GRAPH FAIL: " + message)


func _check_no_repeated_spur() -> void:
	var graph := AStar2D.new()
	graph.add_point(1, Vector2.ZERO)
	graph.add_point(2, Vector2(0, 220))
	graph.add_point(3, Vector2(30, 0))
	graph.add_point(4, Vector2(0, 245))
	graph.add_point(5, Vector2(200, 25))
	graph.connect_points(1, 5)
	graph.connect_points(5, 2)
	graph.connect_points(2, 3)
	graph.connect_points(2, 4)
	var route: PackedVector2Array = Routes.route(graph, Vector2.ZERO, 4, -1)
	_check(route == PackedVector2Array([Vector2(200, 25), Vector2(0, 220), Vector2(0, 245)]),
		"joining a nearby lane never sends the walker down a spur and back to the same junction")


func _run() -> void:
	_check_no_repeated_spur()
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var graph: AStar2D = Routes.build(content.paths)
	var east_content: Dictionary = MapModes.build(content, "east").content
	var east_graph: AStar2D = Routes.build(east_content.paths)
	_check(graph.get_point_count() >= 12, "the village has a real walk graph")
	for resident: Dictionary in content.residents:
		var home_id := int(resident.home_node)
		_check(graph.has_point(home_id), "resident home is connected to the path graph")
		if not graph.has_point(home_id):
			continue
		var home := graph.get_point_position(home_id)
		_check(home.is_equal_approx(Vector2(float(resident.home[0]), float(resident.home[1]))),
			"the real home door and journey endpoint match for " + String(resident.id))
		for action: String in content.activities:
			var definition: Dictionary = content.activities[action]
			var action_graph: AStar2D = east_graph if action == "east_walk" else graph
			if not definition.has("approaches"):
				continue
			for raw_id in definition.approaches:
				var target_id := int(raw_id)
				_check(action_graph.has_point(target_id), "activity approach refers to a path point in its map mode")
				if not action_graph.has_point(target_id):
					continue
				var path: PackedVector2Array = Routes.route(action_graph, home, target_id, 17)
				_check(not path.is_empty() and path[path.size() - 1].distance_to(action_graph.get_point_position(target_id)) < 1.0,
					"resident can walk from home to each activity approach")
	var usagi_door := graph.get_point_position(13)
	var usagi_access := graph.get_id_path(13, 3)
	_check(usagi_door.x < 300.0 and usagi_access == PackedInt64Array([13, 91, 92, 3]),
		"Usagi's house uses the west residential approach with its original home id")
	var first: Dictionary = content.residents[0]
	var work_id := int(content.activities.work.approaches[0])
	var long_path: PackedVector2Array = Routes.route(graph, graph.get_point_position(int(first.home_node)), work_id, 3)
	_check(long_path.size() >= 3, "a long work visit follows connected turns rather than one straight segment")
	print("IDLE ROUTE GRAPH: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
