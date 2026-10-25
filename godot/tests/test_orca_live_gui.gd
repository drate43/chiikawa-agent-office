extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var task_id := OS.get_environment("CHIIKAWA_ORCA_TEST_TASK")
	if task_id.is_empty():
		_fail("CHIIKAWA_ORCA_TEST_TASK is required")
		return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	var key := ""
	var deadline := Time.get_ticks_msec() + 45000
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.25).timeout
		for run in world.orca_runs:
			for worker in run.get("workers", []):
				if worker.get("taskId") == task_id and worker.get("outcome") == "in_progress":
					key = "orca:" + String(worker.get("dispatchId", ""))
		if not key.is_empty() and world.orca_slots.has(key):
			break
	if key.is_empty() or not world.orca_slots.has(key):
		_fail("Actual Orca Worker did not receive a character")
		return
	var index: int = world.orca_slots[key]
	if world.agents.size() != 3 or world.registry.records[key].currentActivity != "unknown" or world.controllers[index].agent_activity != "idle":
		_fail("Orca Worker was duplicated or its activity was inferred")
		return
	if world.agent_badges[index].text.find("작업 중") == -1 or world.registry.records[key].lastEventAt != 0.0:
		_fail("Live Worker bubble or unobserved activity time was incorrect")
		return
	world.input_router.select_agent(index)
	world.monitor_panel.show_agent(key)
	var detail: String = world.monitor_panel.detail_view.detail.text
	if detail.find(String(world.registry.records[key].dispatchId)) == -1 or detail.find(String(world.registry.records[key].orcaTaskId)) == -1 or detail.find(String(world.registry.records[key].runId)) == -1:
		_fail("Live Worker click did not link Worker, Task and Run")
		return
	print("ORCA LIVE OBSERVED: %s status=%s" % [key, world.registry.status(key)])
	root.size = Vector2i(1280, 720)
	world.camera.global_position = world.agents[index].global_position
	await create_timer(0.8).timeout
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var capture := "/private/tmp/chiikawa-task05-live-worker.png"
	if root.get_texture().get_image().save_png(capture) != OK:
		_fail("Live Orca GUI capture failed")
		return
	print("ORCA LIVE START PASS: %s character=%s capture=%s" % [key, world.agents[index].behavior_profile.character_id, capture])
	deadline = Time.get_ticks_msec() + 65000
	while Time.get_ticks_msec() < deadline and world.registry.status(key) != "completed":
		await create_timer(0.25).timeout
	if world.registry.status(key) != "completed":
		_fail("Actual Orca Worker completion was not reflected")
		return
	if world.registry.records[key].orcaOutcome != "succeeded":
		_fail("Worker termination was treated as success without a confirmed outcome")
		return
	deadline = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < deadline and (not world.orca_slots.has(key) or world.controllers[index].behavior_state != "Working" or world.agents[index].task_state != "completed"):
		await create_timer(0.25).timeout
	if not world.orca_slots.has(key) or world.agents[index].reaction_kind != "completed":
		_fail("Confirmed completion did not play the character reaction")
		return
	await create_timer(0.4).timeout
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var completed_capture := "/private/tmp/chiikawa-task05-live-completed.png"
	if root.get_texture().get_image().save_png(completed_capture) != OK:
		_fail("Completion GUI capture failed")
		return
	deadline = Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline and world.orca_slots.has(key):
		await create_timer(0.25).timeout
	if world.orca_slots.has(key) or world.registry.status(key) != "completed" or world.actor_keys[index] != "mock:%d" % index:
		_fail("Completed Worker did not release its actor to Idle while preserving history")
		return
	print("ORCA LIVE COMPLETE PASS: %s status=%s capture=%s" % [key, world.registry.status(key), completed_capture])
	quit(0)


func _fail(message: String) -> void:
	push_error("ORCA LIVE FAIL: " + message)
	quit(1)
