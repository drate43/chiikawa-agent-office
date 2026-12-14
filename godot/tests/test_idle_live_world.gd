extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE LIVE WORLD FAIL: " + message)


func _record(sequence: int, event: String, lifecycle: String) -> Dictionary:
	return {"key": "codex:world-fixture", "provider": "codex", "sessionId": "world-fixture",
		"eventSequence": sequence, "lastEvent": event, "lifecycle": lifecycle,
		"currentActivity": "coding", "connected": true,
		"taskProgress": {"startedAt": 1}}


func _run() -> void:
	var save_path := "/private/tmp/idle-live-world-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	for index in range(1, village.resident_states.size()):
		var other_state: Dictionary = village.resident_states[index]
		other_state.phase = "recover"
		other_state.remaining = 1000.0
		village.resident_states[index] = other_state
	var before: Dictionary = village.game_snapshot()
	var album_before: String = village.album_button.text
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session(_record(1, "turn_started", "running"))
	_check(village.live_requests.has(0), "the running turn requests a resident")
	var badge: Label = village.resident_nodes[0].session_badge_label
	_check(badge.visible and badge.text.begins_with("AI · Codex"),
		"the assigned resident has an AI badge before reaching the workstation")
	var working_color: Color = badge.get_theme_stylebox("normal").bg_color
	var saw_manager := false
	for step in range(400):
		village.tick_game(0.25)
		if village.resident_states[0].phase == "live_manager":
			saw_manager = true
			var staff: Node2D = village.venue_staff_sprites.labor
			_check(staff.position.distance_to(village.resident_nodes[0].position) < 90.0
				and String(staff.get_meta("asset", "")).ends_with("point.png"),
				"the actual intake occurs beside the same labor clerk that gives work")
		if village.resident_states[0].phase == "live_act":
			break
	_check(saw_manager, "a confirmed new work activity visits the labor armor first")
	_check(village.manager_seen.get("codex:world-fixture", "") == "coding",
		"the manager handoff is recorded once per observed activity")
	_check(village.resident_states[0].phase == "live_act", "resident walks to the real work point")
	var target_id: int = int(village.resident_states[0].goal_id)
	_check((int(village.content.live_activity_stations.coding.approaches[0]) == target_id
		or int(village.content.live_activity_stations.coding.approaches[1]) == target_id)
		and village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(target_id)) <= 1.0,
		"coding visits the mapped grass-work approach")
	_check("코드 작성" in village.resident_nodes[0].cue_label.text,
		"actual work is shown above the resident")
	_check(village.resident_nodes[0].sprite.animation == "clip_grass_pull_S",
		"coding uses its temporary V1 activity clip")
	village.tick_game(12.0)
	_check(village.resident_nodes[0].sprite.animation == "clip_grass_pull_S"
		and village.resident_states[0].phase == "live_act",
		"the active work clip remains beyond the former visit timer")
	var sequence := 2
	for result in ["passed", "failed"]:
		var test_record := _record(sequence, "tool_completed" if result == "passed" else "tool_failed", "running")
		test_record.currentActivity = "testing"
		test_record.testResult = result
		village.live_sessions.on_session(test_record)
		_check(village.resident_nodes[0].sprite.animation == ("clip_chiikawa_unique_03_S" if result == "passed" else "clip_codex_surprised_S"),
			"confirmed test %s has a temporary response clip" % result)
		sequence += 1
	for activity in ["researching", "planning", "reviewing", "testing", "debugging"]:
		var activity_record := _record(sequence, "tool_started", "running")
		activity_record.currentActivity = activity
		village.live_sessions.on_session(activity_record)
		_check(village.resident_nodes[0].sprite.animation == "clip_codex_idle_S"
			and village.resident_nodes[0].cue_label.text == String(village.live_requests[0].state.text),
			"%s updates the cue but uses a neutral clip at the coding station" % activity)
		sequence += 1
	var shell_record := _record(2, "tool_started", "running")
	shell_record.eventSequence = sequence
	shell_record.currentActivity = "unknown"
	shell_record.activitySource = {"confidence": "heuristic"}
	village.live_sessions.on_session(shell_record)
	_check(village.resident_nodes[0].cue_label.text == "실제 작업 중 (추정)",
		"an unclassified shell command is not called code editing")
	_check(village.resident_nodes[0].sprite.animation == "clip_codex_idle_S",
		"unknown activity returns to the neutral clip")
	sequence += 1
	var ongoing := _record(sequence, "tool_started", "running")
	ongoing.currentActivity = "researching"
	village.live_sessions.on_session(ongoing)
	for step in range(400):
		village.tick_game(0.25)
		if village.resident_states[0].phase == "live_act" and village._at_live_activity_station(0, "researching"):
			break
	_check(village._at_live_activity_station(0, "researching") and village.live_sessions.slots[0].key == "codex:world-fixture"
		and village.resident_nodes[0].sprite.animation == "clip_gathering_S"
		and village.manager_seen.get("codex:world-fixture", "") == "coding",
		"a sustained activity change moves the same resident to the new task without repeating intake")
	sequence += 1
	village.live_sessions.on_session(_record(sequence, "approval", "waiting"))
	_check("승인" in village.resident_nodes[0].cue_label.text,
		"approval wait replaces the work message")
	var approval_color: Color = badge.get_theme_stylebox("normal").bg_color
	_check("승인 대기" in badge.text and approval_color != working_color,
		"approval has its own caption and color")
	_check(village.resident_nodes[0].sprite.animation == "clip_waiting_S",
		"approval wait has a visible waiting clip")
	sequence += 1
	village.live_sessions.on_session(_record(sequence, "input_required", "waiting"))
	_check("입력" in village.resident_nodes[0].cue_label.text
		and village.resident_nodes[0].sprite.animation == "clip_waiting_S",
		"input wait keeps the factual cue and waiting clip")
	var input_color: Color = badge.get_theme_stylebox("normal").bg_color
	_check("입력 대기" in badge.text and input_color != approval_color and input_color != working_color,
		"input has its own caption and color")
	sequence += 1
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "rain")
	village.resident_states[0].last_meal_at = village.game_seconds
	village.live_sessions.on_session(_record(sequence, "turn_completed", "completed"))
	_check(village.resident_states[0].phase == "live_react", "turn completion starts a short factual reaction")
	_check(not badge.visible, "the AI badge clears as the terminal reaction begins")
	village.tick_game(2.25)
	_check(not village.live_sessions.snapshot().slots.has(0), "slot is returned after the reaction")
	_check(village.resident_states[0].action == "home", "rain during work sends released resident home while shelter is locked")
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	var after: Dictionary = village.game_snapshot()
	_check(after.materials == before.materials and after.discovered_scenes == before.discovered_scenes
		and after.restoration_stage == before.restoration_stage and after.garden == before.garden,
		"real Provider events do not grant virtual progress")
	_check(village.album_button.text == album_before, "real Provider events do not create unread scenes")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE LIVE WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
