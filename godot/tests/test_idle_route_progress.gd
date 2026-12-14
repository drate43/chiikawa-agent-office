extends "res://tests/test_idle_resident_road_encounters.gd"


func _run() -> void:
	for dt: float in [0.25, 0.05, 1.0 / 60.0]:
		_worker_corner(dt)
		_field_return(dt)
		_hold_shoulder(dt)
		_offset_arrival(dt)
		_explorer_pause(dt)
		_seat_pass(dt)
		_meadow_crossing(dt, false)
		_meadow_crossing(dt, true)
	print("ROUTE PROGRESS: %d/%d" % [checks - failures, checks])
	quit(1 if failures else 0)


# Leaving a vertical lane, then turning across the end of an occupied plot.
func _worker_corner(dt: float) -> void:
	var world := _world(["chiikawa", "kurimanju"], Vector2(450, 1000))
	world.set_map_mode("full")
	var graph: AStar2D = world.path_graph
	var worker := graph.get_point_position(5205)
	var goal := graph.get_point_position(5206)
	var path := PackedVector2Array([graph.get_point_position(5223), graph.get_point_position(5224), goal])
	var index := _place(world, "chiikawa", Vector2(350, 1070), path, "work")
	var actor: Node2D = world.resident_nodes[index]
	actor.set_walking_lane(Vector2(28, 0))
	var other := _place(world, "kurimanju", worker, PackedVector2Array([worker]), "work")
	world.resident_states[other].merge({"phase": "act", "remaining": 99.0}, true)
	var closest := INF
	var flips := 0
	var prior := Vector2.ZERO
	for frame in ceili(10.0 / dt):
		world.game_seconds += dt
		var start: Vector2 = world.CharacterEngine.foot_position(actor)
		world._tick_resident(index, dt)
		var end: Vector2 = world.CharacterEngine.foot_position(actor)
		var direction := start.direction_to(end)
		if not direction.is_zero_approx():
			closest = minf(closest, Geometry2D.get_closest_point_to_segment(worker, start, end).distance_to(worker))
			if prior.dot(direction) < -0.66:
				flips += 1
			prior = direction
		if world.resident_states[index].phase != "travel":
			break
	_check(actor.position.distance_to(goal) <= 1.0, "reached the next plot")
	_check(closest >= world.WORKER_CLEARANCE - 0.01, "kept the occupied work area clear")
	_check(flips == 0, "did not repeatedly enter and exit the worker's lane")
	_dispose(world)


func _field_return(dt: float) -> void:
	var world := _world(["chiikawa"], Vector2(750, 500))
	world.set_map_mode("full")
	var graph: AStar2D = world.path_graph
	var entry := graph.get_point_position(61)
	var index := _place(world, "chiikawa", Vector2(761, 526), PackedVector2Array([entry]), "field_roam")
	var state: Dictionary = world.resident_states[index]
	var actor: Node2D = world.resident_nodes[index]
	state.merge({"phase": "field_return", "goal_id": -1, "route": PackedVector2Array(),
		"field_target": entry, "field_trail": PackedVector2Array([entry, Vector2(741, 502)]),
		"field_heading": Vector2.UP, "field_next_action": "home", "field_next_observation": 90.0}, true)
	var peak_speed := 0.0
	for frame in ceili(8.0 / dt):
		world.game_seconds += dt
		var start := actor.position
		world._tick_resident(index, dt)
		peak_speed = maxf(peak_speed, start.distance_to(actor.position) / dt)
		if frame == 0:
			_check(state.get("field_trail", []).size() == 2, "retained a way back before reaching the road")
		if not state.has("field_trail"):
			break
	_check(not state.has("field_trail") and graph.get_point_position(graph.get_closest_point(actor.position)).distance_to(actor.position) <= 1.0, "rejoined a reachable road")
	_check(peak_speed < 140.0, "did not jump to a distant graph entry")
	_dispose(world)


# Usagi's ears change the bounding box when the walking clip gives way to idle.
func _hold_shoulder(dt: float) -> void:
	var world := _world(["usagi", "kurimanju"], Vector2(1350, 480))
	world.set_map_mode("full")
	var corner: Vector2 = world.path_graph.get_point_position(1007)
	var east: Vector2 = world.path_graph.get_point_position(1006)
	var index := _place(world, "usagi", Vector2(1429.57, 496.58), PackedVector2Array([corner]), "cushion")
	_place(world, "kurimanju", Vector2(1345.81, 479.99), PackedVector2Array([east]), "river_lookout")
	var actor: Node2D = world.resident_nodes[index]
	var at_rest := Vector2.INF
	var drift := 0.0
	for frame in ceili(3.0 / dt):
		world.game_seconds += dt
		world._tick_resident(index, dt)
		actor._process(dt)
		if frame * dt >= 1.8:
			var foot: Vector2 = world.CharacterEngine.foot_position(actor)
			if not at_rest.is_finite():
				at_rest = foot
			drift = maxf(drift, at_rest.distance_to(foot))
	_check(at_rest.distance_to(actor.position) >= 95.9, "waited on the shoulder until the oncoming walker passed")
	_check(drift < 0.1, "the waiting foot did not track the height of the ears")
	_dispose(world)


# A walker leaves an overtaking lane to wait for an incoming resident.
func _offset_arrival(dt: float) -> void:
	var world := _world(["kurimanju", "hachiware"], Vector2(1150, 620))
	world.set_map_mode("full")
	var rules: Dictionary = world.content.paths.narrow_passage
	var wait: Vector2 = world._point(rules.west_yield)
	var from_west := PackedVector2Array()
	for point in [rules.west_clear, rules.west_entry, rules.west_mid, rules.east_mid, rules.east_entry, rules.east_clear]:
		from_west.append(world._point(point))
	var from_east := from_west.duplicate()
	from_east.reverse()
	var index := _place(world, "kurimanju", Vector2(1070.76, 645.64), from_west, "home")
	_place(world, "hachiware", Vector2(1210.36, 613.76), from_east, "work")
	var actor: Node2D = world.resident_nodes[index]
	actor.set_walking_lane(Vector2(4.21, 51.05))
	var prior: Vector2 = world.CharacterEngine.foot_position(actor)
	world._maybe_yield_narrow_passage()
	var peak := 0.0
	for frame in ceili(3.0 / dt):
		world.game_seconds += dt
		world._tick_resident(index, dt)
		var foot: Vector2 = world.CharacterEngine.foot_position(actor)
		peak = maxf(peak, foot.distance_to(prior) / dt)
		prior = foot
	_check(world.resident_states[index].phase == "narrow_yield" and prior.distance_to(wait) <= 1.0, "walked to the waiting bay on foot")
	_check(peak <= float(world.content.residents[index].speed) + 0.02, "no jump when switching to idle on the shoulder")
	_dispose(world)


# A standing explorer is a reason to wait, not to snap to the center line.
func _explorer_pause(dt: float) -> void:
	var world := _world(["rakko", "chiikawa"], Vector2(1956, 1093))
	world.set_map_mode("full")
	var crossing: Vector2 = world.path_graph.get_point_position(2016)
	var goal: Vector2 = world.path_graph.get_point_position(2050)
	var index := _place(world, "rakko", Vector2(1960.76, 1074.8), PackedVector2Array([crossing, goal]), "southeast_rest")
	var actor: Node2D = world.resident_nodes[index]
	actor.set_walking_lane(Vector2(17.40, 4.61))
	var guest := _place(world, "chiikawa", crossing, PackedVector2Array([crossing]), "explore_walk")
	world.resident_states[guest].merge({"phase": "explore_pause", "exploration_entry": 2016}, true)
	var peak := 0.0
	for frame in ceili(2.5 / dt):
		if frame == ceili(1.0 / dt):
			world.resident_nodes[guest].position = crossing + Vector2(-90, 0)
		var start: Vector2 = world.CharacterEngine.foot_position(actor)
		world.game_seconds += dt
		world._tick_resident(index, dt)
		peak = maxf(peak, start.distance_to(world.CharacterEngine.foot_position(actor)) / dt)
	_check(peak < 140.0, "stopping for a walker did not drop the offset")
	_check(world.resident_states[index].route_index > 0, "continued after the explorer left")
	_dispose(world)


# Following a faster walker into a turn should not pin the walker against seat 69.
func _seat_pass(dt: float) -> void:
	var world := _world(["shisa", "chiikawa"], Vector2(855, 695))
	world.set_map_mode("full")
	var graph: AStar2D = world.path_graph
	var seat := graph.get_point_position(69)
	var guest := _place(world, "chiikawa", seat, PackedVector2Array([seat]), "rest")
	world.resident_states[guest].merge({"phase": "act", "remaining": 24.0}, true)
	var goal := graph.get_point_position(38)
	var route := PackedVector2Array([graph.get_point_position(57), graph.get_point_position(37), goal])
	var index := _place(world, "shisa", Vector2(897.07, 680.46), route, "home")
	var actor: Node2D = world.resident_nodes[index]
	actor.set_walking_lane(Vector2(-1.92, 67.05))
	var closest := INF
	for frame in ceili(7.0 / dt):
		world.game_seconds += dt
		var start: Vector2 = world.CharacterEngine.foot_position(actor)
		world._tick_resident(index, dt)
		var end: Vector2 = world.CharacterEngine.foot_position(actor)
		if not start.is_equal_approx(end):
			closest = minf(closest, Geometry2D.get_closest_point_to_segment(seat, start, end).distance_to(seat))
		if actor.position.distance_to(goal) < 1.0:
			break
	_check(actor.position.distance_to(goal) < 1.0, "continued without waiting for the whole rest action")
	_check(closest >= 15.99, "cleared the occupied rest seat")
	_dispose(world)



# Six walkers at the dry seam between east trail 1006 and meadow 2007.
func _meadow_crossing(dt: float, reverse: bool) -> void:
	var rows := [
		["chiikawa", Vector2(1537.30, 555.34), Vector2.ZERO, 2007],
		["hachiware", Vector2(1575.40, 578.42), Vector2.ZERO, 2007],
		["usagi", Vector2(1606.10, 597.03), Vector2(-22.47, 37.07), 1006],
		["kani", Vector2(1597.93, 592.08), Vector2(-6.53, 10.77), 1006],
		["rakko", Vector2(1597.90, 599.35), Vector2(-11.40, 18.80), 1006],
		["kurimanju", Vector2(1589.31, 586.86), Vector2.ZERO, 2007],
	]
	var world := _world(rows.map(func(row: Array): return row[0]), Vector2(1590, 600))
	world.set_map_mode("full")
	var graph: AStar2D = world.path_graph
	var walkers: Array[int] = []
	var goals := {}
	var finished := {}
	for row: Array in rows:
		var goal := graph.get_point_position(row[3])
		var next := graph.get_point_position(1005 if row[3] == 1006 else 2008)
		var index := _place(world, row[0], row[1], PackedVector2Array([goal, next]), "home")
		goals[index] = goal
		world.resident_nodes[index].set_walking_lane(row[2])
		walkers.append(index)
	if reverse:
		walkers.reverse()
	var closest := INF
	var peak_speed := 0.0
	for frame in ceili(15.0 / dt):
		world.game_seconds += dt
		for index in walkers:
			var actor: Node2D = world.resident_nodes[index]
			var start: Vector2 = world.CharacterEngine.foot_position(actor)
			world._tick_resident(index, dt)
			var end: Vector2 = world.CharacterEngine.foot_position(actor)
			peak_speed = maxf(peak_speed, start.distance_to(end) / dt)
			if not start.is_equal_approx(end):
				for other in walkers:
					if other == index:
						continue
					var peer: Vector2 = world.CharacterEngine.foot_position(world.resident_nodes[other])
					closest = minf(closest, Geometry2D.get_closest_point_to_segment(peer, start, end).distance_to(peer))
			if actor.position.distance_to(goals[index]) < 1.0:
				actor.visible = false
				finished[index] = true
		walkers = walkers.filter(func(index: int): return not finished.has(index))
		if walkers.is_empty():
			break
	var arrived := finished.size()
	print("meadow dt=%.4f reverse=%s arrived=%d gap=%.2f speed=%.2f" % [dt, reverse, arrived, closest, peak_speed])
	_check(arrived == rows.size(), "both queues cleared the dry connector")
	_check(closest >= 15.98, "no two feet crossed during the exchange")
	_check(peak_speed < 140.0, "all six walkers left at walking speed")
	_dispose(world)
