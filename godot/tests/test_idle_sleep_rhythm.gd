extends "res://tests/test_idle_armor_requests_world.gd"


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for mode: String in ["base", "east", "full"]:
		_night(mode)
	_day(false)
	_day(true)
	print("IDLE SLEEP RHYTHM: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _watch(w: Node, id: String, clock: float) -> void:
	w.environment_elapsed_offset = clock
	w.world_event_catalog.events = w.world_event_catalog.events.filter(func(e: Dictionary): return e.id == id)
	w.world_event_catalog.first_attempt_seconds = 0.0
	w.world_events.configure(w.world_event_catalog, w.world_event_adapter.capabilities())
	w.world_event_next_attempt = 0.0
	w.ambient_next_start = 0.0
	w.life_events.configure({"events": []})


func _depart(w: Node, index: int, origin: int) -> void:
	var state: Dictionary = w.resident_states[index]
	state.position = w.path_graph.get_point_position(origin)
	state.goal_id = origin
	w.resident_nodes[index].position = state.position
	state.recent.assign(["work"])
	state.last_rest_at = w.game_seconds - 95.0
	w._schedule_next_action(index)


func _recorded(w: Node, id: String) -> bool:
	return w.journal.snapshot().entries.any(func(row: Dictionary): return row.get("action") == "ambient_" + id)


func _night(mode: String) -> void:
	var w := _spawn()
	w.set_map_mode(mode)
	_watch(w, "V05", 535.0)
	_depart(w, 0, 5505)
	_check(_arrive(w, 0, "rest") and not w.resident_states[0].night_mat_sleeping,
		mode + " first arrival remains awake")
	_depart(w, 1, 87)
	var joined := false
	for step in 200:
		w.tick_game(0.1)
		if w.resident_states[1].night_mat_sleeping:
			joined = w.resident_states[0].night_mat_sleeping and w.resident_states[0].goal_id != w.resident_states[1].goal_id \
				and w.resident_nodes[0].position.distance_to(w.resident_nodes[1].position) <= 160.0
		if _recorded(w, "V05"):
			break
	_check(joined and _recorded(w, "V05"), mode + " two real arrivals trigger a recorded night scene")
	_check(not w._night_walk_available(0, w._environment_state()), mode + " no same-night repeat")
	_dispose(w)


func _day(interrupt: bool) -> void:
	var w := _spawn()
	_watch(w, "B", 180.0)
	w.materials = 2
	_check(w.place_prop("cushion"), "the optional cushion is installed")
	for state: Dictionary in w.resident_states:
		state.recent.assign(["work"])
		state.last_rest_at = -95.0
		_check(w.IdleResidentRules.wants_nap(state, w._environment_state(), 0.0) == (state.id == "hachiware"),
			state.id + " follows the resident-specific nap rule")
	_depart(w, 1, 5215)
	_check(w.cushion_owner == 1 and w.resident_states[1].phase == "travel", "book the cushion before walking")
	if interrupt:
		OS.set_environment("CHIIKAWA_WEATHER", "rain")
		w.tick_game(0.25)
		_check(w.cushion_owner == -1 and w.resident_states[1].action != "cushion" and not _recorded(w, "B"),
			"rain on the way releases the cushion without a false discovery")
		OS.set_environment("CHIIKAWA_WEATHER", "clear")
	else:
		for step in 380:
			w.tick_game(0.1)
			if w.resident_states[1].phase == "wake":
				break
		_check(w.resident_states[1].phase == "wake" and w.cushion_owner == -1, "finish with a real wake and release")
		_check(_recorded(w, "B") and int(w.discovered_scenes.get("cushion_nap", 0)) == 1,
			"the short observation and the completed nap are both recorded, once")
		_check(w.pair_cooldowns.has("cushion"), "a short nap cannot repeat immediately")
	_dispose(w)
