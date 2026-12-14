extends "res://tests/test_idle_exploration_world.gd"


func _traveller(entry: int = 61, start_id: int = 63) -> Node:
	var village := _spawn(entry)
	var actor: Node2D = village.resident_nodes[0]
	var state: Dictionary = village.resident_states[0]
	actor.position = village.path_graph.get_point_position(start_id)
	state.position = actor.position
	state.phase = "recover"
	state.action = "rest"
	village.content.activities.explore_walk.approaches = [entry]
	for other in range(1, village.resident_nodes.size()):
		village.resident_nodes[other].visible = false
	village._schedule_next_action(0, "explore_walk")
	_check(_until(village, func(): return village._on_land_travel(0), 300), "normal scheduler enters a confirmed shortcut after any unchanged road prefix")
	var installed: Array = state.land_shortcuts.duplicate()
	village._walking_route(0, PackedVector2Array([actor.position]))
	_check(state.land_shortcuts == installed, "preview of another candidate does not overwrite the installed shortcut metadata")
	return village


func _check_busy_plaza(temporary := false) -> void:
	var village := _spawn(61)
	for index in range(2, village.resident_nodes.size()):
		village.resident_nodes[index].hide()
	var actor: Node2D = village.resident_nodes[0]
	var peer: Node2D = village.resident_nodes[1]
	if temporary:
		peer.hide()
		peer = Node2D.new()
		village.add_child(peer)
		village.temporary_role_view.actors["fixture"] = {"actor": peer, "phase": "active", "destination": 61}
	actor.position = Vector2(555, 540)
	peer.position = Vector2(650, 540)
	var target := Vector2(765, 540)
	village.resident_states[0].merge({"phase": "travel", "action": "rest",
		"route": PackedVector2Array([target]), "route_index": 0, "goal": target, "land_shortcuts": []}, true)
	village.resident_states[1].phase = "act"
	var minimum := INF
	for step in 600:
		village._tick_resident(0, 1.0 / 60.0)
		minimum = minf(minimum, actor.position.distance_to(peer.position))
		if village.resident_states[0].phase == "act":
			break
	_check(minimum >= 39.0 and actor.position.distance_to(target) < 2.0,
		"ordinary plaza travel reaches its destination around a stationary " + ("AI assistant" if temporary else "resident"))
	_dispose(village)


func _check_temporary_area() -> void:
	var village := _spawn(61)
	var view: Node = village.temporary_role_view
	var graph: AStar2D = village.path_graph
	var area: Dictionary = village.content.temporary_role_area
	var entrance := int(area.entrance)
	var first := int(area.approaches[0])
	var second := int(area.approaches[1])
	_check(graph.get_point_connections(entrance).size() == 2
		and not village.content.residents.any(func(resident: Dictionary) -> bool: return int(resident.home_node) == entrance),
		"temporary roles enter on separate branches away from every resident home")
	_check(not first in graph.get_id_path(entrance, second) and not second in graph.get_id_path(entrance, first),
		"neither temporary seat blocks access to the other")
	var policy := {"slots": {0: {"key": "codex:guest-1"}, 1: {"key": "codex:guest-2"}}}
	var records := {
		"codex:guest-1": {"provider": "codex", "lifecycle": "running", "currentActivity": "coding"},
		"codex:guest-2": {"provider": "codex", "lifecycle": "running", "currentActivity": "coding"},
	}
	var clearance := INF
	var first_pair_gap := 0.0
	for frame in range(430):
		view.sync(policy, records, [], [], {}, {}, village.resident_nodes)
		view.tick(1.0 / 60.0, village.resident_nodes, village._allows_temporary_detour)
		var guests: Array = view.snapshot().values()
		if guests.size() != 2:
			continue
		var distance: float = guests[0].actor.position.distance_to(guests[1].actor.position)
		if first_pair_gap == 0.0:
			first_pair_gap = distance
		clearance = minf(clearance, distance)
		if guests.all(func(item: Dictionary) -> bool: return item.phase == "active"):
			break
	var guests: Array = view.snapshot().values()
	_check(first_pair_gap >= 95.0, "the actual world gate delays the second spawn until bodies have room")
	_check(guests.size() == 2 and guests.all(func(item: Dictionary) -> bool: return item.phase == "active"),
		"two temporary walkers reach their real seats without crossing through the house lane")
	_check(clearance >= 39.0 and guests.all(func(item: Dictionary) -> bool: return item.actor.current_action == "live_work"),
		"temporary walkers keep clearance and use neutral poses at dedicated seats")
	if guests.size() == 2:
		_check(not guests[0].actor.sprite_bounds().grow(4.0).intersects(guests[1].actor.sprite_bounds()),
			"settled temporary actors have visually separate silhouettes")
	_dispose(village)


func _check_greeting_space() -> void:
	var village := _spawn(61)
	var spots: Array = village.content.activities.friend.approaches
	var left: Vector2 = village.path_graph.get_point_position(int(spots[0]))
	var right: Vector2 = village.path_graph.get_point_position(int(spots[1]))
	var left_edge := -INF
	var right_edge := INF
	for actor: Node2D in village.resident_nodes:
		actor.set_walking_lane(Vector2.ZERO)
		actor.position = left
		actor.play_action("friend", right - left)
		left_edge = maxf(left_edge, actor.sprite_bounds().end.x)
		actor.position = right
		actor.play_action("friend", left - right)
		right_edge = minf(right_edge, actor.sprite_bounds().position.x)
	_check(right_edge - left_edge >= 4.0, "facing neighbors at the greeting spots have separated visible silhouettes")
	_dispose(village)


func _check_congested_junction_bypass() -> void:
	var village := _spawn(61)
	var junction: Vector2 = village.path_graph.get_point_position(39)
	var goal: Vector2 = village.path_graph.get_point_position(35)
	var actor: Node2D = village.resident_nodes[0]
	actor.position = Vector2(636, 555)
	var placements := [Vector2(636, 585), Vector2(614, 573), Vector2(649, 587)]
	for index in placements.size():
		village.resident_nodes[index + 1].position = placements[index]
		village.resident_nodes[index + 1].show()
		village.resident_states[index + 1].phase = "recover"
	var state: Dictionary = village.resident_states[0]
	state.merge({"action": "eat", "phase": "travel", "goal_id": 35, "goal": goal,
		"route": PackedVector2Array([junction, goal]), "route_index": 0,
		"traffic_wait_target": junction, "traffic_wait_seconds": 1.25}, true)
	var origin: Vector2 = actor.position
	village._tick_resident(0, 0.1)
	var road: PackedVector2Array = state.route
	_check(state.goal_id == 35 and not road.has(junction) and road[-1] == goal,
		"an occupied central junction activates a real alternate route to the same destination")
	_check(actor.position == origin and not village.path_graph.is_point_disabled(39),
		"replanning keeps real coordinates and restores the shared graph")
	for step in range(30):
		village._tick_resident(0, 0.1)
	_check(actor.position.distance_to(origin) > 30.0 and state.goal_id == 35,
		"the same resident walks away from the crowd on the alternate branch")
	_dispose(village)


func _check_ramen_north_traffic() -> void:
	var village := _spawn(61)
	var graph: AStar2D = village.path_graph
	var junction := graph.get_point_position(77)
	var bypass := graph.get_point_position(94)
	var goal := graph.get_point_position(35)
	var origin := Vector2(1020, 396)
	var actor: Node2D = village.resident_nodes[0]
	var placements := [origin, Vector2(1009, 339), Vector2(1043, 361)]
	var goal_ids := [35, 2049, 53]
	var actions := ["eat", "river_lookout", "rest"]
	for index in village.resident_nodes.size():
		village.resident_nodes[index].visible = index < placements.size()
		if index >= placements.size():
			continue
		village.resident_nodes[index].position = placements[index]
		village.resident_states[index].merge({
			"phase": "travel", "action": actions[index], "goal_id": goal_ids[index],
			"goal": graph.get_point_position(goal_ids[index]),
		}, true)
	var state: Dictionary = village.resident_states[0]
	state.merge({"route": PackedVector2Array([junction, goal]), "route_index": 0,
		"traffic_wait_target": junction, "traffic_wait_seconds": 2.5}, true)
	var blockers: Array = village._exploration_blockers()
	for id in [70, 14]:
		_check(village._field_segment_clear(bypass, graph.get_point_position(id), blockers),
			"the north ramen bypass does not cut through a building or obstacle")
	_check(village._land_step_blocker(0, origin, Vector2(1032, 382)) >= 0,
		"waiting does not relax the gap beside the north ramen fork")
	village._tick_resident(0, 0.25)
	var route: PackedVector2Array = state.route
	_check(route.has(bypass) and not route.has(junction) and route[-1] == goal
		and not graph.is_point_disabled(77) and graph.is_point_disabled(94),
		"three independent errands can separate using the ramen bypass while retaining their destinations")
	var crossed_bypass := false
	for step in range(80):
		village._tick_resident(0, 0.05)
		if actor.position.distance_to(bypass) <= 2.0:
			crossed_bypass = true
			break
	_check(crossed_bypass and state.goal_id == 35 and village.resident_states[1].goal_id == 2049
		and village.resident_states[2].goal_id == 53,
		"an actual resident walks onto the bypass without replacing anyone's errand")
	_dispose(village)


func _check_off_plaza_crowd_escape() -> void:
	var village := _spawn(61)
	var origin := Vector2(980, 740)
	var positions := [Vector2.ZERO, Vector2(-8, 1), Vector2(-20, -8), Vector2(-27, -8), Vector2(-32, -13)]
	for index in village.resident_nodes.size():
		village.resident_nodes[index].visible = index < positions.size()
		if index < positions.size():
			village.resident_nodes[index].position = origin + positions[index]
	var actor: Node2D = village.resident_nodes[0]
	var goal: Vector2 = village.path_graph.get_point_position(53)
	var state: Dictionary = village.resident_states[0]
	state.merge({"phase": "travel", "action": "rest", "goal_id": 53, "goal": goal,
		"route": PackedVector2Array([origin + Vector2(-30, 0), goal]), "route_index": 0,
		"land_shortcuts": []}, true)

	village._tick_resident(0, 0.1)
	var route: PackedVector2Array = state.route
	_check(route[0].distance_to(origin) >= 60.0 and route[0].x > origin.x and route[-1] == goal
		and actor.position == origin,
		"five overlapping residents trigger a walkable escape outside the plaza while preserving the destination")
	var walked_clear := false
	for step in range(40):
		village._tick_resident(0, 0.05)
		var separate := true
		for index in range(1, positions.size()):
			separate = separate and actor.position.distance_to(village.resident_nodes[index].position) >= 54.0
		if separate:
			walked_clear = true
			break
	_check(walked_clear and state.goal_id == 53,
		"a resident walks out of the compact group without jumping or changing its goal")
	_dispose(village)


func _check_field_reentry() -> void:
	var world := _spawn(61)
	var walker: Node2D = world.resident_nodes[2]
	var returning: Node2D = world.resident_nodes[7]
	for actor in world.resident_nodes:
		actor.visible = actor == walker or actor == returning
	walker.position = world.path_graph.get_point_position(38)
	returning.position = Vector2(791, 677)
	var state: Dictionary = world.resident_states[2]
	state.position = walker.position
	state.route = world.path_graph.get_point_path(38, 36)
	state.route_index = 1
	state.goal_id = 36
	state.phase = "travel"
	state.action = "work"
	world.resident_states[7].phase = "field_return"
	world.resident_states[7].field_trail = PackedVector2Array([world.path_graph.get_point_position(37)])
	var closest := INF
	for step in 120:
		world._tick_resident(2, 1.0 / 30.0)
		closest = minf(closest, world.CharacterEngine.foot_position(walker).distance_to(returning.position))
		if walker.position.x >= 852.0:
			break
	_check(walker.position.x >= 852.0 and closest > 48.0, "a returning forager leaves room on the work road (%.2fpx)" % closest)
	_dispose(world)


func _run() -> void:
	_check_field_reentry()
	var reservation_world := _spawn(61)
	var seat: int = int(reservation_world.content.activities.eat.approaches[0])
	reservation_world.resident_states[1].goal_id = seat
	reservation_world._schedule_next_action(0, "eat")
	_check(reservation_world.resident_states[0].goal_id != seat, "a routine cannot reuse another resident's reserved ramen seat")
	_dispose(reservation_world)
	_check_off_plaza_crowd_escape()
	_check_ramen_north_traffic()
	_check_congested_junction_bypass()
	_check_greeting_space()
	_check_temporary_area()
	_check_busy_plaza()
	_check_busy_plaza(true)
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for scenario in ["stationary", "crossing", "head_on", "outer_stationary", "outer_crossing"]:
		var outer: bool = scenario.begins_with("outer_")
		var kind: String = scenario.trim_prefix("outer_")
		var village := _traveller(2015, 2009) if outer else _traveller()
		var actor: Node2D = village.resident_nodes[0]
		var peer: Node2D = village.resident_nodes[1]
		var state: Dictionary = village.resident_states[0]
		var other: Dictionary = village.resident_states[1]
		var route_before: PackedVector2Array = state.route.duplicate()
		var goal_before: int = state.goal_id
		var start: Vector2 = actor.position
		var target: Vector2 = state.route[int(state.route_index)]
		var crossing := start.lerp(target, 0.5)
		var side := start.direction_to(target).orthogonal()
		if outer:
			crossing += side * 18.0
		# The newcomer appears AFTER route planning, so planning-time footprints
		# cannot protect the current chord. Positions configure only its arrival.
		peer.visible = true
		if kind == "stationary":
			peer.position = crossing
		else:
			peer.position = crossing + side * 45.0 if kind == "crossing" else target
			var destination: Vector2 = crossing - side * 90.0 if kind == "crossing" else start
			other.merge({"phase": "travel", "action": "rest", "position": peer.position,
				"route": PackedVector2Array([destination]), "route_index": 0, "goal_id": 37,
				"goal": destination}, true)
			peer.play_action("walk", destination - peer.position)
		var minimum := INF
		var maximum_step := 0.0
		var yielded := false
		var before := [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]
		for step in 2400:
			var positions := [actor.position, peer.position]
			_tick(village, 1.0 / 60.0)
			if kind != "stationary" and other.phase == "travel":
				village._tick_resident(1, 1.0 / 60.0)
			minimum = minf(minimum, (actor.position + actor.walking_lane_offset).distance_to(peer.position + peer.walking_lane_offset))
			maximum_step = maxf(maximum_step, maxf(positions[0].distance_to(actor.position), positions[1].distance_to(peer.position)))
			yielded = yielded or actor.current_action == "explore_look" or peer.current_action == "explore_look"
			if state.phase == "act" and (kind == "stationary" or other.phase == "act"):
				break
		_check(minimum > 16.0, scenario + ": actual feet remain separated")
		_check(state.phase == "act" and state.goal_id == goal_before and state.route == route_before,
			scenario + ": original activity and route complete without replanning")
		_check(kind == "stationary" or other.phase == "act", scenario + ": second traveller also clears the encounter")
		_check(maximum_step <= maxf(float(village.content.residents[0].speed), float(village.content.residents[1].speed)) / 60.0 + 0.01,
			scenario + ": yielding never teleports")
		_check([village.materials, village.discovered_scenes, village.journal.entry_count()] == before,
			scenario + ": traffic does not award life progress")
		observations.append({"scenario": scenario, "minimum_feet": minimum, "maximum_step": maximum_step,
			"yielded": yielded, "first_phase": state.phase, "second_phase": other.phase, "first": actor.position, "second": peer.position,
			"shortcuts": state.get("land_shortcuts", []), "original_route": route_before})
		_dispose(village)
	_check_pair_shortcut()
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	var failures := checks.filter(func(check: Dictionary): return not check.ok)
	var path := "/private/tmp/idle-land-traffic-%d.json" % OS.get_process_id()
	var report := FileAccess.open(path, FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "observations": observations, "passed": checks.size() - failures.size(), "total": checks.size()}, "\t"))
	report.close()
	print("IDLE LAND TRAFFIC: %s (%d/%d); report=%s" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size(), path])
	quit(0 if failures.is_empty() else 1)


func _check_pair_shortcut() -> void:
	var village := _spawn(61)
	# Start west of the plaza where a shortcut still fits between the houses and study areas.
	village.resident_nodes[0].position = village.path_graph.get_point_position(63)
	for index in range(1, village.resident_nodes.size()):
		village.resident_nodes[index].visible = false
	village.pair_session = {"indices": [0, 1], "action": "shared_meal"}
	village._begin_pair_routes("gather", {0: {"node": 62}, 1: {"node": 61}})
	for step in 1800:
		if village._on_land_travel(0):
			break
		village.game_seconds += 1.0 / 60.0
		village._advance_pair_actor(0, 1.0 / 60.0)
	_check(village._on_land_travel(0), "pair route installation records a confirmed shortcut")
	var pair_state: Dictionary = village.resident_states[0]
	var actor: Node2D = village.resident_nodes[0]
	if not village._on_land_travel(0):
		_dispose(village)
		return
	var target: Vector2 = pair_state.route[int(pair_state.route_index)]
	village.resident_nodes[2].position = actor.position.lerp(target, 0.5)
	village.resident_nodes[2].visible = true
	var pair_minimum := INF
	for step in 2400:
		village.game_seconds += 1.0 / 60.0
		village._advance_pair_actor(0, 1.0 / 60.0)
		pair_minimum = minf(pair_minimum, actor.position.distance_to(village.resident_nodes[2].position))
		if pair_state.phase == "pair_arrived":
			break
	_check(pair_minimum > 16.0 and pair_state.phase == "pair_arrived", "pair traveller yields to late resident and reaches the original gathering point")
	observations.append({"scenario": "pair_controller", "minimum_feet": pair_minimum, "phase": pair_state.phase})
	_dispose(village)
