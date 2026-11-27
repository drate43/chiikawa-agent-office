extends "res://tests/test_idle_exploration_world.gd"

func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _spawn(61)
	var state: Dictionary = village.resident_states[0]
	village.resident_nodes[0].position = Vector2(530, 360)
	state.position = village.resident_nodes[0].position
	state.action = "rest"
	state.phase = "act"
	state.recent = ["work", "rest"]
	village.materials = 0
	village.game_seconds = 100.0
	village.last_friend_time = 100.0
	state.last_meal_at = 100.0
	state.last_rest_at = 100.0
	village.garden_state.meal_prepared = false
	village.garden_state.observed_scene = true
	village.placed_props.clear()
	var entries: Array = village.content.activities.explore_walk.approaches
	for index in entries.size():
		village.resident_states[index + 1].goal_id = entries[index]
	_check(village._choose_goal_id(0, "explore_walk", true) == -1, "all designated exploration entries are occupied")
	_check(village._can_field_roam(0), "current open grass supports free life without visiting an entry node")
	_check(not village.content.activities.has("field_roam"), "free life has no fake activity destination")
	var before := [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]
	var selected := []
	for visits in 48:
		state.visits = visits
		if village._choose_next_action(0) == "field_roam": selected.append(visits)
	_check(not selected.is_empty(), "actual world selector chooses free life with zero materials and occupied graph entries")
	_check([village.materials, village.discovered_scenes, village.journal.entry_count()] == before, "decision itself grants no reward or completion")
	for condition in ["rain", "hungry", "tired", "live", "release", "pair"]:
		if condition == "rain": OS.set_environment("CHIIKAWA_WEATHER", "rain")
		if condition == "hungry": state.last_meal_at = -1000.0
		if condition == "tired": state.last_rest_at = -1000.0
		if condition == "live": village.live_requests[0] = {"key": "choice-test"}
		if condition == "release": village.live_releases[0] = {"key": "choice-test"}
		if condition == "pair": village.pair_session = {"indices": [0, 1], "action": "friend"}
		var safe := true
		for visits in selected:
			state.visits = visits
			safe = safe and village._choose_next_action(0) != "field_roam"
		_check(safe, condition + " takes priority over free-life curiosity")
		OS.set_environment("CHIIKAWA_WEATHER", "clear")
		state.last_meal_at = 100.0
		state.last_rest_at = 100.0
		village.live_requests.clear()
		village.live_releases.clear()
		village.pair_session.clear()
	village.pochette_visit_requests[0] = true
	_check(village._choose_next_action(0) == "pochette_visit", "an explicit pending life visit remains ahead of free roaming")
	village.restoration_stage = village.content.restoration.stage_costs.size()
	state.used_props.shared_shade = true
	village.resident_states[1].phase = "act"
	village.resident_states[1].action = "rest"
	village.content.residents[0].preference = "shared_shade"
	var invitations := 0
	var respected := true
	for visits in 48:
		state.visits = visits
		village.pair_session.clear()
		var choice: String = village._choose_next_action(0)
		if not village.pair_session.is_empty():
			invitations += 1
			respected = respected and choice != "field_roam"
	_check(invitations > 0 and respected, "a pair invitation created during candidate scoring removes free roaming before the final choice")
	observations.append({"free_choices": selected, "materials": village.materials, "position": village.resident_nodes[0].position})
	_dispose(village)
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	var failures := checks.filter(func(row): return not row.ok)
	var path := "/private/tmp/idle-field-roam-choice-%d.json" % OS.get_process_id()
	var report := FileAccess.open(path, FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "observations": observations, "passed": checks.size() - failures.size(), "total": checks.size()}, "\t"))
	report.close()
	print("IDLE FIELD CHOICE WORLD: %s (%d/%d); report=%s" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size(), path])
	quit(0 if failures.is_empty() else 1)
