extends "res://tests/test_idle_live_life_intent_world.gd"

const Rules := preload("res://scripts/rules/idle_resident_rules.gd")
const ROSTER := ["chiikawa", "hachiware", "usagi", "shisa", "kani", "rakko", "kurimanju", "momonga"]
const FULL_OUTINGS := ["event_walk", "forest_observe", "meadow_rest", "river_lookout", "southeast_rest"]
const OUTDOOR := FULL_OUTINGS + ["east_walk", "explore_walk", "field_roam"]
const NATURAL_SECONDS := 150


func _run() -> void:
	var weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var report := {"decisions": _check_decisions(), "boundaries": _check_boundaries()}
	var natural := _observe_natural(false)
	var control := _observe_natural(true)
	report.natural = natural
	report.without_preferred_outings = control
	var different := []
	for id: String in ROSTER:
		if natural.choices.get(id, []) != control.choices.get(id, []):
			different.append(id)
	report.different_choice_sequences = different
	_check(not different.is_empty(), "removing only the outings profiles changes actual movement choices")
	report.live_return = _check_live_returns()
	OS.set_environment("CHIIKAWA_WEATHER", weather)
	var path := "/private/tmp/idle-resident-autonomy-%d-report.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "opens isolated observation evidence")
	if file != null:
		report.checks = checks
		report.failures = failures
		file.store_string(JSON.stringify(report, "\t"))
		print("Evidence: ", path)
	print("IDLE RESIDENT AUTONOMY WORLD: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _check_decisions() -> Dictionary:
	var village := _spawn()
	var results := {}
	var environment := {"period": "day", "raining": false}
	for profile: Dictionary in village.content.residents:
		var outings: Array = profile.get("preferred_outings", [])
		_check(not outings.is_empty(), "%s has an outings profile" % profile.id)
		if outings.is_empty():
			continue
		var favorite := String(outings[0])
		var neutral := "east_walk" if not outings.has("east_walk") else "river_lookout"
		var choices: Array[String] = [favorite, neutral]
		var base := profile.duplicate()
		base.erase("preferred_outings")
		var distances := {favorite: 180.0, neutral: 180.0}
		var equal_pressure := {favorite: 0.7, neutral: 0.7}
		var changes := 0
		var pressure_changes := 0
		for visits in 48:
			var state := {"id": profile.id, "visits": visits, "recent": [], "last_meal_at": 150.0, "last_rest_at": 150.0}
			var ranked := Rules.choose_action(state, profile, choices, 8, 150.0, 0.0, {}, distances, 0.0, {}, environment, equal_pressure)
			var unprofiled := Rules.choose_action(state, base, choices, 8, 150.0, 0.0, {}, distances, 0.0, {}, environment, equal_pressure)
			var crowded := Rules.choose_action(state, profile, choices, 8, 150.0, 0.0, {}, distances, 0.0, {}, environment,
				{favorite: 2.1, neutral: 0.0})
			if ranked == favorite and unprofiled == neutral:
				changes += 1
			if ranked == favorite and crowded == neutral:
				pressure_changes += 1
		_check(changes > 0, "%s chooses a favorite in otherwise identical conditions" % profile.id)
		results[profile.id] = {"favorite": favorite, "neutral": neutral, "preference_changes": changes,
			"pressure_changes": pressure_changes}
	_check(results.values().any(func(row: Dictionary): return row.pressure_changes > 0),
		"crowding can tip a nonurgent decision toward an available quieter outing")
	_dispose(village)
	return results


func _check_boundaries() -> Dictionary:
	var village := _spawn()
	var index := 0
	var state: Dictionary = village.resident_states[index]
	village.game_seconds = 150.0
	village.materials = 8
	village.last_friend_time = village.game_seconds
	state.last_rest_at = village.game_seconds
	state.last_meal_at = village.game_seconds
	var results := {}
	for mode: String in ["base", "east", "full"]:
		_check(village.set_map_mode(mode), "residents switch to the " + mode + " map")
		var choices := {}
		for visits in 12:
			state.visits = visits
			var action: String = village._choose_next_action(index)
			choices[action] = true
		var forbidden: Array = OUTDOOR.filter(func(action: String): return action in FULL_OUTINGS or (mode == "base" and action == "east_walk"))
		_check(mode == "full" or choices.keys().all(func(action: String): return not forbidden.has(action)),
			"new outings respect available destinations in " + mode)
		results[mode] = choices.keys()
	state.visits = 0
	village.environment_elapsed_offset = 600.0 - village.game_seconds
	_check(village._environment_state().period == "night" and not village._choose_next_action(index) in FULL_OUTINGS + ["east_walk"],
		"night blocks expanded outdoor outings")
	village.environment_elapsed_offset = 0.0
	OS.set_environment("CHIIKAWA_WEATHER", "rain")
	_check(village._environment_state().raining and not village._choose_next_action(index) in OUTDOOR,
		"rain blocks new outdoor outings")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	state.last_meal_at = village.game_seconds - 350.0
	_check(village._choose_next_action(index) == "eat", "an urgent meal wins over preferred outings")
	var point: Vector2 = village.path_graph.get_point_position(2060)
	var none: float = village._outdoor_destination_pressure(index, point)
	_place(village, 1, point)
	var one: float = village._outdoor_destination_pressure(index, point)
	var approaching: Dictionary = village.resident_states[2]
	approaching.phase = "travel"
	approaching.goal = point
	var two: float = village._outdoor_destination_pressure(index, point)
	village.resident_states[1].phase = "travel"
	village.resident_states[1].goal = point
	var both: float = village._outdoor_destination_pressure(index, point)
	_check(is_zero_approx(none) and is_zero_approx(one) and two > one and is_equal_approx(two, both),
		"one neighbor stays neutral and an approaching neighbor adds pressure once")
	village.resident_states[1].phase = "act"
	var indoors_id: String = village.resident_states[1].id
	var indoors_registered: bool = village.venue_visits.reserve(indoors_id, "ramen", "ramen_main", 1) == 0 \
		and village.venue_visits.arrive(indoors_id)
	village.resident_nodes[1].hide()
	var indoors: float = village._outdoor_destination_pressure(index, point)
	_check(indoors_registered and is_equal_approx(indoors, one),
		"an occupied indoor venue removes the resident's old outdoor position from crowding")
	results.pressure = {"empty": none, "one_near": one, "near_and_approaching": two,
		"near_also_approaching": both, "indoors_one_approaching": indoors}
	results.pressure.temporary = _check_temporary_pressure(village, index)
	_dispose(village)
	return results


func _check_temporary_pressure(village: Node, index: int) -> Dictionary:
	var view: Node = village.temporary_role_view
	var key := "codex:temporary-autonomy-pressure"
	var policy := {"slots": {0: {"key": key}}}
	var records := {key: {"key": key, "provider": "codex", "lifecycle": "running", "currentActivity": "coding"}}
	view.sync(policy, records, [])
	_check(view.actors.has(key), "the temporary role reserves an actual entrance route")
	if not view.actors.has(key):
		return {}
	var role: Dictionary = view.actors[key]
	var destination: Vector2 = village.path_graph.get_point_position(role.destination)
	var first: Vector2 = role.actor.position
	# Probe beyond the reserved seat so its approach can be tested independently of spawn proximity.
	var point := destination + first.direction_to(destination) * 48.0
	for other in village.resident_states.size():
		if other != index:
			_place(village, other, Vector2(1450, 80))
			village.resident_states[other].phase = "recover"
	_place(village, 2, point)
	var approaching: float = village._outdoor_destination_pressure(index, point)
	var arrived := false
	for frame in 120:
		view.tick(STEP)
		if role.phase == "active":
			arrived = true
			break
	var nearby: float = village._outdoor_destination_pressure(index, point)
	_check(first.distance_to(point) >= 144.0 and approaching > 0.0,
		"a temporary actor still outside the radius contributes its reserved outdoor destination")
	_check(arrived and role.actor.position.distance_to(destination) <= 1.0 and is_equal_approx(nearby, approaching),
		"the after-arrival temporary actor contributes once through its physical presence")
	view.sync(policy, records, [], ROSTER)
	var unstaffed: float = village._outdoor_destination_pressure(index, point)
	_check(not view.actors.has(key) and view.reserved_destination_ids().is_empty() and is_zero_approx(unstaffed),
		"when the cast returns to the roster, the session no longer occupies a seat or adds crowd pressure")
	return {"arrival_start_distance_px": first.distance_to(point), "reserved": approaching, "arrived": nearby,
		"unstaffed": unstaffed}


func _observe_natural(remove_preferences: bool) -> Dictionary:
	var village := SCENE.instantiate()
	var path := "/private/tmp/idle-autonomy-%d-natural-%d.json" % [OS.get_process_id(), int(remove_preferences)]
	village.save_path = path
	village.settings_path = path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	if remove_preferences:
		for profile: Dictionary in village.content.residents:
			profile.erase("preferred_outings")
	var pending := {}
	var choices := {}
	var actions := {}
	var goals := {}
	var samples := []
	var no_live := true
	for frame in NATURAL_SECONDS * 4:
		village.tick_game(STEP)
		var sample := []
		for index in village.resident_states.size():
			var state: Dictionary = village.resident_states[index]
			var id := String(state.id)
			var position: Vector2 = village.resident_nodes[index].position
			var goal := int(state.goal_id)
			var phase := String(state.phase)
			no_live = no_live and not village.live_requests.has(index)
			if phase in ["travel", "field_walk", "pair_travel"]:
				var leg := "%s:%d" % [state.action, goal]
				if pending.get(id, {}).get("leg") != leg:
					pending[id] = {"leg": leg, "origin": position, "counted": false}
				if not pending[id].counted and position.distance_to(pending[id].origin) >= 24.0 						and state.action != "home":
					pending[id].counted = true
					if not choices.has(id):
						choices[id] = []
					choices[id].append(leg)
					actions[state.action] = true
					if goal >= 0:
						goals[goal] = true
			else:
				pending.erase(id)
			if (frame + 1) % 20 == 0:
				sample.append(_capture(village, index))
		if not sample.is_empty():
			samples.append({"seconds": village.game_seconds, "residents": sample})
	if not remove_preferences:
		var ids: Array = village.resident_states.map(func(state: Dictionary): return state.id)
		_check(ids.size() == ROSTER.size() and ids.all(func(id: String): return ROSTER.has(id)) and no_live,
			"clean-saved natural observation runs the default eight residents without live input")
		_check(choices.size() >= 6 and actions.size() >= 3 and goals.size() >= 4,
			"actual post-choice outdoor and everyday routes cover multiple distinct actions and graph goals")
	var result := {"choices": choices, "actions": actions.keys(), "goals": goals.keys(), "samples": samples,
		"environment": village._environment_state(), "map": village.map_mode}
	_dispose(village)
	return result


func _check_live_returns() -> Array:
	var results := []
	var actions := {}
	var route_goals := {}
	var workstations := {}
	# These roster slots share a coding approach, keeping the release location fixed.
	for id: String in ["chiikawa", "usagi", "kani", "kurimanju"]:
		var village := _spawn()
		village.game_seconds = 150.0
		village.materials = 8
		village.last_friend_time = village.game_seconds
		var index: int = village.resident_states.find_custom(func(row: Dictionary): return row.id == id)
		var state: Dictionary = village.resident_states[index]
		state.last_meal_at = village.game_seconds
		state.last_rest_at = village.game_seconds
		state.visits = 0
		state.last_work_time = village.game_seconds
		var origin: Vector2 = village.path_graph.get_point_position(8)
		_place(village, index, origin)
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		var session_id := "resident-autonomy-" + id
		village.live_sessions.preferences["codex:" + session_id] = index
		_session(village, session_id, false)
		village._schedule_next_action(index)
		var ready := _advance_until(village, index, func(): return state.phase == "live_act")
		var workstation: Vector2 = village.resident_nodes[index].position
		var desk := int(state.goal_id)
		workstations[desk] = true
		_check(ready and village._at_live_activity_station(index, "coding") and origin.distance_to(workstation) > 32.0,
			id + " prioritizes the synthetic Bridge session and walks to the real work point")
		if not ready:
			_dispose(village)
			continue
		var before := _capture(village, index)
		var materials := int(village.materials)
		var album: Dictionary = village.discovered_scenes.duplicate(true)
		var entries: int = village.journal.entry_count()
		var activity_count: int = village.activity_log.size()
		_session(village, session_id, true)
		var released := _advance_until(village, index, func(): return not village.live_requests.has(index), 16)
		var after := _capture(village, index)
		_check(released and state.action != "live" and village.resident_nodes[index].position == workstation,
			id + " releases live control and chooses an ordinary route at the existing location")
		_check(village.materials == materials and village.discovered_scenes == album 			and village.journal.entry_count() == entries and village.activity_log.size() == activity_count,
			id + " provider completion produces no game materials, album, diary or activity credit")
		var first_motion := 0.0
		for frame in 24:
			var previous: Vector2 = village.resident_nodes[index].position
			_tick(village, index)
			first_motion = maxf(first_motion, previous.distance_to(village.resident_nodes[index].position))
		var distance := workstation.distance_to(village.resident_nodes[index].position)
		_check(distance > 16.0 and first_motion <= float(village.content.residents[index].speed) * STEP + 1.0,
			id + " follows that route at walking speed from the workstation")
		actions[after.action] = true
		route_goals[JSON.stringify(after.destination)] = true
		results.append({"before": before, "after": after, "movement_px": distance, "max_step_px": first_motion})
		_dispose(village)
	_check(workstations.size() == 1 and actions.size() >= 2 and route_goals.size() >= 2,
		"same workstation releases lead to distinct autonomously selected activities and destinations")
	return results


func _place(village: Node, index: int, point: Vector2) -> void:
	village.resident_nodes[index].position = point
	village.resident_states[index].position = point


func _capture(village: Node, index: int) -> Dictionary:
	var state: Dictionary = village.resident_states[index]
	var position: Vector2 = village.resident_nodes[index].position
	var goal := int(state.goal_id)
	var destination: Vector2 = village.path_graph.get_point_position(goal) if village.path_graph.has_point(goal) 		else state.get("field_target", Vector2.INF)
	var route: PackedVector2Array = state.route
	return {"id": state.id, "action": state.action, "phase": state.phase, "goal": goal,
		"position": [position.x, position.y], "destination": [destination.x, destination.y] if destination.is_finite() else [],
		"route": Array(route).map(func(point: Vector2): return [point.x, point.y]), "live": village.live_requests.has(index)}
