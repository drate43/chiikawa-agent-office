extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world: Node = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(6):
		await physics_frame
	for cycle in range(20):
		var run_id := "fixture_churn_%d" % cycle
		var workers := []
		var keys := []
		for index in range(3):
			var dispatch_id := "ctx_churn_%d_%d" % [cycle, index]
			keys.append("orca:" + dispatch_id)
			workers.append({"dispatchId": dispatch_id, "taskId": "task_churn_%d" % cycle,
				"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
				"outcome": "in_progress", "activity": "unknown"})
		var run := {"id": run_id, "objective": "fixture only", "derivedStatus": "running",
			"tasks": [{"id": "task_churn_%d" % cycle, "title": "fixture", "status": "dispatched"}],
			"workers": workers}
		world.agent_slots.on_orca_snapshot([run], "connected")
		var assigned_slots: Array = world.orca_slots.values()
		if assigned_slots.size() != 3 or assigned_slots[0] == assigned_slots[1] or assigned_slots[0] == assigned_slots[2] or assigned_slots[1] == assigned_slots[2]:
			_fail("Three slots were not assigned in cycle %d" % cycle)
			return
		var sequence: int = world.registry.records[keys[0]].eventSequence
		for _repeat in range(5):
			world.agent_slots.on_orca_snapshot([run], "connected")
		if world.registry.records[keys[0]].eventSequence != sequence:
			_fail("Duplicate snapshot accumulated events in cycle %d" % cycle)
			return
		world.monitor_panel.show_agent(keys[0])
		world.monitor_panel.agent_list.grab_focus()
		await _press(KEY_G)
		if world.camera_director.group_camera_run_id != run_id or world.camera_director.group_camera_indices().size() != 3:
			_fail("Three-member group missing in cycle %d" % cycle)
			return
		for worker in workers:
			worker["workerState"] = "succeeded"
			worker["dispatchStatus"] = "completed"
			worker["outcome"] = "succeeded"
		world.agent_slots.on_orca_snapshot([run], "connected")
		for key in keys:
			var index: int = world.orca_slots[key]
			var actor: Node = world.agents[index]
			actor.route_index = actor.route.size() - 1
			actor.global_position = world.controllers[index].action_point.action_position
			actor._arrive()
		await create_timer(0.35).timeout
		for _frame in range(180):
			await physics_frame
			if keys.all(func(key: String) -> bool: return world.agent_slots.reward_return_targets.has(key)):
				break
		for key in keys:
			if not world.agent_slots.reward_return_targets.has(key):
				_fail("Completed Worker did not start its return in cycle %d" % cycle)
				return
			var index: int = world.orca_slots[key]
			var actor = world.agents[index]
			actor.global_position = world.agent_slots.reward_return_targets[key]
			actor._arrive()
		world._process(0.1)
		if not world.orca_slots.is_empty() or not world.camera_director.group_camera_run_id.is_empty() or not world.camera_director.companion_indicators.is_empty():
			_fail("Completed slots or group remained in cycle %d" % cycle)
			return
		for key in keys:
			if world.registry.status(key) != "completed":
				_fail("Completion record missing in cycle %d" % cycle)
				return
		for worker in workers:
			worker["workerState"] = "ready"
			worker["dispatchStatus"] = "dispatched"
			worker["outcome"] = "in_progress"
		world.agent_slots.on_orca_snapshot([run], "connected")
		if not world.orca_slots.is_empty() or world.registry.status(keys[0]) != "completed":
			_fail("Stale status resurrected a Worker in cycle %d" % cycle)
			return
	print("ORCA CHURN PASS: 20 fixture Runs, 60 Worker completions, 100 duplicate snapshots, no slot/group residue or terminal reversal")
	quit(0)


func _press(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)
	await process_frame


func _fail(message: String) -> void:
	push_error("ORCA CHURN FAIL: " + message)
	quit(1)
