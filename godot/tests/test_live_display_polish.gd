extends SceneTree

# Live display polish: project name stands in for a missing task title (name tag, overview row,
# session bubble); completed turns older than AssignmentRules.STALE_COMPLETED_MS give up their cast
# slot while open idle sessions keep theirs; several long rests get distinct, reachable home spots.
const AssignmentRules := preload("res://scripts/rules/assignment_rules.gd")
const MINUTE := 60.0 * 1000.0
const HOUR := 60.0 * MINUTE
var failures := 0
var sequence := 0


func _initialize() -> void:
	call_deferred("_run")


func _now() -> float:
	return Time.get_unix_time_from_system() * 1000.0


func _session(provider: String, id: String, event: String, state: String, lifecycle: String, ago_ms: float, project: Variant = "office") -> Dictionary:
	sequence += 1
	return {"key": "%s:%s" % [provider, id], "provider": provider, "sessionId": id, "agentId": "", "parentAgentId": "",
		"projectName": project, "state": state, "currentActivity": state, "lifecycle": lifecycle,
		"connected": true, "connectionStatus": "connected", "lastEvent": event, "eventSequence": sequence,
		"lastEventAt": _now() - ago_ms,
		"taskProgress": {"projectName": project, "taskTitle": null, "lifecycle": lifecycle, "lastEventAt": _now() - ago_ms}}


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("LIVE DISPLAY POLISH FAIL: " + message)


func _frames(count: int) -> void:
	for _frame in range(count):
		await physics_frame


func _rules() -> void:
	var now := _now()
	_expect(AssignmentRules.stale_completed({"lifecycle": "completed", "lastEventAt": now - 7.0 * HOUR}, now), "7 h completed not stale")
	_expect(not AssignmentRules.stale_completed({"lifecycle": "completed", "lastEventAt": now - 5.0 * HOUR}, now), "5 h completed counted stale")
	_expect(not AssignmentRules.stale_completed({"lifecycle": "waiting", "lastEventAt": now - 30.0 * HOUR}, now), "Idle waiting session counted stale")
	_expect(not AssignmentRules.stale_completed({"lifecycle": "completed"}, now), "Missing lastEventAt counted stale")


func _end(slots, key: String) -> void:
	var parts := key.split(":")
	var ended := _session(parts[0], parts[1], "session_end", "idle", "disconnected", 0.0)
	ended.connected = false
	ended.connectionStatus = "disconnected"
	slots.on_live_session(ended)


func _run() -> void:
	_rules()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	await _frames(8)
	var slots = world.agent_slots

	# (3) Every character resting at once: distinct spots, each reached.
	var keys: Array[String] = []
	for index in range(world.agents.size()):
		var idle := _session("claude", "rest%d" % index, "session_idle", "idle", "waiting", 20.0 * MINUTE)
		slots.on_live_session(idle)
		keys.append(idle.key)
	_expect(world.live_sessions.size() == world.agents.size(), "Fixture: not every character got a resting session")
	for _frame in range(4800):
		await physics_frame
		if world.agents.all(func(actor) -> bool: return actor.route.is_empty()) and slots.long_resting.size() == keys.size():
			break
	await _frames(3)
	var spots: Array[Vector2] = []
	for key in keys:
		var index: int = world.live_sessions[key]
		var actor = world.agents[index]
		_expect(slots.long_resting.has(key), "Not resting: " + key)
		_expect(actor.global_position.distance_to(world.cast.home_spots.get(index, Vector2.INF)) < 24.0, "Did not reach its rest spot: %d at %s spot %s" % [index, actor.global_position, world.cast.home_spots.get(index)])
		spots.append(actor.global_position)
	var closest := INF
	for a in range(spots.size()):
		for b in range(a + 1, spots.size()):
			closest = minf(closest, spots[a].distance_to(spots[b]))
	_expect(closest >= 32.0, "Resting characters stack: closest pair %.1f px" % closest)
	print("REST SPOTS ", spots, " closest=%.1f" % closest)
	for key in keys:
		_end(slots, key)
	_expect(world.live_sessions.is_empty(), "Fixture: rest sessions did not leave")

	# (1) Working session without a task title shows its project.
	world.bubble_mode = 1
	var work := _session("claude", "work", "tool_started", "testing", "running", 0.0, "chiikawa_agent_office")
	slots.on_live_session(work)
	var work_index: int = world.live_sessions[work.key]
	world.overview.refresh_overview()
	var label: String = world.overview.actor_label_layout.get(work_index, {}).get("name", world.agent_labels[work_index].text)
	_expect(label.begins_with(String(world.agents[work_index].behavior_profile.display_name) + " · chiikawa_agent_office"), "Name tag lacks project up front: " + label)
	_expect(world.overview.overview_signature.contains("chiikawa_agent_office · testing"), "Overview row lacks project: " + world.overview.overview_signature)
	var bubble: String = world.overview.actor_label_layout.get(work_index, {}).get("badge", world.agent_badges[work_index].text)
	_expect(bubble.contains("테스트 중") and bubble.contains("chiikawa_age"), "Session bubble lacks state/project: " + bubble)
	var unnamed := _session("codex", "unnamed", "tool_started", "coding", "running", 0.0, null)
	slots.on_live_session(unnamed)
	world.overview.refresh_overview()
	_expect(world.overview.overview_signature.contains("작업명 미관측 · coding"), "No project should keep the unknown title")

	# (2) Old completed turn takes no slot and folds into one overview line; idle open session keeps its slot.
	var stale := _session("codex", "old_done", "turn_completed", "completed", "completed", 7.0 * HOUR, null)
	slots.on_live_session(stale)
	_expect(not world.live_sessions.has(stale.key) and not world.resident_manager.orca_residents.has(stale.key), "Old completed session took a character")
	var idle_old := _session("claude", "idle_old", "session_idle", "idle", "waiting", 30.0 * HOUR)
	slots.on_live_session(idle_old)
	_expect(world.live_sessions.has(idle_old.key), "Idle open session lost its character")
	var recent := _session("codex", "recent_done", "turn_completed", "completed", "completed", 1.0 * HOUR, null)
	slots.on_live_session(recent)
	_expect(world.live_sessions.has(recent.key), "Recent completed session should keep its character")
	world.registry.records[recent.key].lastEventAt = _now() - 7.0 * HOUR
	await _frames(2)
	_expect(not world.live_sessions.has(recent.key), "Completed session aging past the limit kept its character")
	_expect(world.live_sessions.has(idle_old.key), "Aging check released an idle open session")
	world.overview.refresh_overview()
	var last_row: String = world.overview_rows.get_child(world.overview_rows.get_child_count() - 1).text if world.overview_rows.get_child_count() > 0 else ""
	_expect(last_row.contains("세션 2개") and last_row.contains("Codex 2"), "Stale sessions not folded at the bottom: " + last_row)

	if failures == 0:
		print("LIVE DISPLAY POLISH PASS: project fallback in tag/row/bubble, stale completed release, idle kept, rest spots apart")
	quit(1 if failures else 0)
