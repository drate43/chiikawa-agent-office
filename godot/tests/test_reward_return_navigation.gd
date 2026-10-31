extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	var worker := {"dispatchId": "reward_return_worker", "taskId": "reward_return_task", "agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "coding"}
	var run := {"id": "reward_return_run", "objective": "fixture", "derivedStatus": "running", "tasks": [{"id": "reward_return_task", "title": "fixture", "status": "dispatched"}], "workers": [worker]}
	world.agent_slots.on_orca_snapshot([run], "connected")
	var key := "orca:reward_return_worker"
	if not world.orca_slots.has(key):
		_fail("Worker was not assigned")
		return
	worker.workerState = "succeeded"
	worker.dispatchStatus = "completed"
	worker.outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	var index: int = world.orca_slots[key]
	var actor = world.agents[index]
	var point = world.controllers[index].action_point
	actor.global_position = point.action_position
	actor._arrive()
	var destination := Vector2.INF
	for _frame in range(180):
		await physics_frame
		if world.agent_slots.reward_return_targets.has(key):
			destination = world.agent_slots.reward_return_targets[key]
			break
	if destination == Vector2.INF or actor.carry_kind != "reward" or actor.route.is_empty():
		_fail("Reward was not carried after the pickup")
		return
	for _frame in range(1800):
		await physics_frame
		if not world.orca_slots.has(key):
			break
	if world.orca_slots.has(key) or actor.global_position.distance_to(destination) >= 24.0 or actor.carry_kind != "":
		_fail("Actor did not walk home, put down the reward, and release the completed session")
		return
	print("REWARD RETURN PASS: confirmed pickup, visible basket, natural home route, release on arrival")
	quit(0)


func _fail(message: String) -> void:
	push_error("REWARD RETURN FAIL: " + message)
	quit(1)
