extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE LIVE QUEUE WORLD FAIL: " + message)


func _record(provider: String, id: String, sequence: int, event: String,
		lifecycle: String, started_at: int) -> Dictionary:
	return {"key": "%s:%s" % [provider, id], "provider": provider, "sessionId": id,
		"eventSequence": sequence, "lastEvent": event, "lifecycle": lifecycle,
		"currentActivity": "coding", "connected": true,
		"taskProgress": {"startedAt": started_at}}


func _run() -> void:
	var save_path := "/private/tmp/idle-live-queue-world-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var initial_positions := [village.resident_nodes[0].position, village.resident_nodes[1].position]
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session(_record("codex", "first", 1, "turn_started", "running", 1))
	village.live_sessions.on_session(_record("claude", "second", 1, "tool_started", "running", 2))
	village.live_sessions.on_session(_record("codex", "third", 1, "turn_started", "running", 3))
	var assigned: Dictionary = village.live_sessions.snapshot().slots
	_check(assigned.size() == 2 and assigned[0].key == "codex:first" and assigned[1].key == "claude:second",
		"only two live sessions occupy the two residents")
	_check(village.live_sessions.snapshot().queue == ["codex:third"]
		and village.live_queue_label.visible and "1개" in village.live_queue_label.text,
		"the third session is shown in the waiting queue")
	_check(village.resident_nodes.size() == 2 and not village.live_requests.values().any(func(request): return request.key == "codex:third"),
		"a queued session has no extra actor or overhead cue")
	_check(village.resident_nodes[0].position == initial_positions[0]
		and village.resident_nodes[1].position == initial_positions[1],
		"assignment does not teleport residents out of their current action")
	for step in range(720):
		village.tick_game(0.25)
		if village.resident_states[0].phase == "live_act" and village.resident_states[1].phase == "live_act":
			break
	_check(village.resident_states[0].phase == "live_act" and village.resident_states[1].phase == "live_act",
		"the first two sessions reach separate work positions")
	for index in [0, 1]:
		var target_id: int = int(village.content.live_workstation.approaches[index])
		_check(village.resident_nodes[index].position.distance_to(village.path_graph.get_point_position(target_id)) <= 1.0,
			"assigned resident %d stands at its own work approach" % index)
	_check(village.materials == 0 and village.discovered_scenes.is_empty(),
		"live sessions do not award virtual materials or scenes")
	village.live_sessions.on_session(_record("codex", "first", 2, "turn_completed", "completed", 1))
	_check(village.resident_states[0].phase == "live_react" and village.resident_states[1].phase == "live_act",
		"one completed turn releases only its own resident")
	village.tick_game(2.25)
	assigned = village.live_sessions.snapshot().slots
	_check(assigned.size() == 2 and assigned[0].key == "codex:third" and assigned[1].key == "claude:second",
		"the waiting session receives the freed resident")
	_check(village.live_sessions.snapshot().queue.is_empty() and not village.live_queue_label.visible,
		"the waiting indicator disappears after assignment")
	for step in range(480):
		village.tick_game(0.25)
		if village.resident_states[0].phase == "live_act":
			break
	_check(village.resident_states[0].phase == "live_act" and village.resident_states[1].phase == "live_act",
		"the queued session walks to work without displacing the other resident")
	_check(village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(
		int(village.content.live_workstation.approaches[0]))) <= 1.0,
		"the newly assigned resident reaches the real work approach")
	_check(village.materials == 0 and village.discovered_scenes.is_empty(),
		"queue handoff grants no virtual reward or album scene")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE LIVE QUEUE WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
