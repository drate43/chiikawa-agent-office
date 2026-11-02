extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	for _frame in range(5):
		await physics_frame
	# Fill every cast slot so the child becomes a resident (docs/CHARACTER_ASSIGNMENT.md: residents only when the cast is full).
	var workers := [{"dispatchId": "ctx_gui_parent", "taskId": "task_main", "agent": "codex", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]
	for n in range(world.agents.size() - 1):
		workers.append({"dispatchId": "ctx_gui_main_%d" % (n + 2), "taskId": "task_main", "agent": "codex", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
	workers.append({"dispatchId": "ctx_gui_child", "parentDispatchId": "ctx_gui_parent", "taskId": "task_child", "agent": "codex", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
	var child_index := workers.size() - 1
	var run := {"id": "run_resident_gui_fixture", "derivedStatus": "running", "tasks": [
		{"id": "task_main", "title": "확인된 주 작업", "status": "dispatched"},
		{"id": "task_child", "title": "확인된 자식 작업", "status": "dispatched"}], "workers": workers}
	world.agent_slots.on_orca_snapshot([run], "connected")
	var child_key := "orca:ctx_gui_child"
	if world.orca_slots.size() != world.agents.size() or not world.resident_manager.orca_residents.has(child_key):
		_fail("Full main Worker cast and one independent resident did not appear")
		return
	var resident = world.resident_manager.orca_residents[child_key]
	resident.stroll_random.seed = 44
	world.camera_director.follow_selected = false
	world.camera.zoom = Vector2.ONE * 1.55
	world.camera.global_position = resident.global_position
	world.camera.force_update_scroll()
	if not await _capture("/private/tmp/chiikawa-resident-slots-world.png"):
		return
	var start_position: Vector2 = resident.position
	var walked := false
	for _frame in range(600):
		await physics_frame
		if resident.position.distance_to(start_position) > 12.0:
			walked = true
			break
	if not walked or resident.position.distance_to(resident.stroll_anchor) > 70.1:
		_fail("Neutral resident did not take a bounded neighborhood walk")
		return
	if not await _capture("/private/tmp/chiikawa-resident-slots-walking.png", 2):
		return
	if not world.input_router.select_actor_at(resident.global_position + Vector2(0, -24)):
		_fail("Resident click did not select its Worker")
		return
	world.monitor_panel.show_agent(child_key)
	if not world.monitor_panel.detail_view.detail.text.contains("부모 Worker: ctx_gui_parent"):
		_fail("Resident detail did not preserve confirmed parent")
		return
	if not await _capture("/private/tmp/chiikawa-resident-slots-detail.png"):
		return
	workers[child_index]["workerState"] = "succeeded"
	workers[child_index]["outcome"] = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.resident_manager.orca_residents.has(child_key) or world.orca_slots.size() != world.agents.size() or world.registry.status(child_key) != "completed":
		_fail("Confirmed child outcome did not remove only the resident")
		return
	world.monitor_panel.hide()
	if not await _capture("/private/tmp/chiikawa-resident-slots-left.png"):
		return
	print("RESIDENT SLOTS GUI PASS: three main workers, separate resident, neighborhood walk, click/detail, confirmed departure")
	quit(0)


func _capture(path: String, settle_frames: int = 12) -> bool:
	root.size = Vector2i(900, 600)
	for _frame in range(settle_frames):
		await process_frame
	var frame: Image
	for _attempt in range(60):
		await process_frame
		frame = root.get_texture().get_image()
		if frame.get_pixel(450, 300).r > 0.1:
			break
	if frame.get_pixel(450, 300).r <= 0.1 or frame.save_png(path) != OK:
		_fail("Could not capture a rendered GUI frame: " + path)
		return false
	return true


func _fail(message: String) -> void:
	push_error("RESIDENT SLOTS GUI FAIL: " + message)
	quit(1)
