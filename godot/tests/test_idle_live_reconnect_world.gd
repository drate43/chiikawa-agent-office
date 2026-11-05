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
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session(_record(1))
	for step in range(480):
		village.tick_game(0.25)
		if village.resident_states[0].phase == "live_act":
			break
	_check(village.resident_states[0].phase == "live_act", "the resident first reaches the real work point")
	var work_position: Vector2 = village.resident_nodes[0].position
	var work_slot: int = int(village.content.live_workstation.approaches[0])
	_check(work_position.distance_to(village.path_graph.get_point_position(work_slot)) <= 1.0,
		"the resident uses the configured work approach")
	village.live_sessions.on_connection(false)
	_check(village.live_sessions.snapshot().slots.has(0)
		and village.resident_nodes[0].cue_label.text == "연결 확인 중",
		"a disconnect keeps the resident assigned and shows confirmation overhead")
	village.tick_game(7.0)
	_check(village.resident_states[0].phase == "live_act" and village.resident_nodes[0].position == work_position,
		"the resident waits at work during the disconnect grace")
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot(["claude:reconnect-fixture"])
	village.live_sessions.on_session(_record(2))
	_check(village.live_sessions.snapshot().slots.has(0)
		and village.live_sessions.snapshot().slots[0].key == "claude:reconnect-fixture",
		"the restored snapshot keeps the same resident assignment")
	_check(village.resident_states[0].phase == "live_act" and village.resident_nodes[0].position == work_position,
		"reconnect does not teleport or restart the work route")
	_check(village.resident_nodes[0].cue_label.text == "실제 코드 작성 중",
		"confirmed activity replaces the temporary connection message")
	village.live_sessions.on_connection(false)
	village.tick_game(15.25)
	_check(village.resident_states[0].phase == "live_react"
		and village.resident_nodes[0].cue_label.text == "연결 끊김 · 생활로 돌아가요",
		"the expired grace starts a factual return reaction")
	village.tick_game(2.25)
	_check(not village.live_sessions.snapshot().slots.has(0)
		and village.resident_states[0].action != "live",
		"the resident releases the actual session and resumes village life")
	_check(village.materials == 0 and village.discovered_scenes.is_empty(),
		"disconnect and reconnect add no virtual reward or album scene")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE LIVE RECONNECT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
