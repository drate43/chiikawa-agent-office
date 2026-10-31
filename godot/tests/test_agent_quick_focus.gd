extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for frame in range(8):
		await process_frame
	world.control_panel.resize_ui()
	mode.select(0)
	mode.item_selected.emit(0)
	var workers := []
	for index in range(world.CHARACTER_CAST.size() + 1):
		workers.append({"dispatchId": "ctx_focus_%d" % index, "taskId": "task_focus_%d" % index,
			"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "unknown"})
	var run := {"id": "run_focus", "derivedStatus": "running", "tasks": [], "workers": workers}
	for index in range(world.CHARACTER_CAST.size() + 1):
		run.tasks.append({"id": "task_focus_%d" % index, "title": "Focus task %d" % index, "status": "in_progress"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.input_router.select_agent(0)
	for actor in world.agents:
		actor.move_speed = 0.0
	await process_frame
	var list: ItemList = world.monitor_panel.agent_list
	var key := "orca:ctx_focus_1"
	var row: int = world.monitor_panel.live_list.list_keys.find(key)
	if row < 0 or world.actor_keys[1] != key:
		_fail("Worker list and assigned character identity differ")
		return
	var start: Vector2 = world.camera.global_position
	_click_row(list, row)
	await process_frame
	if world.monitor_panel.selected_key != key or world.selected_agent != 1 or list.get_selected_items() != PackedInt32Array([row]):
		_fail("List click did not select the exact Worker character and row")
		return
	if world.monitor_panel.detail_view.detail.text.find("Worker: ctx_focus_1\nTask: task_focus_1\nRun: run_focus") == -1:
		_fail("List click opened the wrong Worker/Task/Run detail")
		return
	await create_timer(0.15).timeout
	var midpoint: Vector2 = world.camera.global_position
	var target: Vector2 = world.agents[1].global_position
	if midpoint.distance_to(start) < 1.0 or midpoint.distance_to(target) < 1.0:
		_fail("Camera did not move smoothly toward selected character")
		return
	await create_timer(0.45).timeout
	if world.camera.global_position.distance_to(target) > 1.0:
		_fail("Camera did not reach selected character")
		return
	if DisplayServer.get_name() != "headless":
		var screenshot := "/private/tmp/chiikawa-agent-quick-focus-900x600.png"
		if root.get_texture().get_image().save_png(screenshot) != OK:
			_fail("GUI screenshot could not be saved")
			return
		print("QUICK FOCUS screenshot: " + screenshot)
	world.monitor_panel.follow_button.button_pressed = true
	world.agents[1].global_position += Vector2(40, 0)
	await process_frame
	world._process(0.0)
	if world.camera.global_position.distance_to(world.agents[1].global_position) > 1.0:
		_fail("Follow stopped tracking the selected character")
		return
	var before_drag: Vector2 = world.camera.global_position
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_MIDDLE
	press.pressed = true
	press.position = Vector2(440, 450)
	root.push_input(press, true)
	var motion := InputEventMouseMotion.new()
	motion.position = press.position + Vector2(40, 0)
	motion.relative = Vector2(40, 0)
	root.push_input(motion, true)
	press.pressed = false
	root.push_input(press, true)
	await process_frame
	if world.camera_director.follow_selected or world.camera.global_position.distance_to(before_drag) < 1.0:
		_fail("Middle drag did not move camera and stop Follow")
		return
	var zoom_before: float = world.camera.zoom.x
	var wheel := InputEventMouseButton.new()
	wheel.position = Vector2(440, 450)
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	root.push_input(wheel, true)
	await process_frame
	if world.camera.zoom.x <= zoom_before:
		_fail("World wheel zoom stopped working")
		return
	var reset := InputEventKey.new()
	reset.keycode = KEY_0
	reset.pressed = true
	root.push_input(reset, true)
	await process_frame
	if not is_equal_approx(world.camera.zoom.x, 1.0):
		_fail("Zoom reset stopped working")
		return
	var overflow_key := "orca:ctx_focus_8"
	row = world.monitor_panel.live_list.list_keys.find(overflow_key)
	var before_overflow: Vector2 = world.camera.global_position
	_click_row(list, row)
	await create_timer(0.5).timeout
	if world.monitor_panel.selected_key != overflow_key or world.selected_agent != 1 or world.camera.global_position.distance_to(before_overflow) > 1.0:
		_fail("Unassigned Worker was falsely mapped to a character")
		return
	if world.monitor_panel.detail_view.detail.text.find("Worker: ctx_focus_8\nTask: task_focus_8\nRun: run_focus") == -1:
		_fail("Unassigned Worker detail is wrong")
		return
	row = world.monitor_panel.live_list.list_keys.find(key)
	_click_row(list, row)
	await create_timer(0.5).timeout
	world.monitor_panel.follow_button.button_pressed = true
	workers[1].workerState = "succeeded"
	workers[1].outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.agent_slots.release_orca_slot(key)
	world.overview.refresh_monitor()
	if world.actor_keys[1] != "" or world.monitor_panel.selected_key != key or world.camera_director.follow_selected:
		_fail("Completed Worker remained mapped or selection changed to Mock")
		return
	if world.monitor_panel.detail_view.detail.text.find("Worker: ctx_focus_1\nTask: task_focus_1\nRun: run_focus") == -1:
		_fail("Completed Worker detail was lost")
		return
	world.agent_slots.on_orca_snapshot([run], "disconnected")
	row = world.monitor_panel.live_list.list_keys.find("orca:ctx_focus_2")
	list.select(row)
	list.item_selected.emit(row)
	await process_frame
	if world.monitor_panel.selected_key != "orca:ctx_focus_2" or world.registry.status("orca:ctx_focus_2") != "disconnected" or world.actor_keys[2] != "orca:ctx_focus_2":
		_fail("Disconnected Worker lost its confirmed character identity")
		return
	print("QUICK FOCUS PASS: list identity/detail, smooth camera, Follow, drag, zoom/reset, overflow, completion, disconnect")
	quit(0)


func _click_row(list: ItemList, row: int) -> void:
	var item_rect: Rect2 = list.get_item_rect(row)
	list.get_v_scroll_bar().value = item_rect.position.y
	var click := InputEventMouseButton.new()
	click.position = list.global_position + item_rect.position + item_rect.size * 0.5 - Vector2(0, list.get_v_scroll_bar().value)
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	click.pressed = false
	root.push_input(click, true)


func _fail(message: String) -> void:
	push_error("QUICK FOCUS FAIL: " + message)
	quit(1)
