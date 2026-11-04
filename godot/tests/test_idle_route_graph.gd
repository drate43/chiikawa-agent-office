extends SceneTree

const Routes := preload("res://scripts/idle_game/idle_route_graph.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE ROUTE GRAPH FAIL: " + message)


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var graph: AStar2D = Routes.build(content.paths)
	_check(graph.get_point_count() >= 12, "the village has a real walk graph")
	for resident: Dictionary in content.residents:
		var home_id := int(resident.home_node)
		_check(graph.has_point(home_id), "resident home is connected to the path graph")
		if not graph.has_point(home_id):
			continue
		var home := graph.get_point_position(home_id)
		for action: String in content.activities:
			var definition: Dictionary = content.activities[action]
			if not definition.has("approaches"):
				continue
			for raw_id in definition.approaches:
				var target_id := int(raw_id)
				_check(graph.has_point(target_id), "activity approach refers to a path point")
				if not graph.has_point(target_id):
					continue
				var path: PackedVector2Array = Routes.route(graph, home, target_id, 17)
				_check(not path.is_empty() and path[path.size() - 1].distance_to(graph.get_point_position(target_id)) < 1.0,
					"resident can walk from home to each activity approach")
	var first: Dictionary = content.residents[0]
	var work_id := int(content.activities.work.approaches[0])
	var long_path: PackedVector2Array = Routes.route(graph, graph.get_point_position(int(first.home_node)), work_id, 3)
	_check(long_path.size() >= 3, "a long work visit follows connected turns rather than one straight segment")
	print("IDLE ROUTE GRAPH: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
