extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _session(id: String, agent_id: String = "", role: String = "") -> Dictionary:
	return {"key": "claude:" + id, "provider": "claude", "sessionId": id,
		"agentId": agent_id, "parentAgentId": "main" if not agent_id.is_empty() else "",
		"agentType": role, "state": "idle", "currentActivity": "idle", "lifecycle": "running",
		"connected": true, "connectionStatus": "connected", "lastEvent": "session_started", "eventSequence": 1}


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("CHARACTER ASSIGNMENT FAIL: " + message)


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(8):
		await physics_frame
	var parent := _session("main")
	var child := _session("main:explore", "explore", "Explore")
	var second := _session("second")
	world.agent_slots.on_live_session(parent.duplicate(true))
	world.agent_slots.on_live_session(child.duplicate(true))
	world.agent_slots.on_live_session(second.duplicate(true))
	_expect(world.live_sessions.get(parent.key) == 0 and world.live_sessions.get(child.key) == 1 and world.live_sessions.get(second.key) == 2, "Separate sessions or Explore preference did not get cast order")
	_expect(not world.resident_manager.orca_residents.has(child.key), "Free cast was bypassed for a child")
	world.agent_slots.on_live_snapshot([])
	_expect(world.live_sessions.get(child.key) == 1, "Snapshot absence released a live assignment")
	child.eventSequence = 2
	child.lastEvent = "tool_started"
	world.agent_slots.on_live_session(child.duplicate(true))
	_expect(world.live_sessions.get(child.key) == 1, "Reconnect changed the character")
	var child_position: Vector2 = world.agents[1].position
	var appearance_order: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/character_role_preferences.json")).appearance_order
	var cast_ids := []
	for character in world.CHARACTER_CAST:
		cast_ids.append(String(character.profile.character_id))
	for offset in range(3, world.CHARACTER_CAST.size()):
		var filler := _session("cast_filler_%d" % offset)
		world.agent_slots.on_live_session(filler)
		_expect(world.live_sessions.get(filler.key) == cast_ids.find(appearance_order[offset]), "Additional cast slot did not follow popularity order")
	var third := _session("third")
	world.agent_slots.on_live_session(third.duplicate(true))
	_expect(world.live_sessions.get(third.key) == 1 and not world.live_sessions.has(child.key) and world.resident_manager.orca_residents.has(child.key), "Main did not take precedence over a child")
	_expect(world.registry.records[child.key].get("parentAgentId") == "main", "Preemption lost the verified parent")
	if world.resident_manager.orca_residents.has(child.key):
		_expect(world.resident_manager.orca_residents[child.key].position.distance_to(child_position) < 0.1, "Preemption teleported the child")
	var fallback := _session("main:review", "review", "reviewer")
	world.agent_slots.on_live_session(fallback.duplicate(true))
	_expect(world.resident_manager.orca_residents.has(fallback.key) and not world.live_sessions.has(fallback.key), "Full cast did not fall back to a temporary resident")
	third.eventSequence = 2
	third.lastEvent = "turn_completed"
	third.lifecycle = "completed"
	world.agent_slots.on_live_session(third.duplicate(true))
	_expect(world.live_sessions.get(third.key) == 1, "Turn completion released a living session")
	# A per-turn completion (Stop hook or log-inferred) only strolls; the reward walk waits for session_end.
	_expect(world.controllers[1].agent_activity != "completed" and world.cast.waiting_roam.has(1) and not world.agent_slots.live_closing_elapsed.has(third.key), "Turn completion started a reward walk")
	third.eventSequence = 3
	third.lastEvent = "session_end"
	third.lifecycle = "disconnected"
	third.connected = false
	third.connectionStatus = "disconnected"
	world.agent_slots.on_live_session(third.duplicate(true))
	# Closing behavior: a completed session collects its reward before the character is freed.
	_expect(world.live_sessions.get(third.key) == 1 and world.controllers[1].agent_activity == "completed", "Completed end skipped the reward closing")
	for _frame in range(60 * 30):
		if not world.live_sessions.has(third.key):
			break
		await physics_frame
	_expect(not world.live_sessions.has(third.key) and world.actor_keys[1].is_empty(), "Confirmed end did not release a free resident: " + str(world.live_sessions) + " actor=" + str(world.actor_keys[1]))
	_expect(world.agents[1].visible and world.agent_labels[1].text.ends_with("자유 주민"), "Ended character left the map or kept its session label: " + world.agent_labels[1].text)
	var walk = world.agents[1].sprite.sprite_frames
	world.agents[1].sprite.sprite_frames = null
	var fourth := _session("fourth")
	world.agent_slots.on_live_session(fourth.duplicate(true))
	_expect(not world.live_sessions.has(fourth.key), "Missing walking sprite was assigned")
	world.agents[1].sprite.sprite_frames = walk
	var fifth := _session("fifth")
	world.agent_slots.on_live_session(fifth.duplicate(true))
	_expect(world.live_sessions.get(fifth.key) == 1, "Restored sprite did not permit a new session")
	world.agent_slots.on_live_session(third.duplicate(true))
	_expect(not world.live_sessions.has(third.key), "Stale ended session reoccupied a cast slot")
	second.eventSequence = 2
	second.lastEvent = "session_end"
	second.lifecycle = "disconnected"
	second.connected = false
	second.connectionStatus = "disconnected"
	world.agent_slots.on_live_session(second.duplicate(true))
	var workers := [
		{"dispatchId": "orca_parent", "agent": "codex", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "orca_child", "parentDispatchId": "orca_parent", "agent": "codex", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]
	world.agent_slots.on_orca_snapshot([{"id": "assignment_run", "workers": workers}], "connected")
	_expect(world.orca_slots.has("orca:orca_parent") and world.registry.records["orca:orca_parent"].currentActivity == "unknown", "Orca parent was suppressed or activity was inferred")
	_expect(world.registry.records["orca:orca_child"].parentAgentId == "orca_parent" and world.resident_manager.orca_residents.has("orca:orca_child"), "Verified Orca child or full-cast fallback was lost")
	if failures == 0:
		print("CHARACTER ASSIGNMENT PASS: multi-session, role preference, fallback, main priority, reconnect/end, missing sprite, verified Orca parent")
	quit(1 if failures else 0)
