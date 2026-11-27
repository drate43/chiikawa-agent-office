extends "res://tests/test_idle_armor_requests_world.gd"

const OBSERVE := "forest_observe"
const FOREST_PASS := 2013
const OBSERVATION := 2060
const INTERRUPTIONS := {"rain": "home", "night": "home", "hunger": "eat", "fatigue": "meadow_rest"}


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE FOREST OBSERVE WORLD FAIL: " + message)


func _forest_fixture() -> Node:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _spawn()
	village.environment_elapsed_offset = 0.0
	village.game_seconds = 150.0
	village.materials = 12
	village.last_friend_time = village.game_seconds
	village._apply_map_mode("full")
	var approach: Vector2 = village.path_graph.get_point_position(FOREST_PASS)
	var state: Dictionary = village.resident_states[0]
	state.goal_id = FOREST_PASS
	state.goal = approach
	state.position = approach
	state.route = PackedVector2Array()
	state.recent = ["work", "home", "eat"]
	state.last_meal_at = village.game_seconds
	state.last_rest_at = village.game_seconds
	state.last_work_time = village.game_seconds
	village.resident_nodes[0].position = approach
	return village


func _choose_visit(village: Node) -> int:
	# Sample ordinary visit counts through the same production choice used by the scheduler.
	for visits in range(3, 35):
		village.resident_states[0].visits = visits
		if village._choose_next_action(0) == OBSERVE:
			return visits
	return -1


func _forest_entries(village: Node) -> Array:
	return village.journal.recent_entries().filter(func(entry: Dictionary) -> bool: return entry.action == OBSERVE)


func _check_finished_visit() -> void:
	var village := _forest_fixture()
	var selected := _choose_visit(village)
	_check(selected >= 3, "a resident near the forest naturally chooses observation during a routine")
	if selected < 0:
		_dispose(village)
		return
	var materials: int = village.materials
	var album: Dictionary = village.discovered_scenes.duplicate(true)
	var provider_facts: Dictionary = village.live_sessions.snapshot()
	village._schedule_next_action(0)
	_check(village.resident_states[0].action == OBSERVE and village.resident_states[0].phase == "travel"
		and village.resident_states[0].goal_id == OBSERVATION, "the natural choice schedules a real trip")
	var arrived := _arrive(village, 0, OBSERVE)
	var perch: Vector2 = village.path_graph.get_point_position(OBSERVATION)
	_check(arrived and village.resident_nodes[0].position.distance_to(perch) <= 1.0
		and village.resident_nodes[0].current_action == "explore_look", "resident walks from the forest passage and looks around")
	_check(arrived and village.resident_nodes[0].sprite.animation == "idle_N", "observer faces north toward the grove")
	if not arrived:
		_dispose(village)
		return
	var remaining: float = village.resident_states[0].remaining
	_tick(village, 0, remaining - STEP)
	_check(_forest_entries(village).is_empty(), "approach and unfinished observation do not complete the visit")
	_tick(village, 0)
	var entries := _forest_entries(village)
	_check(entries.size() == 1 and entries[0].status == "completed" and entries[0].source == "virtual_life",
		"finished observation records one virtual-life completion")
	_check(village.materials == materials and village.discovered_scenes == album
		and village.live_sessions.snapshot() == provider_facts, "observation leaves materials, album and AI session facts unchanged")
	village._schedule_next_action(0, "home")
	var departure: PackedVector2Array = village.resident_states[0].route
	_check(departure.has(village.path_graph.get_point_position(FOREST_PASS)),
		"the resident's departure rejoins the forest passage")
	_check(_arrive(village, 0, "home") and village.resident_nodes[0].position.distance_to(Vector2(150, 575)) <= 1.0,
		"resident walks back from the forest observation to the house")
	_check(_forest_entries(village).size() == 1, "the return trip does not repeat observation completion")
	_dispose(village)


func _set_interruption(village: Node, cause: String) -> void:
	match cause:
		"rain":
			OS.set_environment("CHIIKAWA_WEATHER", "rain")
		"night":
			village.environment_elapsed_offset = 405.0
		"hunger":
			village.resident_states[0].last_meal_at -= 1000.0
		"fatigue":
			village.resident_states[0].last_rest_at -= 1000.0


func _check_interruption(cause: String) -> void:
	for phase in ["travel", "act"]:
		var village := _forest_fixture()
		var selected := _choose_visit(village)
		_check(selected >= 3, "%s %s starts from a naturally eligible routine" % [cause, phase])
		if selected < 0:
			_dispose(village)
			continue
		village._schedule_next_action(0)
		var ready: bool = _arrive(village, 0, OBSERVE) if phase == "act" else village.resident_states[0].phase == phase
		_check(ready, "%s interruption reaches the %s phase" % [cause, phase])
		_set_interruption(village, cause)
		for _step in range(80):
			if village.resident_states[0].action != OBSERVE:
				break
			_tick(village, 0)
		_check(village.resident_states[0].action == INTERRUPTIONS[cause] and _forest_entries(village).is_empty(),
			"%s redirects an ongoing %s visit to %s without observation completion (actual %s)" % [
				cause, phase, INTERRUPTIONS[cause], village.resident_states[0].action])
		_dispose(village)

	var blocked := _forest_fixture()
	var seed := _choose_visit(blocked)
	_set_interruption(blocked, cause)
	_check(seed >= 3 and blocked._choose_next_action(0) != OBSERVE, "%s excludes a previously eligible new visit" % cause)
	_dispose(blocked)


func _check_live_preemption() -> void:
	var village := _forest_fixture()
	_choose_visit(village)
	village._schedule_next_action(0)
	var arrived := _arrive(village, 0, OBSERVE)
	_check(arrived, "the resident is observing before the AI update")
	if arrived:
		var start: Vector2 = village.resident_nodes[0].position
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		village.live_sessions.on_session({"key": "codex:forest-fixture", "provider": "codex", "sessionId": "forest-fixture",
			"eventSequence": 1, "lastEvent": "turn_started", "lifecycle": "running", "currentActivity": "coding",
			"connected": true, "taskProgress": {"startedAt": 1}})
		_check(village.live_requests.has(0) and village.resident_states[0].phase.begins_with("live_")
			and village.resident_nodes[0].position == start, "live control preempts observation immediately from the current feet")
		for _step in range(80):
			_tick(village, 0)
		_check(_forest_entries(village).is_empty() and village.live_sessions.snapshot().records.has("codex:forest-fixture"),
			"interrupted observation creates no completion and preserves the actual session")
	_dispose(village)


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	_check_finished_visit()
	for cause: String in INTERRUPTIONS:
		_check_interruption(cause)
	_check_live_preemption()
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	print("IDLE FOREST OBSERVE WORLD: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
