extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE LIVE PAIR FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-live-pair-%d.json" % OS.get_process_id()
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"materials": 8, "placed_props": {},
		"discovered_scenes": {"shared_shade": 1, "garden_flower": 1}, "restoration_stage": 3,
		"garden": {"variant": "flower", "elapsed_game_seconds": 900.0, "observed_scene": true,
			"cycle": 2, "meal_prepared": true, "meal_served": false},
		"saved_at": int(Time.get_unix_time_from_system())}))
	file.close()
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	for index in range(2, village.resident_states.size()):
		var idle_state: Dictionary = village.resident_states[index]
		idle_state.phase = "recover"
		idle_state.remaining = 1000.0
		village.resident_states[index] = idle_state
	for step in range(800):
		village.tick_game(0.25)
		if village.pair_session.get("action", "") == "shared_meal" and village.pair_session.get("phase", "") == "act":
			break
	_check(village.pair_session.get("phase", "") == "act", "the shared meal is underway")
	var before_materials: int = village.materials
	var before_positions := [village.resident_nodes[0].position, village.resident_nodes[1].position]
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session({"key": "codex:pair-fixture", "provider": "codex", "sessionId": "pair-fixture",
		"eventSequence": 1, "lastEvent": "turn_started", "lifecycle": "running",
		"currentActivity": "coding", "connected": true, "taskProgress": {"startedAt": 1}})
	_check(village.resident_states[0].phase == "pair_act", "a real turn does not interrupt a two-person meal mid-action")
	_check(village.resident_states[1].phase == "pair_act", "the partner keeps eating")
	_check(village.resident_nodes[0].position == before_positions[0]
		and village.resident_nodes[1].position == before_positions[1], "the request does not teleport either resident")
	_check(village.resident_nodes[0].cue_label.text == "실제 세션을 확인하러 가요",
		"the requested resident shows a factual overhead message")
	for step in range(480):
		village.tick_game(0.25)
		if village.resident_states[0].phase == "live_act":
			break
	_check(village.garden_state.meal_served and village.resident_states[0].phase == "live_act",
		"the pair finishes before the resident reaches actual work")
	_check(village.resident_states[1].phase != "live_act", "only the requested resident goes to work")
	_check(village.resident_nodes[0].cue_label.text == "실제 코드 작성 중",
		"the workstation shows the provider activity overhead")
	_check(village.materials == before_materials, "the real turn does not add virtual materials")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE LIVE PAIR: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
