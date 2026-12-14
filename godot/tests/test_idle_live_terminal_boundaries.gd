extends "res://tests/test_idle_armor_requests_world.gd"

const Bridge := preload("res://scripts/live_agent_bridge.gd")
const ACTIVE := "codex:blocked-terminal"
const PARALLEL := "codex:parallel-terminal"
const NEXT_RESIDENT := 2
const BLOCKER := 1


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE LIVE TERMINAL BOUNDARIES FAIL: " + message)


func _connect_fixture(village: Node, baseline: Array = []) -> Node:
	# Use the real signal boundary with the socket poll disabled. This fixture
	# provides normalized Bridge records and never opens a Provider connection.
	var bridge := Bridge.new()
	village.add_child(bridge)
	bridge.set_process(false)
	bridge.connection_changed.connect(village.live_sessions.on_connection)
	bridge.snapshot_received.connect(village.live_sessions.on_snapshot)
	bridge.session_update.connect(village.live_sessions.on_session)
	bridge.connection_changed.emit(true)
	bridge.snapshot_received.emit(baseline.map(func(record: Dictionary) -> String: return record.key))
	for record in baseline:
		bridge.session_update.emit(record)
	return bridge


func _record(key: String, sequence: int, event: String, lifecycle: String) -> Dictionary:
	return {"key": key, "provider": "codex", "sessionId": key.get_slice(":", 1),
		"turnId": key + "-turn", "eventSequence": sequence, "lastEvent": event,
		"lifecycle": lifecycle, "currentActivity": "coding", "connected": true,
		"taskProgress": {"startedAt": 1, "lifecycle": lifecycle}}


func _virtual_facts(village: Node) -> Array:
	return [village.materials, village.discovered_scenes.duplicate(true), village.restoration_stage,
		village.garden_state.duplicate(true), village.journal.snapshot()]


func _setup_blocked_travel(village: Node) -> Dictionary:
	village.game_seconds = 150.0
	var bridge := _connect_fixture(village)
	village.live_sessions.preferences[ACTIVE] = 0
	village.live_sessions.preferences[PARALLEL] = NEXT_RESIDENT
	village.manager_seen[ACTIVE] = "coding"
	var actor: Node2D = village.resident_nodes[0]
	var start: Vector2 = village.path_graph.get_point_position(11)
	actor.position = start
	village.resident_states[0].position = start
	bridge.session_update.emit(_record(ACTIVE, 1, "turn_started", "running"))
	village._schedule_next_action(0)
	var state: Dictionary = village.resident_states[0]
	var route: PackedVector2Array = state.route
	if state.phase != "live_travel" or route.is_empty():
		return {}
	var first_target := route[int(state.route_index)]
	var blocker: Node2D = village.resident_nodes[BLOCKER]
	blocker.position = first_target
	blocker.set_walking_lane(Vector2.ZERO)
	blocker.show()
	village.resident_states[BLOCKER].position = first_target
	return {"bridge": bridge, "actor": actor, "blocker": blocker, "first_target": first_target}


func _blocked_travel(event: String, lifecycle: String, cue: String) -> void:
	var village := _spawn()
	var fixture := _setup_blocked_travel(village)
	_check(not fixture.is_empty(), lifecycle + " fixture starts a real AI travel route")
	if fixture.is_empty():
		_dispose(village)
		return
	var bridge: Node = fixture.bridge
	var actor: Node2D = fixture.actor
	var blocker: Node2D = fixture.blocker
	var first_target: Vector2 = fixture.first_target
	var state: Dictionary = village.resident_states[0]
	for _frame in range(36):
		_tick(village, 0, 0.05)
	var original_index: int = state.route_index
	var held_at: Vector2 = actor.position
	var blocked: int = village._land_step_blocker(0, held_at, first_target, true)
	_check(state.phase == "live_travel" and original_index == 0 and blocked == BLOCKER
		and held_at.distance_to(first_target) >= 15.99,
		"%s is still blocked by the actual occupied waypoint %s, at %s" % [lifecycle, first_target, held_at])

	# A blocked route and its terminal reaction must not hold up a different resident.
	village.resident_states[NEXT_RESIDENT].phase = "act"
	bridge.session_update.emit(_record(PARALLEL, 1, "turn_started", "running"))
	var current: Dictionary = village.live_sessions.snapshot()
	_check(current.queue.is_empty() and current.slots.get(0, {}).get("key") == ACTIVE
		and current.slots.get(NEXT_RESIDENT, {}).get("key") == PARALLEL,
		"another AI turn gets its own resident while the first is blocked")
	var resources := _virtual_facts(village)
	bridge.session_update.emit(_record(ACTIVE, 2, event, lifecycle))
	var reacted := false
	var fixed_feet := true
	for _frame in range(16):
		if _frame > 0:
			_tick(village, 0)
		var phase: String = village.resident_states[0].phase
		if phase == "live_react":
			reacted = true
			fixed_feet = fixed_feet and actor.position.is_equal_approx(held_at)
			_check(actor.cue_label.text == cue, lifecycle + " reaction uses confirmed Provider wording")
			break
	_check(reacted and fixed_feet, "%s reacts from %s while waypoint %s stays occupied" % [lifecycle, held_at, first_target])
	if reacted:
		for _frame in range(16):
			if not village.live_requests.has(0):
				break
			_tick(village, 0)
	current = village.live_sessions.snapshot()
	_check(not current.slots.has(0) and not village.live_requests.has(0)
		and village.resident_states[0].action != "live" and blocker.position == first_target,
		lifecycle + " releases the visual role and resumes routine despite the persistent blocker")
	_check(current.slots.get(NEXT_RESIDENT, {}).get("key") == PARALLEL and current.queue.is_empty()
		and village.live_requests.get(NEXT_RESIDENT, {}).get("key") == PARALLEL,
		lifecycle + " does not disturb another active assignment")
	_check(current.records[ACTIVE].lifecycle == lifecycle and _virtual_facts(village) == resources,
		lifecycle + " preserves Provider facts and leaves materials, album, restoration, garden, and diary unchanged")
	print("IDLE LIVE BLOCKED %s: phase=%s at=%s target=%s slots=%s" % [
		lifecycle, village.resident_states[0].phase, actor.position, first_target, current.slots])
	_dispose(village)


func _check_plaza_reentry(boundary_turn: bool) -> void:
	var village := _spawn()
	if boundary_turn:
		# Reproduce the original north-edge detour as well as the current, deeper bend.
		village.path_graph.set_point_position(village.MARKET_BEND, Vector2(900, 352))
	var fixture := _setup_blocked_travel(village)
	_check(not fixture.is_empty(), "plaza boundary fixture starts a real AI travel route")
	if fixture.is_empty():
		_dispose(village)
		return
	var actor: Node2D = fixture.actor
	var blocker: Node2D = fixture.blocker
	var area: Rect2 = village.CENTRAL_PASSING_AREA
	var foot: Vector2 = village.CharacterEngine.foot_position(actor)
	var occupied: Vector2 = village.CharacterEngine.foot_position(blocker)
	var initial_gap := foot.distance_to(occupied)
	_check(initial_gap >= 100.0 and area.has_point(foot) and area.has_point(occupied),
		"both actors start in the plaza with separated feet (%.2fpx)" % initial_gap)
	var minimum := initial_gap
	var left := false
	var reentered := false
	var reentry_at := -1.0
	var destination: Vector2 = village.resident_states[0].route[-1]
	for frame in range(24):
		var previous := foot
		_tick(village, 0)
		foot = village.CharacterEngine.foot_position(actor)
		var nearest := Geometry2D.get_closest_point_to_segment(occupied, previous, foot) if previous != foot else foot
		minimum = minf(minimum, nearest.distance_to(occupied))
		left = left or not area.has_point(foot)
		if reentry_at < 0.0 and left and not area.has_point(previous) and area.has_point(foot):
			reentered = village.resident_states[0].phase == "live_travel"
			reentry_at = (frame + 1) * STEP
	_check(village.CharacterEngine.foot_position(blocker) == occupied,
		"the waiting resident remains at the blocked market turn")
	if boundary_turn:
		_check(left and reentered, "the live walker leaves and reenters the plaza with the waypoint still occupied")
	else:
		_check(not left, "the bookshop bend now leaves enough room to pass within the plaza")
	_check(village.resident_states[0].phase == "live_act" and actor.position.is_equal_approx(destination),
		"the live walker has reached the real station by the end of the six-second window")
	_check(minimum >= 15.99, "every actual swept walking segment keeps a 16px foot gap (minimum %.2fpx)" % minimum)
	print("IDLE LIVE PLAZA REENTRY: initial=%.2fpx minimum=%.2fpx reentry=%.2fs" % [initial_gap, minimum, reentry_at])
	_dispose(village)


func _check_idle_completed_detail() -> void:
	var village := _spawn()
	var snapshot := _record(ACTIVE, 2, "session_idle", "waiting")
	snapshot.currentActivity = "idle"
	snapshot.taskProgress.lifecycle = "completed"
	_connect_fixture(village, [snapshot])
	village._open_live_sessions()
	var detail: String = village.live_detail_contents.text
	_check(village.live_detail_panel.visible and village.selected_session_key == ACTIVE
		and "실제 세션 대기" in detail and "응답을 마쳤어요" in detail and "성공" not in detail,
		"same-turn snapshot shows current idle and neutral last response completion: " + detail.replace("\n", " | "))
	_check(village.live_sessions.snapshot().slots.is_empty() and village.live_requests.is_empty()
		and village.live_sessions.history_for(ACTIVE).is_empty(),
		"reading a baseline completion does not claim a resident or replay an event")
	_dispose(village)


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	_blocked_travel("turn_completed", "completed", "응답을 마쳤어요")
	_blocked_travel("turn_failed", "failed", "실제 턴 실패")
	_check_idle_completed_detail()
	_check_plaza_reentry(true)
	_check_plaza_reentry(false)
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	print("IDLE LIVE TERMINAL BOUNDARIES: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
