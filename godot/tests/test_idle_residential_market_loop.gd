extends "res://tests/test_idle_armor_requests_world.gd"

const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const Terrain := preload("res://scripts/idle_game/idle_open_ground.gd")
const ALLEY := [91, 5101, 5102, 44]


func _run() -> void:
	var village := _spawn()
	for mode in ["base", "east", "full"]:
		village.set_map_mode(mode)
		var graph: AStar2D = village.path_graph
		var footprints := village._exploration_blockers() as Array
		var cave := graph.get_point_position(98)
		var shelter := Rect2(village._point(village.content.activities.shared_shade.goal) - Vector2(125, 75), Vector2(250, 140))
		var cave_art: Dictionary = village.roster_catalog.hachiware.home_visual
		var cave_bounds := Rect2(cave - village._point(cave_art.pivot), village._point(cave_art.size))
		_check(not cave_bounds.grow(144.0).intersects(shelter), "%s the completed shade leaves a full resident width beyond the cave" % mode)
		_check(graph.get_point_connections(98) == PackedInt64Array([99]) and graph.get_point_connections(99).size() == 2,
			"%s only returning residents use the cave approach" % mode)
		_check(graph.get_point_position(13).x > graph.get_point_position(24).x, "%s Usagi rests on the grass by the eastern trail" % mode)
		var quiet_stops: Array = village.content.activities.rest.approaches + village.content.activities.rest.sleep_bays
		_check(not quiet_stops.any(func(id: int): return id == 5503),
			"%s no long rests at the dead end behind the pajama stall" % mode)
		if mode != "base":
			for stop: int in village.content.activities.east_walk.approaches:
				_check(not village.IdleMapModes.BASE_BOUNDS.has_point(graph.get_point_position(stop)),
					"%s eastern walks end on the east trail, not in the market (%d)" % [mode, stop])
		var worn := Terrain.V2.worn_tracks(graph, mode)
		for id: int in quiet_stops:
			var rest_point := graph.get_point_position(id)
			_check(not worn.any(func(track: Dictionary): return track.points.has(rest_point)),
				"%s no dedicated dirt road marks an outdoor rest stop %d" % [mode, id])
			_check(graph.get_point_connections(id).size() == 1 and not cave_bounds.grow(144.0).has_point(graph.get_point_position(id)),
				"%s outdoor rest %d is off the through roads and away from the cave" % [mode, id])
		for edge in [[91, 5101], [5101, 5102], [5102, 44], [28, 5502], [5502, 5103]]:
			var first := graph.get_point_position(edge[0])
			var last := graph.get_point_position(edge[1])
			var collision := footprints.any(func(rect: Rect2):
				return PropLayout.segment_intersects_rect(first, last, rect.grow(8.0)))
			_check(graph.are_points_connected(edge[0], edge[1]) and not collision,
				"%s walking edge %s clears resident and facility footprints" % [mode, edge])
		var houses: Array[Rect2] = []
		for resident: Dictionary in village.content.residents:
			var v: Dictionary = resident.get("home_visual", {})
			_check(v.is_empty() == (resident.id not in ["chiikawa", "hachiware"]),
				"%s only the two known houses have buildings: %s" % [mode, resident.id])
			var door := graph.get_point_position(int(resident.home_node))
			var fixed_scenery := Terrain.village_scenery_blockers()
			_check(not fixed_scenery.any(func(rect: Rect2): return rect.grow(8.0).has_point(door)),
				"%s arrival stays outside fixed trees and props: %s" % [mode, resident.id])
			if v.is_empty():
				continue
			var footprint := Rect2(village._point(resident.home) - village._point(v.pivot), village._point(v.size))
			_check(not houses.any(func(other: Rect2): return other.intersects(footprint)),
				"%s home and rest props do not overlap: %s" % [mode, resident.id])
			houses.append(footprint)
		_check(Array(graph.get_id_path(91, 44)) == ALLEY, "western homes can reach the market directly in " + mode)
		graph.set_point_disabled(5102)
		_check(not graph.get_id_path(91, 44).is_empty(), "central plaza remains an alternative in " + mode)
		graph.set_point_disabled(5102, false)
	var state: Dictionary = village.resident_states[0]
	var other_stops: Array = village.content.activities.rest.approaches.filter(func(id): return int(id) != 5103)
	for i in other_stops.size():
		village.resident_states[i + 1].goal_id = int(other_stops[i])
	village._schedule_next_action(0, "rest")
	_check(state.goal_id == 5103 and _arrive(village, 0, "rest"), "resident actually reaches the open eastern meadow")
	_check(village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(5103)) <= 1.0,
		"rest is performed at the stop off the main walkway")
	_dispose(village)
	print("IDLE RESIDENTIAL MARKET LOOP: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
