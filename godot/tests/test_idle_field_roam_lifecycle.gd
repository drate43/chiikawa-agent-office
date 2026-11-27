extends "res://tests/test_idle_exploration_world.gd"

const Ground := preload("res://scripts/idle_game/idle_walkable_land.gd")


func _field() -> Node:
	var village := _spawn(61)
	var actor: Node2D = village.resident_nodes[0]
	var state: Dictionary = village.resident_states[0]
	actor.position = Vector2(530, 360)
	state.position = actor.position
	state.last_meal_at = 100.0
	state.last_rest_at = 100.0
	state.action = "rest"
	state.phase = "act"
	village.materials = 60
	village.game_seconds = 100.0
	village.last_friend_time = 100.0
	village._schedule_next_action(0, "field_roam")
	return village


func _run() -> void:
	var weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _field()
	var actor: Node2D = village.resident_nodes[0]
	var state: Dictionary = village.resident_states[0]
	_check(state.phase == "field_walk" and state.route.is_empty(), "free walk starts on current ground without a graph route")
	var visited := []
	var valid := true
	var resources := [village.materials, village.journal.entry_count()]
	for step in 1000:
		var before := actor.position
		_tick(village, 0.05)
		valid = valid and before.distance_to(actor.position) <= float(village.content.residents[0].speed) * 0.05 + 0.01
		if not state.has("field_trail"):
			break
		valid = valid and Ground.allows_segment(before, actor.position, village.map_mode, 8.0)
		if state.phase == "field_look" and not visited.has(actor.position):
			visited.append(actor.position)
	_check(visited.size() == 3 and valid, "three connected walking legs and pauses stay on ground and respect pace")
	_check(not state.has("field_trail") and state.recent.has("field_roam"), "normal reentry records the outing")
	_check(resources == [village.materials, village.journal.entry_count()], "walking creates no work or scene rewards")
	_dispose(village)

	village = _field()
	actor = village.resident_nodes[0]
	state = village.resident_states[0]
	for i in 10:
		_tick(village)
	var foot := actor.position
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session(_record(1, "running"))
	_check(actor.position == foot and village.live_requests.has(0), "actual lease preserves off-road coordinates")
	village.live_sessions.on_session(_record(2, "completed"))
	_tick(village)
	_check(state.phase == "live_react" and actor.position == foot, "terminal signal reacts at the current off-road position")
	var landed := false
	for step in 400:
		_tick(village)
		if not state.has("field_trail"):
			landed = true
			break
	_check(landed and not village.live_requests.has(0) and not state.recent.has("field_roam"), "interruption returns through a road point without recording completion")
	_dispose(village)

	village = _field()
	state = village.resident_states[0]
	for i in 10:
		_tick(village)
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session(_record(1, "running"))
	var returned := false
	for step in 1300:
		_tick(village)
		returned = returned or (state.phase == "field_return")
		if state.phase == "live_act":
			break
	_check(returned and state.phase == "live_act", "working lease walks out of the field and physically reaches the real station")
	_dispose(village)
	OS.set_environment("CHIIKAWA_WEATHER", weather)
	var failures := checks.filter(func(row): return not row.ok)
	print("IDLE FIELD ROAM LIFECYCLE: %d/%d" % [checks.size() - failures.size(), checks.size()])
	quit(0 if failures.is_empty() else 1)
