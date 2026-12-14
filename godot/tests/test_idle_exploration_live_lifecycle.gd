extends "res://tests/test_idle_exploration_transitions.gd"

# Reuses actual entry traversal / reciprocal greeting, never their parent runs.
# Provider fixtures enter through the same live_sessions methods as Bridge signals.
const SESSION_KEY := "codex:exploration-fixture"


func _step(village: Node, index: int = 0, count: int = 1) -> void:
	for step in count:
		village.game_seconds += 0.1
		village.live_sessions.tick(0.1)
		village._tick_resident(index, 0.1)
		# A greeting peer is not a frozen obstacle: keep the same scene clock until
		# its exploration ends, without ticking unrelated completed-life actions.
		for other in village.resident_states.size():
			if other != index and (village.resident_states[other].has("exploration_entry") or village.resident_states[other].has("exploration_footprint_entry")):
				village._tick_resident(other, 0.1)


func _blocked(greeting: bool = false) -> Node:
	var village := _greeting(1) if greeting else _spawn(61)
	if not greeting:
		_check(_until(village, func(): return village.resident_states[0].phase == "explore_pause" and _off_node(village)), "fixture reaches actual off-node pause")
	var entry: Vector2 = village.path_graph.get_point_position(61)
	village.resident_nodes[2].position = entry
	village.resident_states[2].position = entry
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.preferences[SESSION_KEY] = 0
	var position: Vector2 = village.resident_nodes[0].position
	village.live_sessions.on_session(_record(1, "running"))
	_step(village, 0, 5)
	_check(village.resident_states[0].phase == "explore_exit" and village.resident_nodes[0].position == position, "AI waits at current off-node coordinates behind occupied exit")
	return village


func _progress(village: Node) -> Array:
	return [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]


func _terminal_record(kind: String) -> Dictionary:
	var record := _record(2, kind)
	record.lastEvent = "turn_" + kind
	return record


func _released_here(village: Node, label: String) -> void:
	var position: Vector2 = village.resident_nodes[0].position
	var progress := _progress(village)
	var saw_work := false
	var moved := false
	var saw_reaction := false
	for step in 35:
		_step(village)
		var phase: String = village.resident_states[0].phase
		saw_work = saw_work or phase in ["live_act", "live_manager_travel", "live_travel"]
		saw_reaction = saw_reaction or phase == "live_react"
		moved = moved or village.resident_nodes[0].position != position
		if not village.live_requests.has(0):
			break
	_check(saw_reaction and not saw_work and not moved, label + " reacts in place without inventing work or walking through blocked exit")
	_check(village.live_sessions.slots.is_empty() and village.live_requests.is_empty() and village.live_releases.is_empty() and village.live_sessions.queue.is_empty(), label + " releases lease and pending requests within 3.5 seconds despite blocked exit")
	_check(village.resident_states[0].has("exploration_entry") and String(village.resident_states[0].phase).begins_with("explore_"), label + " preserves safety area and resumes exploration rather than arbitrary graph travel")
	_check(not village.resident_states.any(func(state): return state.has("exploration_peer")) and village.pair_session.is_empty() and village.venue_visits.snapshot().is_empty(), label + " leaves no greeting peer, pair or venue reservation")
	_unchanged(village, progress, label + " creates no virtual completion or reward")
	observations.append({"case": label, "position": str(position), "phase": village.resident_states[0].phase,
		"slots": village.live_sessions.slots.duplicate(true), "entry_preserved": village.resident_states[0].has("exploration_entry"), "work_seen": saw_work})


func _safe_return(village: Node, label: String) -> void:
	village.resident_nodes[2].position = Vector2(100, 100)
	village.resident_states[2].position = Vector2(100, 100)
	# Current need triggers a real reassessment, not restoration of an old live route.
	village.resident_states[0].last_meal_at = village.game_seconds - 500.0
	var progress := _progress(village)
	var entry_seen := false
	var jump := false
	var expected_destination := ""
	for step in 200:
		var previous: Vector2 = village.resident_nodes[0].position
		if previous.distance_to(village.path_graph.get_point_position(61)) <= 1.0:
			expected_destination = "eat" if village._choose_goal_id(0, "eat", true) >= 0 else "home"
		_step(village)
		jump = jump or previous.distance_to(village.resident_nodes[0].position) > float(village.content.residents[0].speed) * 0.1 + 0.01
		entry_seen = entry_seen or village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(61)) <= 1.0
		if not village.resident_states[0].has("exploration_entry"):
			break
	_check(entry_seen and not jump and village.resident_states[0].action == expected_destination and not village.resident_states[0].has("exploration_target"), label + " resumes by designated exit and current hunger / seat availability after blocker leaves")
	observations.append({"case": label + "_safe_return", "entry_seen": entry_seen, "jump": jump,
		"position": str(village.resident_nodes[0].position), "phase": village.resident_states[0].phase,
		"action": village.resident_states[0].action, "expected_destination": expected_destination, "peer_position": str(village.resident_nodes[1].position),
		"peer_phase": village.resident_states[1].phase})
	_unchanged(village, progress, label + " safe return does not complete unfinished life work")


func _run() -> void:
	var weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for kind in ["completed", "failed", "interrupted"]:
		var village := _blocked(kind == "interrupted")
		village.live_sessions.on_session(_terminal_record(kind))
		_released_here(village, kind)
		_safe_return(village, kind)
		_dispose(village)
	var village := _blocked()
	var position: Vector2 = village.resident_nodes[0].position
	var progress := _progress(village)
	village.live_sessions.on_connection(false)
	# Remove the obstacle during grace: only connection confirmation can hold movement.
	village.resident_nodes[2].position = Vector2(100, 100)
	_step(village, 0, 20)
	_check(village.resident_nodes[0].position == position and village.live_requests[0].state.status == "confirming" and village.live_sessions.slots.has(0), "disconnect grace freezes exit even after physical blocker is removed")
	village.resident_nodes[2].position = village.path_graph.get_point_position(61)
	village.live_sessions.tick(village.live_sessions.disconnect_grace_seconds)
	_released_here(village, "disconnect_expired")
	_unchanged(village, progress, "disconnect and grace expiry preserve rewards")
	_safe_return(village, "disconnect_expired")
	# A fresh running snapshot restores the role once even after the resident was released.
	var restored: Array[String] = []
	village.live_sessions.control_requested.connect(func(_slot, key, _state): restored.append(key))
	village.live_sessions.on_connection(true)
	for duplicate in 2:
		village.live_sessions.on_snapshot([SESSION_KEY])
		village.live_sessions.on_session(_record(1, "running"))
	_check(restored == [SESSION_KEY] and village.live_requests.get(0, {}).get("key") == SESSION_KEY
		and not village.live_requests[0].manager_visit, "post-expiry duplicate snapshots restore the active owner without replaying the intake")
	_dispose(village)

	village = _blocked()
	position = village.resident_nodes[0].position
	progress = _progress(village)
	var signals := {"controls": 0, "releases": 0}
	village.live_sessions.control_requested.connect(func(_slot, _key, _state): signals.controls += 1)
	village.live_sessions.release_requested.connect(func(_slot, _key, _state): signals.releases += 1)
	village.live_sessions.on_connection(false)
	village.resident_nodes[2].position = Vector2(100, 100)
	_step(village, 0, 5)
	village.live_sessions.on_connection(true)
	_step(village, 0, 5)
	_check(village.resident_nodes[0].position == position and village.live_sessions.awaiting_snapshot, "socket reconnection alone cannot resume unconfirmed work")
	for duplicate in 2:
		village.live_sessions.on_snapshot([SESSION_KEY])
		village.live_sessions.on_session(_record(1, "running"))
	var entry_seen := false
	var work_seen := false
	var jump := false
	for step in 1200:
		var previous: Vector2 = village.resident_nodes[0].position
		_step(village)
		jump = jump or previous.distance_to(village.resident_nodes[0].position) > float(village.content.residents[0].speed) * 0.1 + 0.01
		entry_seen = entry_seen or village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(61)) <= 1.0
		if not work_seen and village.resident_states[0].phase == "live_act":
			work_seen = true
			_step(village, 0, 80)
			_check(village.resident_states[0].phase == "live_act" and signals.releases == 0, "reconnected work continues until a terminal event")
			village.live_sessions.on_session(_terminal_record("completed"))
		if not village.live_requests.has(0):
			break
	_check(entry_seen and work_seen and not jump and village.live_requests.is_empty(), "authoritative running snapshot resumes through designated exit, one real visit, and return")
	_check(signals.controls == 0 and signals.releases == 1 and village.live_sessions.slots.is_empty(), "same-turn duplicate snapshots create no second control request or lingering lease")
	_unchanged(village, progress, "reconnected visit preserves materials, album and life journal")
	var return_position: Vector2 = village.resident_nodes[0].position
	var return_visits: int = village.resident_states[0].visits
	village.live_sessions.on_snapshot([SESSION_KEY])
	village.live_sessions.on_session(_terminal_record("completed"))
	_check(village.live_requests.is_empty() and village.live_sessions.queue.is_empty() and village.resident_states[0].visits == return_visits and village.resident_nodes[0].position == return_position, "duplicate snapshot after return changes neither visit count nor coordinates")
	observations.append({"case": "reconnect_before_expiry", "entry_seen": entry_seen, "work_seen": work_seen, "additional_controls": signals.controls, "releases": signals.releases})
	_dispose(village)
	OS.set_environment("CHIIKAWA_WEATHER", weather)
	await process_frame
	var failures := checks.filter(func(row): return not row.ok)
	var evidence := "/private/tmp/idle-exploration-live-lifecycle-%d.json" % OS.get_process_id()
	var report := FileAccess.open(evidence, FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "observations": observations,
		"scope": "isolated actual scene ticks and live_sessions Bridge API fixtures; cancellation is protocol turn_interrupted; no live Provider login"}, "\t"))
	report.close()
	print("IDLE EXPLORATION LIVE LIFECYCLE: %s (%d/%d checks); report=%s" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size(), evidence])
	quit(0 if failures.is_empty() else 1)
