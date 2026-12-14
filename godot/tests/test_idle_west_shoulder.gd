extends "res://tests/test_idle_resident_road_encounters.gd"


func _run() -> void:
	for step: float in [.25, .05, 1.0 / 60.0]:
		for reverse: bool in [false, true]:
			_leave_seat(step, reverse)
	print("WEST SHOULDER: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


# At 301 s the rest occupant leaves just as the venue walker enters via 1801.
func _leave_seat(step: float, reverse: bool) -> void:
	var seat := Vector2(1145, 565)
	var world := _world(["kani", "rakko"], seat)
	world.set_map_mode("full")
	var graph: AStar2D = world.path_graph
	var departing := _place(world, "kani", seat, graph.get_point_path(32, 34), "home")
	var returning := _place(world, "rakko", Vector2(1143.17, 585.14), graph.get_point_path(50, 30), "east_walk")
	var indices := [departing, returning]
	if reverse:
		indices.reverse()
	var nearest := INF
	var continuous := true
	var visited := false
	for frame in ceili(8.0 / step):
		world.game_seconds += step
		world._maybe_yield_narrow_passage()
		for index: int in indices:
			if world.resident_states[index].phase != "travel":
				continue
			var actor: Node2D = world.resident_nodes[index]
			var start: Vector2 = world.CharacterEngine.foot_position(actor)
			world._tick_resident(index, step)
			var finish: Vector2 = world.CharacterEngine.foot_position(actor)
			var other: Node2D = world.resident_nodes[returning if index == departing else departing]
			var peer: Vector2 = world.CharacterEngine.foot_position(other)
			nearest = minf(nearest, peer.distance_to(Geometry2D.get_closest_point_to_segment(peer, start, finish)))
			if start.distance_to(finish) > world.content.residents[index].speed * step + .01:
				continuous = false
			if index == returning and actor.position.distance_to(seat) <= 1.0:
				visited = true
	var arrived: bool = world.resident_nodes[departing].position.distance_to(graph.get_point_position(34)) <= 1.0 \
		and world.resident_nodes[returning].position.distance_to(graph.get_point_position(30)) <= 1.0
	print("dt=%f reversed=%s gap=%.2f continuous=%s arrived=%s visited=%s" % [step, reverse, nearest, continuous, arrived, visited])
	_check(arrived and visited, "both walkers complete trips through west seat 50")
	_check(nearest >= 15.99 and continuous, "west shoulder has foot clearance without teleporting")
	_dispose(world)
