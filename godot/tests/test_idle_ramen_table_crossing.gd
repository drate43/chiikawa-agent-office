extends "res://tests/test_idle_resident_road_encounters.gd"


func _run() -> void:
	for dt: float in [0.25, 0.05, DT]:
		for reverse: bool in [false, true]:
			_table_crossing(dt, reverse, true)
			_table_crossing(dt, reverse, false)
			_table_crossing(dt, reverse, false, true)
	print("TABLE CROSSING: %d/%d" % [checks - failures, checks])
	quit(1 if failures else 0)


# The east chair is only 25 px from the through road. Exercise both an
# occupied chair and three walkers entering the fork from different sides.
func _table_crossing(dt: float, reverse: bool, seated: bool, west_stop := false) -> void:
	var ids := ["usagi", "kani", "rakko"]
	var world := _world(ids, Vector2(1090, 660))
	var graph: AStar2D = world.path_graph
	var trips := [[68, 68], [97, 36], [35, 50]] if seated else [[97, 36], [32, 5230], [34, 50]]
	if west_stop:
		trips = [[97, 36], [32, 35], [35, 50]]
	var indices: Array[int] = []
	for i in ids.size():
		var route := graph.get_point_path(trips[i][0], trips[i][1])
		var start := route[0]
		if route.size() > 1:
			route.remove_at(0)
		var index := _place(world, ids[i], start, route, "rest")
		indices.append(index)
		if seated and i == 0:
			world.resident_states[index].phase = "act"
			world.resident_nodes[index].play_action("shared_meal", Vector2.LEFT)
	var order := indices.duplicate()
	if reverse:
		order.reverse()
	var closest := INF
	var overlapping := false
	var continuous := true
	var finished := false
	for frame in ceili(12.0 / dt):
		world.game_seconds += dt
		world._maybe_yield_narrow_passage()
		finished = true
		var bodies: Array[Rect2] = []
		for index: int in order:
			var actor: Node2D = world.resident_nodes[index]
			var start: Vector2 = world.CharacterEngine.foot_position(actor)
			if world.resident_states[index].phase in ["travel", "narrow_yield"]:
				world._tick_resident(index, dt)
				finished = false
			var end: Vector2 = world.CharacterEngine.foot_position(actor)
			continuous = continuous and start.distance_to(end) <= world.content.residents[index].speed * dt + 0.01
			bodies.append(actor.sprite_bounds())
			for other in indices:
				if other == index:
					continue
				var foot: Vector2 = world.CharacterEngine.foot_position(world.resident_nodes[other])
				closest = minf(closest, foot.distance_to(Geometry2D.get_closest_point_to_segment(foot, start, end)))
		if bodies[0].intersection(bodies[1]).intersects(bodies[2]):
			overlapping = true
		if finished:
			break
	for i in indices.size():
		var goal := graph.get_point_position(trips[i][1])
		finished = finished and world.resident_nodes[indices[i]].position.distance_to(goal) <= 1.0
	print("seated=%s west_stop=%s dt=%.4f reverse=%s arrived=%s continuous=%s triple=%s gap=%.2f" % [
		seated, west_stop, dt, reverse, finished, continuous, overlapping, closest])
	if west_stop:
		_check(not overlapping and closest >= world.CENTRAL_PASSING_CLEARANCE, "leave a lane between a stationary resident and a waiting walker")
	else:
		_check(not overlapping and closest >= 50.0, "three bodies clear the corner with a safe passing distance")
	_check(finished and continuous, "visitors keep their destinations and walk without jumps")
	_dispose(world)
