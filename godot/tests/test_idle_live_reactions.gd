extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE LIVE REACTIONS FAIL: " + message)


func _run() -> void:
	for ending in ["failed", "interrupted"]:
		var save_path := "/private/tmp/idle-live-%s-%d.json" % [ending, OS.get_process_id()]
		DirAccess.remove_absolute(save_path)
		var village := SCENE.instantiate()
		village.save_path = save_path
		village.live_bridge_enabled = false
		root.add_child(village)
		village.set_process(false)
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		var record := {"key": "codex:reaction-fixture", "provider": "codex",
			"sessionId": "reaction-fixture", "eventSequence": 1,
			"lastEvent": "turn_started", "lifecycle": "running",
			"currentActivity": "coding", "connected": true,
			"taskProgress": {"startedAt": 1}}
		village.live_sessions.on_session(record)
		for step in range(400):
			village.tick_game(0.25)
			if village.resident_states[0].phase == "live_act":
				break
		_check(village.resident_states[0].phase == "live_act", ending + " reaches a live visit")
		var before: Dictionary = village.game_snapshot()
		record.eventSequence = 2
		record.lastEvent = "turn_" + ending
		record.lifecycle = ending
		village.live_sessions.on_session(record)
		var clip := "codex_disappointed" if ending == "failed" else "codex_surprised"
		_check(village.resident_states[0].phase == "live_react", ending + " starts a reaction")
		_check(village.resident_nodes[0].sprite.animation == "clip_%s_S" % clip,
			ending + " uses the matching temporary V1 reaction")
		var after: Dictionary = village.game_snapshot()
		_check(after.materials == before.materials and after.discovered_scenes == before.discovered_scenes,
			ending + " does not change virtual rewards")
		village.queue_free()
		await process_frame
		DirAccess.remove_absolute(save_path)
	print("IDLE LIVE REACTIONS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
