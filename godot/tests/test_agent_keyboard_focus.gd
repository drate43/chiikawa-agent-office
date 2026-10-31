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
	for _frame in range(8):
		await process_frame
	mode.select(0)
	world.live_mode = 0
	world.live_bridge.orca_snapshot_received.disconnect(world.agent_slots.on_orca_snapshot)
	world.live_bridge.snapshot_received.disconnect(world.agent_slots.on_live_snapshot)
	world.live_bridge.session_update.disconnect(world.agent_slots.on_live_session)
	world.live_bridge.connection_changed.disconnect(world.agent_slots.on_bridge_connection)
	world.registry.records.clear()
	world.agent_slots.orca_workers.clear()
	world.control_panel.resize_ui()
	var panel = world.monitor_panel
	panel.show()
	panel.refresh()
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _expect(panel.selected_key.is_empty(), "Empty list changed selection"):
		return
	var workers := []
	for index in range(world.CHARACTER_CAST.size() + 1):
		workers.append({"dispatchId": "ctx_keyboard_%d" % index, "taskId": "task_keyboard_%d" % index,
			"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "unknown"})
	var run := {"id": "run_keyboard", "derivedStatus": "running", "tasks": [], "workers": workers}
	for index in range(world.CHARACTER_CAST.size() + 1):
		run.tasks.append({"id": "task_keyboard_%d" % index, "title": "Keyboard task %d" % index, "status": "in_progress"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.registry.upsert_mock(9)
	panel.refresh()
	for actor in world.agents:
		actor.move_speed = 0.0
	var key_0 := "orca:ctx_keyboard_0"
	var key_1 := "orca:ctx_keyboard_1"
	var key_3 := "orca:ctx_keyboard_8"
	panel.agent_list.grab_focus()
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _selected(panel, key_0) or world.selected_agent != 0:
		_fail("Next key did not select first observed Worker from empty selection")
		return
	var start: Vector2 = world.camera.global_position
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _selected(panel, key_1) or world.selected_agent != 1 or panel.detail_view.detail.text.find("Worker: ctx_keyboard_1\nTask: task_keyboard_1\nRun: run_keyboard") == -1:
		_fail("Next key lost Worker/Task/Run identity or assigned actor")
		return
	await create_timer(0.15).timeout
	var target: Vector2 = world.agents[1].global_position
	if not _expect(world.camera.global_position.distance_to(start) > 1.0 and world.camera.global_position.distance_to(target) > 1.0, "Keyboard selection did not start the existing camera tween"):
		return
	await create_timer(0.4).timeout
	if not _expect(world.camera.global_position.distance_to(target) < 1.0, "Keyboard camera tween did not reach its actor"):
		return
	workers[1].workerState = "running"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(panel.agent_list.get_item_text(panel.live_list.list_keys.find(key_1)).begins_with(panel.live_list.HIGHLIGHT_MARKER), "Observed transition marker is missing"):
		return
	_press(KEY_BRACKETLEFT)
	await process_frame
	_press(KEY_BRACKETLEFT)
	await process_frame
	if not _expect(_selected(panel, key_3) and panel.detail_view.detail.text.find("Worker: ctx_keyboard_8\nTask: task_keyboard_8\nRun: run_keyboard") != -1, "Previous key did not wrap to the last Worker"):
		return
	var before_unassigned: Vector2 = world.camera.global_position
	await create_timer(0.5).timeout
	if not _expect(world.camera.global_position.distance_to(before_unassigned) < 1.0, "Unassigned Worker moved the camera"):
		return
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _expect(_selected(panel, key_0), "Next key did not wrap to first Worker"):
		return
	workers[1].workerState = "succeeded"
	workers[1].outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.agent_slots.release_orca_slot(key_1)
	panel.show_agent(key_1)
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _expect(_selected(panel, "orca:ctx_keyboard_2") and panel.agent_list.get_item_text(panel.live_list.list_keys.find(key_1)).begins_with(panel.live_list.HIGHLIGHT_MARKER), "Completion changed key navigation or star highlight"):
		return
	world.agent_slots.on_orca_snapshot([run], "disconnected")
	_press(KEY_BRACKETLEFT)
	await process_frame
	if not _expect(_selected(panel, key_1) and panel.detail_view.detail.text.find("연결: disconnected") != -1, "Reconnect state lost selected Worker key"):
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	panel.filters.provider_filter.select(3)
	panel.refresh()
	if not _expect(_selected(panel, key_1), "Filter reorder lost selected Worker key"):
		return
	workers.append({"dispatchId": "ctx_keyboard_01", "taskId": "task_keyboard_01",
		"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
		"outcome": "in_progress", "activity": "unknown"})
	run.tasks.append({"id": "task_keyboard_01", "title": "Inserted task", "status": "in_progress"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(_selected(panel, key_1), "Inserted Worker reordered selection away from its key"):
		return
	_press(KEY_BRACKETLEFT)
	await process_frame
	if not _expect(_selected(panel, "orca:ctx_keyboard_01"), "Previous navigation used a stale row after reorder"):
		return
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _expect(_selected(panel, key_1), "Next navigation did not return to the keyed Worker"):
		return
	panel.filters.status_filter.select(3)
	panel.refresh()
	if not _expect(panel.live_list.list_keys.size() == 1, "Completed filter did not leave one Worker"):
		return
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _expect(_selected(panel, key_1), "Single Worker navigation changed selection"):
		return
	panel.view_mode.select(1)
	panel.refresh()
	_press(KEY_BRACKETLEFT)
	await process_frame
	if not _expect(panel.selected_key == key_1, "History consumed Live navigation"):
		return
	panel.view_mode.select(0)
	panel.filters.status_filter.select(0)
	panel.refresh()
	panel.view_mode.grab_focus()
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _expect(panel.selected_key == key_1, "Conflicting UI focus allowed navigation"):
		return
	panel.view_mode.release_focus()
	var edit := LineEdit.new()
	edit.text = "Editing [text]"
	panel.add_child(edit)
	edit.grab_focus()
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _expect(panel.selected_key == key_1, "Text editing allowed Worker navigation"):
		return
	edit.queue_free()
	await process_frame
	var h := InputEventKey.new()
	h.keycode = KEY_H
	h.pressed = true
	root.push_input(h, true)
	await process_frame
	if not _expect(world.village_view_mode and not panel.visible, "H view regressed"):
		return
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _expect(panel.selected_key == key_1, "Hidden monitor navigated"):
		return
	root.push_input(h, true)
	await process_frame
	if not _expect(not world.village_view_mode and panel.visible, "H restore regressed"):
		return
	if DisplayServer.get_name() != "headless":
		panel.agent_list.ensure_current_is_visible()
		await process_frame
		var screenshot := "/private/tmp/chiikawa-agent-keyboard-focus-900x600.png"
		if not _expect(root.get_texture().get_image().save_png(screenshot) == OK, "GUI screenshot failed"):
			return
		print("KEYBOARD FOCUS screenshot: " + screenshot)
	print("KEYBOARD FOCUS PASS: wrap, detail, tween, unassigned, completion, reconnect, filters, star, History, focus, H, 900x600")
	quit(0)


func _press(code: int) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	root.push_input(key, true)


func _selected(panel, key: String) -> bool:
	var row: int = panel.live_list.list_keys.find(key)
	return row >= 0 and panel.selected_key == key and panel.agent_list.is_selected(row)


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	_fail(message)
	return false


func _fail(message: String) -> void:
	push_error("KEYBOARD FOCUS FAIL: " + message)
	quit(1)
