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
	var before: Dictionary = village.game_snapshot()
	var album_before: String = village.album_button.text
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session(_record(1, "turn_started", "running"))
	_check(village.live_requests.has(0), "the running turn requests a resident")
	var saw_manager := false
	for step in range(400):
		village.tick_game(0.25)
		if village.resident_states[0].phase == "live_manager":
			saw_manager = true
		if village.resident_states[0].phase == "live_act":
			break
	_check(saw_manager, "a confirmed new work activity visits the labor armor first")
	_check(village.manager_seen.get("codex:world-fixture", "") == "coding",
		"the manager handoff is recorded once per observed activity")
	_check(village.resident_states[0].phase == "live_act", "resident walks to the real work point")
	var target_id: int = int(village.content.live_workstation.approaches[0])
	_check(village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(target_id)) <= 1.0,
		"real work uses the dedicated workstation approach")
	_check("코드 작성" in village.resident_nodes[0].cue_label.text,
		"actual work is shown above the resident")
	_check(village.resident_nodes[0].sprite.animation == "clip_grass_pull_S",
		"coding uses its temporary V1 activity clip")
	village.tick_game(3.0)
	_check(village.resident_nodes[0].sprite.animation == "clip_grass_pull_S"
		and village.resident_states[0].phase == "live_act",
		"the activity clip remains visible throughout the short visit")
	var sequence := 2
	for activity in ["researching", "planning", "reviewing", "testing", "debugging"]:
		var activity_record := _record(sequence, "tool_started", "running")
		activity_record.currentActivity = activity
		village.live_sessions.on_session(activity_record)
		var expected_clip: String = {"researching": "gathering", "planning": "studying",
			"reviewing": "sticker_work", "testing": "qualification_exam",
			"debugging": "hunting"}[activity]
		var expected_direction := "E" if activity == "debugging" else "S"
		_check(village.resident_nodes[0].sprite.animation == "clip_%s_%s" % [expected_clip, expected_direction],
			"%s changes the visible activity clip" % activity)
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
	village.live_sessions.on_session(_record(sequence, "approval", "running"))
	_check("승인" in village.resident_nodes[0].cue_label.text,
		"approval wait replaces the work message")
	_check(village.resident_nodes[0].sprite.animation == "clip_waiting_S",
		"approval wait has a visible waiting clip")
	sequence += 1
	village.live_sessions.on_session(_record(sequence, "input_required", "running"))
	_check("입력" in village.resident_nodes[0].cue_label.text
		and village.resident_nodes[0].sprite.animation == "clip_waiting_S",
		"input wait keeps the factual cue and waiting clip")
	sequence += 1
	village.live_sessions.on_session(_record(sequence, "turn_completed", "completed"))
	_check(village.resident_states[0].phase == "live_react", "turn completion starts a short factual reaction")
	village.tick_game(2.25)
	_check(not village.live_sessions.snapshot().slots.has(0), "slot is returned after the reaction")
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
