extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "user://reward_map_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	for _frame in range(6):
		await physics_frame
	var workers := []
	for index in range(3):
		workers.append({"dispatchId": "ctx_reward_%d" % index, "taskId": "task_reward", "agent": "codex",
			"workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "coding"})
	var run := {"id": "run_reward", "objective": "fixture", "derivedStatus": "running",
		"tasks": [{"id": "task_reward", "title": "fixture", "status": "dispatched"}], "workers": workers}
	world.agent_slots.on_orca_snapshot([run], "connected")
	for index in range(3):
		if not world.orca_slots.has("orca:ctx_reward_%d" % index):
			_fail("Worker was not assigned")
			return
	workers[0].workerState = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.registry.status("orca:ctx_reward_0") == "completed" or world.agent_slots.orca_completion_elapsed.has("orca:ctx_reward_0"):
		_fail("Worker state alone triggered a reward")
		return
	workers[0].outcome = "succeeded"
	workers[0].dispatchStatus = "completed"
	workers[1].workerState = "failed"
	workers[1].outcome = "failed"
	workers[2].workerState = "stopped"
	workers[2].outcome = "stopped"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.agent_slots.orca_completion_elapsed.size() != 3 or world.registry.status("orca:ctx_reward_0") != "completed":
		_fail("Terminal outcomes were not tracked for slot release")
		return
	for index in [1, 2]:
		var controller = world.controllers[index]
		if world.agents[index].task_state == "completed" or controller.action_point != null:
			_fail("Unsuccessful Worker received a pickup")
			return
	var controller = world.controllers[0]
	var actor = world.agents[0]
	var point = controller.action_point
	if point == null or controller.zone_name != "central" or point.animation_state == "reward_pickup":
		_fail("Confirmed success did not navigate to the central reward point")
		return
	actor.route_index = maxi(0, actor.route.size() - 1)
	actor.global_position = point.action_position
	actor._arrive()
	await create_timer(0.35).timeout
	if controller.behavior_state != "Working" or controller.current_action_type != "receive_reward" or point.animation_state != "reward_pickup" or actor.reaction_kind != "completed":
		_fail("Central pickup and character reaction did not begin")
		return
	await create_timer(0.25).timeout
	var phase: float = point.motion_phase
	var tween = point.work_tween
	world.agent_slots.on_orca_snapshot([run], "connected")
	if point.work_tween != tween or point.motion_phase < phase or world.agent_slots.orca_completion_elapsed["orca:ctx_reward_0"] < 0.25:
		_fail("Duplicate completed snapshot replayed the pickup")
		return
	await create_timer(0.9).timeout
	if not world.agent_slots.reward_return_targets.has("orca:ctx_reward_0") or actor.carry_kind != "reward" or actor.route.is_empty():
		_fail("Pickup did not start a carried reward return after the one-shot animation")
		return
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(900, 600)
		world.camera_director.follow_selected = false
		world.camera.zoom = Vector2.ONE * 1.4
		world.camera.global_position = actor.global_position
		world.camera.force_update_scroll()
		for _frame in range(4):
			await process_frame
		root.get_texture().get_image().save_png("/private/tmp/chiikawa-reward-return.png")
	actor.global_position = world.agent_slots.reward_return_targets["orca:ctx_reward_0"]
	actor._arrive()
	world._process(0.1)
	if world.orca_slots.has("orca:ctx_reward_0") or world.registry.status("orca:ctx_reward_0") != "completed" or world.actor_keys[0] != "" or not actor.visible:
		_fail("Completed Worker did not release its slot while retaining completion UI")
		return
	workers.append({"dispatchId": "ctx_reward_abandoned", "taskId": "task_reward", "agent": "codex",
		"workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "coding"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not world.orca_slots.has("orca:ctx_reward_abandoned"):
		_fail("Abandoned fixture Worker was not assigned")
		return
	var abandoned_index: int = world.orca_slots["orca:ctx_reward_abandoned"]
	workers[3].workerState = "abandoned"
	workers[3].outcome = "abandoned"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.registry.status("orca:ctx_reward_abandoned") != "interrupted" or world.agents[abandoned_index].task_state == "completed" or world.controllers[abandoned_index].action_point != null:
		_fail("Abandoned Worker received a pickup")
		return
	world._process(3.0)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	controller.dwell_remaining = 0.0
	world.cast.assign_agent_state(0, "completed")
	point = controller.action_point
	actor.route_index = maxi(0, actor.route.size() - 1)
	actor.global_position = point.action_position
	actor._arrive()
	await create_timer(0.35).timeout
	if point.animation_state != "reward_pickup":
		_fail("Explicit Mock completion did not play the pickup")
		return
	controller.dwell_remaining = 0.0
	world.cast.assign_agent_state(0, "idle")
	if point.animation_state == "reward_pickup" or actor.reaction_kind == "completed":
		_fail("Idle transition did not stop the pickup")
		return
	print("REWARD LOOP PASS: confirmed Worker/Mock pickup, one-shot prop motion, duplicate guard, failed/stopped/abandoned/unknown exclusion, slot release")
	quit(0)


func _fail(message: String) -> void:
	push_error("REWARD LOOP FAIL: " + message)
	quit(1)
