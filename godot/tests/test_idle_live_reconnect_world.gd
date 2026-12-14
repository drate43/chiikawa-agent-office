extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE LIVE RECONNECT WORLD FAIL: " + message)


func _record(sequence: int) -> Dictionary:
	return {"key": "claude:reconnect-fixture", "provider": "claude", "sessionId": "reconnect-fixture",
		"eventSequence": sequence, "lastEvent": "tool_started", "lifecycle": "running",
		"currentActivity": "coding", "connected": true,
		"taskProgress": {"startedAt": 1}}


func _run() -> void:
	var save_path := "/private/tmp/idle-live-reconnect-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var assignments: Array[String] = []
	village.live_sessions.control_requested.connect(func(_slot, key, _state): assignments.append(key))
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot(["claude:reconnect-fixture"])
	village.live_sessions.on_session(_record(1))
	_check(village.live_requests.has(0) and not village.live_requests[0].manager_visit
		and village.live_sessions.history_for("claude:reconnect-fixture").is_empty(),
		"a running startup snapshot immediately assigns a resident without replaying the intake or history")
	for step in range(480):
		village.tick_game(0.25)
		if village.resident_states[0].phase == "live_act":
			break
	_check(village.resident_states[0].phase == "live_act", "resident reaches the real work point")
	var work_slot: int = int(village.resident_states[0].goal_id)
	var coding_stops: Array = village.content.live_activity_stations.get(village._live_station_key(0), village.content.live_workstation).approaches
	_check(coding_stops.any(func(id): return int(id) == work_slot) and village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(work_slot)) <= 1.0,
		"resident uses the configured work approach")
	village._open_live_sessions()
	village.live_sessions.on_connection(false)
	_check("연결 끊김" in village.live_queue_label.text and "연결 확인 중" in village.live_detail_contents.text
		and "연결 확인 중" in village.live_session_list.get_item_text(0)
		and "담당 · %s · 연결 확인 중" % village.content.residents[0].name in village.live_detail_contents.text,
		"a dropped bridge immediately distinguishes last known work from current activity")
	var badge: Label = village.resident_nodes[0].session_badge_label
	_check(badge.visible and "확인 중" in badge.text, "a disconnected lease has a confirming badge during grace")
	_check(village.live_sessions.snapshot().slots.has(0)
		and village.resident_nodes[0].cue_label.text == "연결 확인 중",
		"disconnect keeps the resident assigned during its grace")
	village.tick_game(8.0)
	_check(village.live_sessions.snapshot().slots.has(0), "a short disconnect preserves ownership")
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot(["claude:reconnect-fixture"])
	village.live_sessions.on_session(_record(2))
	_check(village.live_sessions.snapshot().slots.has(0)
		and village.live_sessions.snapshot().slots[0].key == "claude:reconnect-fixture",
		"restored snapshot keeps the current owner without creating another")
	_check("코드 작성 중" in village.live_detail_contents.text and "연결 확인 중" not in village.live_detail_contents.text,
		"the authoritative snapshot restores the selected task without another event")
	_check(village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(work_slot)) <= 1.0,
		"reconnect does not teleport the resident")
	village.tick_game(25.0)
	village.live_sessions.on_session(_record(3))
	_check(village.live_sessions.snapshot().slots.has(0) and village.live_sessions.queue.is_empty()
		and village.resident_states[0].phase == "live_act" and badge.visible and assignments.size() == 1,
		"reconnect and subsequent tools preserve a running assignment beyond the old timeout")
	_check(village.live_sessions.snapshot().records["claude:reconnect-fixture"].lifecycle == "running",
		"reconnect does not fabricate completion")
	village.live_sessions.on_connection(false)
	village.tick_game(15.25)
	_check(not badge.visible, "disconnect grace expiry clears the AI badge")
	_check(village.live_sessions.snapshot().slots.is_empty()
		or village.resident_states[0].phase == "live_react",
		"a long disconnect cannot keep a resident working")
	village.tick_game(2.25)
	_check(village.live_sessions.snapshot().slots.is_empty()
		and village.resident_states[0].action != "live",
		"resident resumes village life after grace expires")
	var completed_work := 0
	var fabricated_live_reward := false
	for entry in village.activity_log:
		if String(entry.get("action", "")) == "work":
			completed_work += 1
		if String(entry.get("action", "")) == "live":
			fabricated_live_reward = true
	_check(village.materials == completed_work and not fabricated_live_reward,
		"disconnect and reconnect add no virtual reward beyond autonomous work")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE LIVE RECONNECT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
