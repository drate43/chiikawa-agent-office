extends "res://tests/test_idle_exploration_world.gd"

func _run() -> void:
	var old_weather := OS.get_environment("CHIIKAWA_WEATHER")
	for scenario in ["clear", "rain", "occupied", "queued"]:
		OS.set_environment("CHIIKAWA_WEATHER", "clear")
		var village := _spawn(61)
		var state: Dictionary = village.resident_states[0]
		village._schedule_next_action(0, "river_lookout")
		var destination := int(state.goal_id)
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		village.live_sessions.on_session(_record(1, "running"))
		_check(village.live_requests[0].unfinished_outing == "river_lookout", "resident remembers interrupted walk")
		for frame in 900:
			village.live_sessions.tick(0.1)
			_tick(village)
			if state.phase == "live_act":
				break
		_check(state.phase == "live_act", "resident reaches the assigned workstation")
		if scenario == "occupied":
			village.resident_states[1].goal_id = destination
		if scenario == "rain":
			OS.set_environment("CHIIKAWA_WEATHER", "rain")
		state.last_rest_at = village.game_seconds
		state.last_meal_at = village.game_seconds
		var second := _record(1, "running")
		second.key = "codex:second-outing"
		second.sessionId = "second-outing"
		if scenario == "queued":
			village.live_sessions.preferences[second.key] = 0
			village.live_sessions.on_session(second)
		var materials := int(village.materials)
		village.live_sessions.on_session(_record(2, "completed"))
		if scenario == "queued":
			for frame in 900:
				village.live_sessions.tick(0.1)
				_tick(village)
				if village.live_requests.get(0, {}).get("key") == second.key and state.phase == "live_act":
					break
			_check(village.live_requests.get(0, {}).get("unfinished_outing") == "river_lookout", "queued visit retains the original outing")
			second.eventSequence = 2
			second.lastEvent = "turn_completed"
			second.lifecycle = "completed"
			village.live_sessions.on_session(second)
			state.last_rest_at = village.game_seconds
			state.last_meal_at = village.game_seconds
		for frame in 45:
			village.live_sessions.tick(0.1)
			_tick(village)
			if not village.live_requests.has(0):
				break
		_check(not village.live_requests.has(0), "terminal signal releases resident")
		if scenario in ["clear", "queued"]:
			_check(state.action == "river_lookout" and state.goal_id == destination, "walk to riverside resumes")
			_check(village.resident_nodes[0].cue_label.text == "강가로 다시 가요", "resident shows the resumed intention")
		elif scenario == "rain":
			_check(state.action == "home", "weather overrides the interrupted walk")
		else:
			_check(state.goal_id != destination, "occupied lookout causes a fresh choice")
		_check(village.materials == materials, "returning to life does not credit work rewards")
		_dispose(village)
	OS.set_environment("CHIIKAWA_WEATHER", old_weather)
	var failed := checks.filter(func(row): return not row.ok)
	print("IDLE LIVE OUTING RETURN ", checks.size()-failed.size(), "/", checks.size())
	quit(0 if failed.is_empty() else 1)
