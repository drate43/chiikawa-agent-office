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
		for edge in [[91, 5101], [5101, 5102], [5102, 44], [5102, 5103]]:
			var first := graph.get_point_position(edge[0])
			var last := graph.get_point_position(edge[1])
			var collision := footprints.any(func(rect: Rect2):
				return PropLayout.segment_intersects_rect(first, last, rect.grow(8.0)))
			_check(graph.are_points_connected(edge[0], edge[1]) and not collision,
				"%s western alley edge %s clears resident and facility footprints" % [mode, edge])
		for resident: Dictionary in village.content.residents:
			var door := graph.get_point_position(int(resident.home_node))
			var fixed_scenery := Terrain.village_scenery_blockers() + Terrain.housing_blockers()
			_check(not fixed_scenery.any(func(rect: Rect2): return rect.grow(8.0).has_point(door)),
				"%s house entrance stays outside fixed trees, props and background houses: %s" % [mode, resident.id])
		_check(Array(graph.get_id_path(91, 44)) == ALLEY, "western homes can reach the market directly in " + mode)
		graph.set_point_disabled(5102)
		_check(not graph.get_id_path(91, 44).is_empty(), "central plaza remains an alternative in " + mode)
		graph.set_point_disabled(5102, false)
	var state: Dictionary = village.resident_states[0]
	for i in 3:
		village.resident_states[i + 1].goal_id = int(village.content.activities.rest.approaches[i])
	village._schedule_next_action(0, "rest")
	_check(state.goal_id == 5103 and _arrive(village, 0, "rest"), "resident actually takes the free alley rest spot")
	_check(village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(5103)) <= 1.0,
		"rest is performed at the stop off the main walkway")
	_dispose(village)
	print("IDLE RESIDENTIAL MARKET LOOP: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
