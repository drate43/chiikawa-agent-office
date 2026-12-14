extends "res://tests/test_idle_exploration_world.gd"

const Rules := preload("res://scripts/rules/idle_resident_rules.gd")


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	_check_interests()
	_check_rest(2044, "southeast_rest", 2050)
	_check_rest(2040, "river_lookout", 2049)
	_check_rest(2008, "meadow_rest", 2014)
	_check_weather_and_meal()
	_check_nearby_and_requested_visits()
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	var failures := checks.filter(func(row: Dictionary): return not row.ok)
	print("IDLE LOCAL DESTINATIONS: %s (%d/%d)" % [
		"PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size()])
	quit(0 if failures.is_empty() else 1)


func _check_interests() -> void:
	var resident := {"preference": "rest"}
	var ordinary := {"recent": ["work", "eat"]}
	var spent_outdoors := {"recent": ["river_lookout", "event_walk"]}
	var day := {"period": "day"}
	var night := {"period": "night"}
	_check(Rules.destination_interest("river_lookout", ordinary, resident, 200.0, day)
		> Rules.destination_interest("river_lookout", ordinary, resident, 1600.0, day),
		"reachable nearby respite is more attractive than a long crossing")
	_check(Rules.destination_interest("event_walk", ordinary, resident, 1600.0, day)
		> Rules.destination_interest("event_walk", spent_outdoors, resident, 1600.0, day),
		"completed indoor life opens occasional farther daytime exploration")
	_check(Rules.destination_interest("event_walk", ordinary, resident, 1600.0, day)
		> Rules.destination_interest("event_walk", ordinary, resident, 1600.0, night),
		"new-place curiosity is stronger by day")
	_check(Rules.destination_interest("southeast_rest", ordinary, resident, 350.0, day)
		> Rules.destination_interest("southeast_rest", ordinary, {"preference": "work"}, 350.0, day),
		"resident preference affects local choice")


func _start_at(village: Node, node_id: int) -> void:
	var state: Dictionary = village.resident_states[0]
	var position: Vector2 = village.path_graph.get_point_position(node_id)
	village.resident_nodes[0].position = position
	state.position = position
	state.goal_id = node_id
	state.action = "rest"
	state.phase = "recover"
	state.last_rest_at = village.game_seconds
	state.last_meal_at = village.game_seconds


func _check_rest(start_node: int, action: String, goal_id: int) -> void:
	var village := _spawn(61)
	village.game_seconds = 200.0
	_start_at(village, start_node)
	var state: Dictionary = village.resident_states[0]
	var actor: Node2D = village.resident_nodes[0]
	var previous_rest: float = village.game_seconds - 240.0
	state.last_rest_at = previous_rest
	var target: Vector2 = village.path_graph.get_point_position(goal_id)
	var materials: int = village.materials
	var album: Dictionary = village.discovered_scenes.duplicate()
	_check(village._urgent_destination(0) == action and village._choose_next_action(0) == action,
		"fatigue selects a nearby reachable destination: " + action)
	village._schedule_next_action(0)
	_check(state.action == action and state.phase == "travel" and state.goal_id == goal_id,
		"the normal scheduler selects the same rest point: " + action)
	var before := actor.position
	var reached := _until(village, func(): return state.action == action and state.phase == "act", 220)
	_check(reached and actor.position.distance_to(target) <= 1.0 and actor.position.distance_to(before) > 15.0
		and state.last_rest_at == previous_rest, "rest requires actual movement and has no arrival-only reward: " + action)
	if reached:
		_check(_until(village, func(): return state.last_rest_at > previous_rest, 220)
			and Rules.need_bonus("rest", state, village.game_seconds) < 0.1
			and village.materials == materials and village.discovered_scenes == album,
			"completed stay restores the rest need and grants no materials or album: " + action)
	_dispose(village)


func _check_weather_and_meal() -> void:
	var village := _spawn(61)
	village.game_seconds = 200.0
	_start_at(village, 2040)
	var state: Dictionary = village.resident_states[0]
	state.last_meal_at = village.game_seconds - 200.0
	_check(village._choose_next_action(0) == "eat", "urgent hunger still sends an eastern resident to the available meal")
	state.last_meal_at = village.game_seconds
	OS.set_environment("CHIIKAWA_WEATHER", "rain")
	_check(village._urgent_destination(0) in ["rain_shelter", "home"], "rain interruption retains a shelter or home destination")
	_check(village._choose_next_action(0) not in ["east_walk", "event_walk", "river_lookout", "southeast_rest", "explore_walk"],
		"rain does not launch discretionary outdoor travel")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	village.game_seconds = 600.0
	state.last_meal_at = village.game_seconds
	state.last_rest_at = village.game_seconds
	_check(village._choose_next_action(0) not in ["east_walk", "event_walk", "river_lookout", "southeast_rest"],
		"night does not generate a new remote outing")
	_dispose(village)


func _check_nearby_and_requested_visits() -> void:
	var village := _spawn(61)
	village.game_seconds = 200.0
	_start_at(village, 51)
	var state: Dictionary = village.resident_states[0]
	state.last_rest_at = village.game_seconds - 240.0
	var nearest: int = 2024  # The short branch from 51 via 38 ends at the plaza lawn.
	state.recent_goal_ids = [nearest]
	_check(village._choose_goal_id(0, "rest", true) == nearest,
		"urgent fatigue selects the closest empty rest point even after a recent visit")
	village.resident_states[1].goal_id = nearest
	_check(village._choose_goal_id(0, "rest", true) != nearest, "urgent fatigue still respects reservations")
	_start_at(village, 2040)
	state.visits = 7
	_check(village._choose_next_action(0) not in ["bookshop_visit", "exam_study"],
		"a periodic central visit does not pull a resident away from the far east")
	_check(village.request_place_visit(0, "exam_study") and village._choose_next_action(0) == "exam_study",
		"an explicitly requested destination can still be visited from the far east")
	_dispose(village)
