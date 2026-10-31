extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for provider in ["claude", "codex"]:
		for bridge_first in [true, false]:
			if not await _check_case(provider, bridge_first):
				quit(1)
				return
	print("CROSS SOURCE DUPLICATE PASS: Claude/Codex, both arrival orders, independently assigned sessions without verified identity mapping")
	quit(0)


func _check_case(provider: String, bridge_first: bool) -> bool:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(6):
		await physics_frame
	var suffix := "%s_%s" % [provider, "bridge_first" if bridge_first else "orca_first"]
	var bridge_key := "%s:duplicate_%s" % [provider, suffix]
	var orca_key := "orca:ctx_duplicate_%s" % suffix
	var session := {"key": bridge_key, "provider": provider, "sessionId": "duplicate_" + suffix,
		"state": "coding", "currentActivity": "coding", "lifecycle": "running", "connected": true,
		"connectionStatus": "connected", "lastEvent": "tool_started", "lastEventAt": 1730000000000.0,
		"eventSequence": 1}
	var run := {"id": "run_duplicate_" + suffix, "workers": [
		{"dispatchId": "ctx_duplicate_" + suffix, "taskId": "task_duplicate_" + suffix,
			"agent": provider, "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "unknown"}]}
	if bridge_first:
		world.agent_slots.on_live_session(session)
		world.agent_slots.on_orca_snapshot([run], "connected")
	else:
		world.agent_slots.on_orca_snapshot([run], "connected")
		world.agent_slots.on_live_session(session)
	var assigned_key: String = bridge_key if bridge_first else orca_key
	var other_key: String = orca_key if bridge_first else bridge_key
	var assigned_slots: Dictionary = world.live_sessions if bridge_first else world.orca_slots
	var other_slots: Dictionary = world.orca_slots if bridge_first else world.live_sessions
	var valid: bool = world.registry.records.has(bridge_key) and world.registry.records.has(orca_key) \
		and world.registry.records[bridge_key].provider == provider \
		and world.registry.records[orca_key].provider == "orca" \
		and world.registry.records.size() == 2 and world.agents.size() == world.CHARACTER_CAST.size() \
		and assigned_slots.size() == 1 and assigned_slots.has(assigned_key) \
		and other_slots.size() == 1 and other_slots.has(other_key) \
		and world.actor_keys.has(assigned_key) and world.actor_keys.has(other_key) \
		and world.actor_keys.find(assigned_key) != world.actor_keys.find(other_key) \
		and world.actor_keys.count("") == world.agents.size() - 2
	if not valid:
		push_error("CROSS SOURCE DUPLICATE FAIL: %s bridge_first=%s records=%s live=%s orca=%s actors=%s" % [
			provider, bridge_first, world.registry.records.keys(), world.live_sessions, world.orca_slots, world.actor_keys])
	main.queue_free()
	await process_frame
	return valid
