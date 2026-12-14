extends "res://tests/test_idle_armor_requests_world.gd"

const Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
const Props := preload("res://scripts/idle_game/idle_prop_layout.gd")
const Terrain := preload("res://scripts/idle_game/idle_open_ground.gd")
const Extension := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const NEW_LINKS := [
	[5215, 5301], [5301, 5302], [5505, 5331], [87, 5332], [5102, 5104], [5104, 43], [85, 5210], [92, 5101], [52, 5214], [38, 51], [51, 52], [5402, 2], [5401, 93],
	[5401, 5402], [5402, 5403], [5403, 85], [52, 53], [99, 44], [91, 4], [5501, 71], [96, 5503], [5, 5504], [87, 5505], [5505, 72], [5505, 73], [11, 70], [70, 77], [70, 94], [70, 81], [71, 5404], [5404, 5405], [5405, 5406], [77, 5406], [5406, 42],
	[52, 57], [36, 69], [2, 5311], [26, 5312], [83, 5313], [5212, 5228], [85, 86], [36, 5227], [87, 2051], [2051, 2052], [2052, 2019],
	[2002, 2013], [2025, 2061], [2061, 2005], [2061, 2006],
]
const RESERVED := [42, 97, 5230, 5221, 5222, 5228, 5241, 5242, 2005, 2006, 2030, 2031]


func _check_neighborhood(village: Node, mode: String) -> void:
	var graph: AStar2D = village.path_graph
	# Each interior approach serves one door. Work, shopping and reporting never require a seat swap.
	var stops := [2302, 2303, 42, 5230, 97, 5241, 5242, 5228, 5221, 5222, 1805]
	for resident: Dictionary in village.content.residents:
		var home := int(resident.home_node)
		_check(graph.get_point_position(home) == village._point(resident.home)
			and graph.get_point_connections(home).size() == 1, "%s home is a private stop for %s" % [mode, resident.id])
		for stop: int in stops:
			var out := graph.get_id_path(home, stop)
			var back := graph.get_id_path(stop, home)
			_check(out.size() > 1 and back.size() > 1 and graph.get_point_connections(stop).size() == 1,
				"%s %s can visit and return from dedicated entrance %d" % [mode, resident.id, stop])
	# A passer below the resting spot must clear the head and ears, not just the feet.
	var doorstep := graph.get_point_position(12)
	for edge in [[11, 70], [70, 77], [70, 94]]:
		var nearest := Geometry2D.get_closest_point_to_segment(doorstep,
			graph.get_point_position(edge[0]), graph.get_point_position(edge[1]))
		_check(nearest.distance_to(doorstep) >= 100.0, "%s market trail clears the resting resident on %s" % [mode, edge])
	var market := graph.get_point_path(11, 77)
	var context: Dictionary = village._walking_context(0, false)
	var path: PackedVector2Array = village.IdleRouteGraph.across_land(market[0], market.slice(1), mode,
		context.blockers, context.protected, village.EXPLORE_RADIUS + 18.0)
	_check(path.has(graph.get_point_position(70)), "%s walking shortcuts preserve the bookshop bend" % mode)
	for trip in [[1, 2303, 225], [1, 5221, 625], [1, 5241, 815], [98, 2302, 750], [2302, 42, 375]]:
		var route := graph.get_point_path(trip[0], trip[1])
		var length := 0.0
		for step in range(1, route.size()):
			length += route[step].distance_to(route[step - 1])
		_check(length > 0.0 and length <= trip[2], "%s does not send %d→%d the long way around (%.1fpx)" % [
			mode, trip[0], trip[1], length])
		if mode == "full":
			print("COMMUTE %d→%d %.1fpx" % [trip[0], trip[1], length])


# Both hand-drawn approaches and graph-based tracks appear on the ground and
# minimap. Count each road crossing a short transect through a known bottleneck.
func _crossings(traces: Array, a: Vector2, b: Vector2) -> int:
	var count := 0
	for track: Dictionary in traces:
		var points: PackedVector2Array = track.points
		for i in range(1, points.size()):
			if Geometry2D.segment_intersects_segment(a, b, points[i - 1], points[i]) != null:
				count += 1
	return count


func _check_visible_roads(graph: AStar2D, mode: String) -> void:
	var traces: Array = Terrain.map_features(mode).paths.duplicate()
	traces.append_array(Layout.worn_tracks(graph, mode))
	_check(_crossings(traces, Vector2(587.5, 747), Vector2(587.5, 843)) == 1,
		"%s work handoff opens onto one forecourt" % mode)
	_check(_crossings(traces, Vector2(552.5, 267), Vector2(552.5, 348)) == 1,
		"%s shade and bookshop share one through trail" % mode)
	if mode != "full":
		return
	_check(_crossings(traces, Vector2(1920, 365.5), Vector2(2110, 365.5)) == 1,
		"the two scouting marks have one approach beside the board")
	_check(_crossings(traces, Vector2(1690, 535.5), Vector2(1890, 535.5)) == 1,
		"one meadow trail heads south from the forest junction")
	_check(_crossings(traces, Vector2(2330, 946.5), Vector2(2470, 946.5)) == 1,
		"the eastern walk continues to the southeast clearing without a gap")
	_check(graph.get_id_path(2002, 2060) == PackedInt64Array([2002, 2013, 2060]),
		"an observer follows the painted approach without entering the forest event stage")
	for mark: int in [2005, 2006]:
		var inbound := graph.get_id_path(2025, mark)
		var outbound := graph.get_id_path(mark, 2025)
		_check(inbound == PackedInt64Array([2025, 2061, mark]) and outbound == PackedInt64Array([mark, 2061, 2025]),
			"both directions to mark %d follow the common trail before the clearing" % mark)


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
		_check(not graph.are_points_connected(83, 86), "%s closes the diagonal through the labor desk" % mode)
		for seat: int in [53, 55, 56, 63, 67, 68, 69, 5311, 5312, 5313]:
			_check(graph.get_point_connections(seat).size() == 1, "%s through routes leave the occupied bay %d clear" % [mode, seat])
		for seat: int in village.content.activities.shared_meal.approaches:
			var foot := graph.get_point_position(seat)
			for lane in [[36, 5230], [36, 35], [35, 34], [34, 33]]:
				var nearest := Geometry2D.get_closest_point_to_segment(foot,
					graph.get_point_position(lane[0]), graph.get_point_position(lane[1]))
				_check(foot.distance_to(nearest) >= village.EXPLORE_RADIUS * 2.0,
					"%s diner %d leaves space for another resident on %s" % [mode, seat, lane])
		for bay: int in village.content.activities.work.approaches:
			_check(graph.get_point_position(bay).distance_to(graph.get_point_position(5228)) > 65.0,
				"%s can hand work in with every other plot occupied" % mode)
		for greeting: int in village.content.activities.friend.approaches:
			_check(graph.get_point_position(greeting).distance_to(graph.get_point_position(5230)) > village.CENTRAL_PASSING_CLEARANCE,
				"%s greeting stays outside the occupied eating position" % mode)
		_check_neighborhood(village, mode)
		_check_visible_roads(graph, mode)
		var expected := Layout.VILLAGE_TRACKS.size()
		if mode != "base":
			expected += Layout.EAST_TRACK.size()
		if mode == "full":
			expected += Layout.OUTER_TRACKS.size()
		_check(Layout.worn_tracks(graph, mode).size() == expected, "%s renders every authored trace" % mode)
		_check(village.camera_overlay.minimap.worn_tracks == Layout.worn_tracks(graph, mode),
			"%s minimap draws every current world track" % mode)
		_check(graph.are_points_connected(71, 9) and graph.get_point_position(9).distance_to(graph.get_point_position(2302)) < 110,
			"%s secondhand books are beside the stall with a dedicated approach" % mode)
	var full: AStar2D = village.path_graph
	var road_stops := [39, 38, 37, 57, 1004, 1005, 1006, 1007, 24, 2007]
	var painted := Layout.worn_tracks(full, "full")
	for id: int in road_stops:
		var point := full.get_point_position(id)
		_check(painted.any(func(track: Dictionary) -> bool:
			return track.points.has(point)), "work and east approach %d is visible on the ground" % id)
	var district_stops := {
		98: Vector2(246, 225), 5104: Vector2(449, 354), 42: Vector2(1066, 278),
		2302: Vector2(888, 207), 5230: Vector2(900, 602), 5221: Vector2(523, 778),
		2006: Vector2(2076, 250),
	}
	for stop: int in district_stops:
		var actual := full.get_point_position(stop)
		_check(actual.is_equal_approx(district_stops[stop]), "district entrance %d matches plan" % stop)
		print("DISTRICT STOP %d planned=%s actual=%s" % [stop, district_stops[stop], actual])
	for stage in [2005, 2006]:
		var other := 2006 if stage == 2005 else 2005
		full.set_point_disabled(other)
		_check(full.get_id_path(stage, 5228).has(2025) and full.get_id_path(1, stage).has(2025),
			"an occupied partner position cannot trap the other scout at %d" % stage)
		full.set_point_disabled(other, false)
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
