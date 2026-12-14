extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE LIVE QUEUE WORLD FAIL: " + message)


func _record(id: String, sequence: int, event: String = "tool_started") -> Dictionary:
	return {"key": "codex:" + id, "provider": "codex", "sessionId": id,
		"eventSequence": sequence, "lastEvent": event, "lifecycle": "running",
		"currentActivity": "coding", "connected": true, "taskProgress": {"startedAt": sequence}}


func _run() -> void:
	var save_path := "/private/tmp/idle-live-queue-world-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var presentations: Array[String] = []
	village.live_sessions.control_requested.connect(func(_slot: int, key: String, _state: Dictionary): presentations.append(key))
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	var before_materials: int = village.materials
	village.work_only_button.button_pressed = true
	village.live_sessions.on_session(_record("first", 1))
	_check(village.resident_nodes[0].visible and not village.resident_nodes[1].visible,
		"work-only mode shows the assigned resident on the first event")
	village._open_live_sessions()
	_check("마을 방문" in village.live_detail_contents.text and village.content.residents[0].name in village.live_detail_contents.text,
		"the selected session identifies its current resident")
	for id in ["second", "third", "fourth"]:
		village.live_sessions.on_session(_record(id, 1))
	_check(village.live_sessions.snapshot().slots.size() == 1
		and village.live_sessions.snapshot().queue.size() == 3,
		"four active sessions produce one short visit and three presentation waits")
	_check(village.materials == before_materials and village.discovered_scenes.is_empty(),
		"provider events do not award village progress")
	_check("4개 진행" in village.live_queue_label.text and "3건" in village.live_queue_label.text,
		"the UI separates active sessions from pending screen visits")
	village._select_live_session(1)
	_check(village.selected_session_key == "codex:fourth" and "방문 대기 3번째" in village.live_detail_contents.text,
		"the session detail distinguishes list order from the actual presentation queue")
	village._select_live_session(0)
	var first_slot: int = int(village.live_sessions.snapshot().slots.keys()[0])
	var other_slot := 1 - first_slot
	for step in range(500):
		village.tick_game(0.25)
		if village.resident_states[first_slot].phase == "live_act":
			break
	_check(village.resident_states[first_slot].phase == "live_act", "the first resident reaches the work point")
	_check(village.resident_states[other_slot].phase not in ["live_travel", "live_act", "live_react"],
		"the other resident remains in the autonomous village loop")
	var actor: Node2D = village.resident_nodes[first_slot]
	var obstacles: Array[Rect2] = []
	village._place_resident_labels(actor, obstacles, village.map_bounds, 0, true, false)
	_check(actor.session_badge_label.self_modulate.a > 0.0 and actor.cue_label.self_modulate.a == 0.0
		and "코드 작성" in actor.cue_label.text, "the map only paints the status once and keeps the room cue")
	for sequence in range(2, 12):
		village.live_sessions.on_session(_record("first", sequence))
	_check(village.live_sessions.queue == ["codex:second", "codex:third", "codex:fourth"],
		"updates at the workstation are shown in this visit, with no repeat in the queue")
	var other_start: Vector2 = village.resident_nodes[other_slot].position
	village.tick_game(5.0)
	_check(village.resident_nodes[other_slot].position != other_start
		or int(village.resident_states[other_slot].visits) > 0,
		"the unassigned resident continues living while the first presents AI status")
	for step in range(1000):
		village.tick_game(0.25)
		if presentations.size() == 4 and village.live_sessions.snapshot().slots.is_empty():
			break
	_check(presentations == ["codex:first", "codex:second", "codex:third", "codex:fourth"],
		"each distinct session receives one visit in order")
	_check(village.live_sessions.snapshot().slots.is_empty()
		and village.live_sessions.snapshot().queue.is_empty(),
		"all presentation leases end without ending the real sessions")
	_check("4개 진행" in village.live_queue_label.text,
		"ongoing provider sessions remain visible after residents return to life")
	_check(village.resident_nodes.all(func(actor: Node2D) -> bool: return not actor.visible),
		"work-only mode stops showing autonomous residents after the final visit")
	_check("세션 기록만 표시" in village.live_detail_contents.text and village.camera_follow_button.disabled,
		"the session remains active without a followable resident after a short visit")
	village.work_only_button.button_pressed = false
	_check(village.resident_nodes.any(func(actor: Node2D) -> bool: return actor.visible),
		"leaving work-only mode restores visible autonomous residents")
	var visits_after: int = int(village.resident_states[0].visits) + int(village.resident_states[1].visits)
	village.tick_game(60.0)
	_check(int(village.resident_states[0].visits) + int(village.resident_states[1].visits) > visits_after,
		"both residents continue the idle loop during long running sessions")
	_check(village.live_sessions.snapshot().records.size() == 4,
		"presentation completion never fabricates provider completion")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE LIVE QUEUE WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
