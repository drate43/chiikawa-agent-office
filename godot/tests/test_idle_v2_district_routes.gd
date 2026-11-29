extends "res://tests/test_idle_armor_requests_world.gd"

const Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
const Props := preload("res://scripts/idle_game/idle_prop_layout.gd")
const Terrain := preload("res://scripts/idle_game/idle_open_ground.gd")
const Extension := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const NEW_LINKS := [[5102, 5104], [5104, 43], [85, 5210], [92, 5101], [83, 86], [85, 86], [36, 5227], [87, 2051], [2051, 2052], [2052, 2019]]
const RESERVED := [42, 97, 5230, 5221, 5222, 5228, 5241, 5242, 2005, 2006, 2030, 2031]


func _run() -> void:
	var village := _spawn()
	for mode: String in ["base", "east", "full"]:
		_check(village.set_map_mode(mode), "%s opens" % mode)
		var graph: AStar2D = village.path_graph
		var blockers: Array = village._exploration_blockers()
		for landmark: Dictionary in Terrain.map_features(mode).landmarks:
			blockers.append(landmark.footprint)
		for edge: Array in NEW_LINKS:
			if mode != "full" and ((edge[1] >= 2000 and edge[1] < 2100) or Layout.FULL_VILLAGE_EDGES.has(edge)):
				_check(not (graph.has_point(edge[0]) and graph.has_point(edge[1])
					and graph.are_points_connected(edge[0], edge[1])), "%s keeps compatibility topology: %s" % [mode, edge])
				continue
			var first := graph.get_point_position(edge[0])
			var second := graph.get_point_position(edge[1])
			_check(graph.are_points_connected(edge[0], edge[1]), "%s route exists: %s" % [mode, edge])
			_check(not blockers.any(func(rect: Rect2) -> bool:
				return Props.segment_intersects_rect(first, second, rect.grow(8.0))),
				"%s link clears raised art and facilities: %s" % [mode, edge])
		var expected := 8 if mode == "base" else 9 if mode == "east" else 17
		_check(Layout.worn_tracks(graph, mode).size() == expected, "%s renders every authored trace" % mode)
	var full: AStar2D = village.path_graph
	var district_stops := {
		98: Vector2(429, 204), 5104: Vector2(449, 354), 42: Vector2(1080, 260),
		2302: Vector2(893, 215), 5230: Vector2(900, 602), 5221: Vector2(510, 780),
		2006: Vector2(2076, 250),
	}
	for stop: int in district_stops:
		var actual := full.get_point_position(stop)
		_check(actual.is_equal_approx(district_stops[stop]), "district entrance %d matches plan" % stop)
		print("DISTRICT STOP %d planned=%s actual=%s" % [stop, district_stops[stop], actual])
	var southern := full.get_id_path(87, 2019)
	_check(southern == PackedInt64Array([87, 2051, 2052, 2019]),
		"southern walk uses the general junction and bypasses the temporary-role entrance")
	_check(full.get_point_connections(84).size() == 2 and full.are_points_connected(84, 85)
		and full.are_points_connected(84, 87), "temporary-role entrance retains both original links")
	var west := full.get_point_position(2051)
	var west_mid := west.lerp(full.get_point_position(2052), 0.5)
	_check(not Extension.can_shrink([west_mid], [], Extension.MapModes.BASE_BOUNDS),
		"shrink waits for a resident between western trail nodes")
	for stop: int in RESERVED:
		_check(not southern.has(stop), "southern walk clears reserved node %d" % stop)
	for destination: int in [2019, 2029, 2049, 2050]:
		_check(not full.get_id_path(1, destination).has(2025), "living route avoids the scout gate")
	for destination: int in [2005, 2006, 2030, 2031]:
		_check(full.get_id_path(5221, destination).has(2025)
			and full.get_id_path(destination, 5228).has(2025), "scouting uses the gate in both directions")
	_dispose(village)
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	for weather: String in ["rain", "clear"]:
		OS.set_environment("CHIIKAWA_WEATHER", weather)
		var traffic_world := _spawn()
		_check_southwest_traffic(traffic_world)
		_dispose(traffic_world)
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	print("IDLE V2 DISTRICT ROUTES: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _check_southwest_traffic(village: Node) -> void:
	for index: int in [0, 1]:
		var node_id := 87 if index == 0 else 2019
		var state: Dictionary = village.resident_states[index]
		state.goal_id = node_id
		state.position = village.path_graph.get_point_position(node_id)
		village.resident_nodes[index].position = state.position
	village._schedule_next_action(0, "event_walk")
	village._schedule_next_action(1, "home")
	var nearest := INF
	var arrived := [false, false]
	for frame in 2400:
		village.tick_game(1.0 / 60.0)
		var first: Node2D = village.resident_nodes[0]
		var second: Node2D = village.resident_nodes[1]
		var first_foot: Vector2 = first.position + first.walking_lane_offset
		var second_foot: Vector2 = second.position + second.walking_lane_offset
		nearest = minf(nearest, first_foot.distance_to(second_foot))
		for index: int in [0, 1]:
			var state: Dictionary = village.resident_states[index]
			if state.phase != "act" or state.action != ("event_walk" if index == 0 else "home"):
				continue
			if index == 0 and not arrived[0]:
				_check(not village.set_map_mode("base") and not village.set_map_mode("east")
					and village.content.activities.has("event_walk"),
					"an outer walk in its act phase keeps both the full map and its activity")
			arrived[index] = true
		if arrived.all(func(value: bool) -> bool: return value):
			break
	_check(arrived[0] and arrived[1] and nearest >= 16.0 and nearest < 80.0,
		"opposing southwest walkers both arrive with 16px of clearance (%.2fpx)" % nearest)
