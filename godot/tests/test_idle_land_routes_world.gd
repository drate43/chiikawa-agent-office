extends "res://tests/test_idle_exploration_world.gd"

func _run() -> void:
	var village := _spawn(61)
	var actor: Node2D = village.resident_nodes[0]
	var state: Dictionary = village.resident_states[0]
	# Use the open corner on the approach from the central path to node 62.
	var start: Vector2 = village.path_graph.get_point_position(6)
	actor.position = start
	state.position = start
	state.phase = "recover"
	state.action = "rest"
	village.content.activities.explore_walk.approaches = [62]
	var old_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var road := village.IdleRouteGraph.route(village.path_graph, start, 62, -1) as PackedVector2Array
	village._schedule_next_action(0, "explore_walk")
	var chosen: PackedVector2Array = state.route
	var shortcut: PackedVector2Array = village._walking_route(0, road)
	var saving: float = village._route_length(start, road) - village._route_length(start, shortcut)
	_check(saving > 10.0 and shortcut[-1] == road[-1], "the path planner shortens a safe corner before adding scenic stops")
	_check(chosen[-1] == road[-1], "optional meadow stops keep the original destination")
	var points := PackedVector2Array([start])
	points.append_array(road)
	var maximum_offset := 0.0
	for frame in 1000:
		_tick(village, 1.0 / 60.0)
		var offset := INF
		for i in range(1, points.size()):
			if points[i] != points[i - 1]:
				offset = minf(offset, actor.position.distance_to(Geometry2D.get_closest_point_to_segment(actor.position, points[i-1], points[i])))
		maximum_offset = maxf(maximum_offset, offset)
		if state.phase != "travel":
			break
	_check(maximum_offset > 8.0, "resident actually walks away from the old road")
	_check(state.phase == "act" and state.goal_id == 62 and actor.position.distance_to(chosen[-1]) <= 1.0, "resident arrives at the original activity")
	var corner := PackedVector2Array([Vector2(675, 520), Vector2(750, 520)])
	var origin := Vector2(675, 475)
	var blocked := village.IdleRouteGraph.across_land(origin, corner, "base", [Rect2(705, 488, 15, 18)], PackedVector2Array(), 8.0) as PackedVector2Array
	_check(blocked == corner, "a blocked chord retains the road around the obstacle")
	var protected := village.IdleRouteGraph.across_land(origin, corner, "base", [], PackedVector2Array([corner[0]]), 8.0) as PackedVector2Array
	_check(protected == corner, "a required crossing waypoint is preserved")
	OS.set_environment("CHIIKAWA_WEATHER", old_weather)
	_dispose(village)
	var failures := checks.filter(func(row): return not row.ok)
	print("IDLE LAND ROUTES WORLD: ", checks.size()-failures.size(), "/", checks.size(), " saved_px=", saving, " offroad_px=", maximum_offset)
	quit(0 if failures.is_empty() else 1)
