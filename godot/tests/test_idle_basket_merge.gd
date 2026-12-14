extends "res://tests/test_idle_resident_road_encounters.gd"


func _run() -> void:
	for step: float in [.25, .1, .05, 1.0 / 60.0]:
		for reverse: bool in [false, true]:
			_merge(step, reverse)
			_merge(step, reverse, true)
			_merge(step, reverse, true, true)
			_live_spur(step, reverse)
		_occupied_basket(step)
	print("BASKET MERGE: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


# At t=976.5 two opposing trips meet node 24 while a third leaves basket 47.
func _merge(step: float, reverse: bool, convoy := false, paired := false) -> void:
	var world := _world(["chiikawa", "usagi", "momonga"], Vector2(1266, 480))
	world.set_map_mode("full")
	var trips := [
		["chiikawa", Vector2(1350, 480), [24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34], "eat"],
		["usagi", Vector2(1238.43, 585.49), [29, 28, 27, 26, 25, 24, 1007, 1006, 1005], "southeast_rest"],
		["momonga", Vector2(1195, 480), [58, 24, 23, 22, 21, 20, 19], "home"],
	]
	if convoy:
		# Add a northern entrant and walkers trailing behind each occupied approach.
		trips.insert(1, ["kani", Vector2(1446, 500), [1007, 24, 58, 47], "rest"])
		trips.insert(2, ["rakko", Vector2(1266, 409), [21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 50], "rest"])
		trips.insert(3, ["kurimanju", Vector2(1165, 640), [31, 30, 29, 28, 27, 26, 25, 24, 1007, 1006, 2007], "rest"])
		trips.insert(4, ["shisa", Vector2(1070, 678), [33, 32, 31, 30, 29, 28, 27, 26, 25, 24, 58], "rest"])
		for actor: Node2D in world.resident_nodes:
			actor.visible = actor.character_id in ["chiikawa", "usagi", "momonga", "kani", "rakko", "kurimanju", "shisa"]
	if paired:
		trips[1] = ["kani", Vector2(1230, 480), [24, 23, 22, 21, 20, 19, 18, 17, 16, 15], "rest"]
	var indices: Array[int] = []
	var routes := {}
	for trip: Array in trips:
		var path := PackedVector2Array()
		for id: int in trip[2]:
			path.append(world.path_graph.get_point_position(id))
		var actor := _place(world, trip[0], trip[1], path, trip[3])
		indices.append(actor)
		routes[actor] = path
	# Release the person on seat 58 while six others are already walking.
	var delayed := indices[1] if paired else indices[-1]
	var release_at := 1.5 if paired else .45
	world.resident_states[delayed].phase = "pair_act" if paired else "dwell"
	if reverse:
		indices.reverse()
	var closest := INF
	var arrived := 0
	var peak_speed := 0.0
	var junction := world.path_graph.get_point_position(24) as Vector2
	var crossed := {}
	for frame in ceili(25.0 / step):
		world.game_seconds += step
		arrived = 0
		for index in indices:
			var actor: Node2D = world.resident_nodes[index]
			var origin: Vector2 = world.CharacterEngine.foot_position(actor)
			if index == delayed and frame * step >= release_at and world.resident_states[index].phase in ["pair_act", "dwell"]:
				world.resident_states[index].phase = "travel"
			if world.resident_states[index].phase == "travel":
				world._tick_resident(index, step)
			var foot: Vector2 = world.CharacterEngine.foot_position(actor)
			peak_speed = maxf(peak_speed, origin.distance_to(foot) / step)
			if actor.position.distance_to(junction) <= 1.0:
				crossed[index] = true
			if actor.position.distance_to(routes[index][-1]) <= 1.0:
				arrived += 1
			for other in indices:
				if other != index:
					var peer: Vector2 = world.CharacterEngine.foot_position(world.resident_nodes[other])
					var nearest := Geometry2D.get_closest_point_to_segment(peer, origin, foot)
					closest = minf(closest, nearest.distance_to(peer))
		if arrived == indices.size():
			break
	print("merge dt=%.4f reversed=%s paired=%s arrived=%d gap=%.2f speed=%.2f" % [step, reverse, paired, arrived, closest, peak_speed])
	_check(arrived == indices.size(), "all trips leave the basket junction")
	_check(crossed.size() == indices.size(), "each graph anchor reaches junction 24")
	_check(closest >= 15.99, "physical feet keep their clearance on every individual step")
	_check(peak_speed < 140.0, "no visible teleport while yielding or merging")
	_dispose(world)


# The outer basket seat (58) is also the only exit from the inner seat (47).
# A resident next to the basket has just stepped onto the north shoulder.
func _occupied_basket(step: float) -> void:
	var world := _world(["kani", "momonga"], Vector2(1230, 480))
	world.set_map_mode("full")
	var graph: AStar2D = world.path_graph
	var inner := graph.get_point_position(47)
	var outer := graph.get_point_position(58)
	var trailing := _place(world, "kani", inner, graph.get_point_path(58, 19), "rest")
	var seated := _place(world, "momonga", outer, graph.get_point_path(24, 30), "rest")
	var actor: Node2D = world.resident_nodes[trailing]
	actor.set_walking_lane(Vector2(0, -38))
	world.resident_states[seated].phase = "pair_act"
	var furthest := 0.0
	for frame in ceili(11.4 / step):
		world.game_seconds += step
		world._tick_resident(trailing, step)
		furthest = maxf(furthest, actor.position.distance_to(inner))
	_check(furthest < 1.0, "basket user retains an unobstructed exit until the pair finishes")
	world.resident_states[seated].phase = "travel"
	var minimum := INF
	for frame in ceili(10.0 / step):
		world.game_seconds += step
		for index: int in [trailing, seated]:
			if world.resident_states[index].phase == "travel":
				world._tick_resident(index, step)
			var first: Vector2 = world.CharacterEngine.foot_position(actor)
			var second: Vector2 = world.CharacterEngine.foot_position(world.resident_nodes[seated])
			minimum = minf(minimum, first.distance_to(second))
		if world.resident_states[trailing].phase == "act" and world.resident_states[seated].phase == "act":
			break
	_check(minimum >= 16.0 and actor.position.distance_to(graph.get_point_position(19)) <= 1.0
		and world.resident_nodes[seated].position.distance_to(graph.get_point_position(30)) <= 1.0,
		"both basket users reach their original goals at a safe distance")
	_dispose(world)


# A coding session takes Usagi out of the basket lane while Hachiware
# approaches seat 58. The two can lock three more people behind the turn.
func _live_spur(step: float, reverse: bool) -> void:
	var trips := [
		["usagi", Vector2(1234, 462), [58], Vector2.ZERO],
		["hachiware", Vector2(1266, 480), [58, 47, 48], Vector2(-19, 0)],
		["shisa", Vector2(1254, 568), [28, 27, 26, 25, 24, 23, 22, 21, 20, 19], Vector2(-38, 0)],
		["kurimanju", Vector2(1350, 480), [24, 58, 47], Vector2(0, 38)],
		["rakko", Vector2(1414, 493), [1007, 24, 25, 26, 27, 28, 29, 30, 31, 32], Vector2.ZERO],
	]
	var world := _world(trips.map(func(trip): return trip[0]), Vector2(1266, 480))
	world.set_map_mode("full")
	var indices: Array[int] = []
	var goals := {}
	for trip: Array in trips:
		var path := PackedVector2Array()
		for id: int in trip[2]:
			path.append(world.path_graph.get_point_position(id))
		if trip[0] == "usagi":
			path.append_array(world.path_graph.get_point_path(24, 40))
		var index := _place(world, trip[0], trip[1], path, "rest")
		world.resident_nodes[index].set_walking_lane(trip[3])
		indices.append(index)
		goals[index] = path[-1]
	var worker := indices[0]
	world.live_requests[worker] = {"key": "codex:basket", "state": {"status": "working", "activity": "coding"}}
	world.resident_states[worker].merge({"phase": "live_travel", "action": "live", "live_route_activity": "coding"}, true)
	indices.sort()
	if reverse:
		indices.reverse()
	var gap := INF
	for frame in ceili(21.0 / step):
		world.game_seconds += step
		var moving := false
		for index in indices:
			if world.resident_states[index].phase not in ["travel", "live_travel"]:
				continue
			moving = true
			var actor: Node2D = world.resident_nodes[index]
			var from: Vector2 = world.CharacterEngine.foot_position(actor)
			world._tick_resident(index, step)
			var to: Vector2 = world.CharacterEngine.foot_position(actor)
			for other in indices:
				if other == index:
					continue
				var peer: Vector2 = world.CharacterEngine.foot_position(world.resident_nodes[other])
				gap = minf(gap, peer.distance_to(Geometry2D.get_closest_point_to_segment(peer, from, to)))
		if not moving:
			break
	_check(gap >= 15.99, "live work at the junction preserves foot clearance")
	_check(world.resident_states[worker].phase == "live_act", "the live worker reaches the assigned station")
	for index in indices:
		_check(world.resident_nodes[index].position.distance_to(goals[index]) <= 1.0,
			"%s clears the live basket queue at %.3f reversed=%s" % [world.resident_states[index].id, step, reverse])
	_dispose(world)
