extends SceneTree

var selections := 0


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
	var workers := []
	for index in range(8):
		workers.append({"dispatchId": "ctx_filter_%d" % index, "taskId": "task_filter_%d" % index,
			"agent": "codex", "workerState": "unknown", "dispatchStatus": "dispatched",
			"outcome": "unknown", "activity": "unknown"})
	workers[0].workerState = "running"
	workers[1].workerState = "succeeded"
	workers[1].outcome = "succeeded"
	workers[2].workerState = "failed"
	workers[2].outcome = "failed"
	workers[3].workerState = "blocked"
	workers[3].requiresAction = true
	workers[3].attentionCategories = ["question"]
	workers[5].requiresAction = true
	workers[5].attentionCategories = ["unverifiable"]
	workers[6].workerState = "blocked"
	workers[7].workerState = "running"
	var run := {"id": "run_filter", "derivedStatus": "running", "tasks": [], "workers": workers}
	for index in range(8):
		run.tasks.append({"id": "task_filter_%d" % index, "title": "Quick filter %d" % index, "status": "in_progress"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.registry.mark_disconnected("orca:ctx_filter_7")
	_provider(world, "claude:filter_approval", "waiting", "waiting_approval", "approval")
	_provider(world, "codex:filter_input", "waiting", "waiting_approval", "input_required")
	_provider(world, "codex:filter_unknown", "unknown", "coding", "unknown")
	_provider(world, "codex:filter_running", "running", "unknown", "session_started")
	_provider(world, "codex:filter_unconfirmed", "waiting", "waiting_approval", "unknown")
	world.registry.upsert_mock(0, "coding")
	var panel = world.monitor_panel
	panel.show()
	panel.refresh()
	panel.agent_selected.connect(func(_key: String) -> void: selections += 1)
	if not _expect(panel.live_list.list_keys.size() == 14 and panel.filters.quick_filter_counts == [14, 2, 3], "Mixed fixture counts include unconfirmed/disconnected and Mock states"):
		return
	if not _expect(world.registry.status("orca:ctx_filter_0") == "unknown", "Fixture does not reproduce unknown Activity on a running Worker"):
		return
	panel.show_agent("orca:ctx_filter_1")
	for actor in world.agents:
		actor.move_speed = 0.0
	await create_timer(0.5).timeout
	var camera_before: Vector2 = world.camera.global_position
	var selected_actor: int = world.selected_agent
	await _click_filter(panel, 1)
	if not _expect(panel.live_list.list_keys == ["codex:filter_running", "orca:ctx_filter_0"] and panel.filters.quick_filter_buttons[1].button_pressed, "Running click did not use confirmed lifecycle/Worker state"):
		return
	if not _expect(panel.selected_key == "orca:ctx_filter_1" and panel.agent_list.get_selected_items().is_empty() and panel.detail_view.detail.text.contains("Worker: ctx_filter_1") and selections == 0 and world.selected_agent == selected_actor and world.camera.global_position == camera_before, "Filtering hidden selection reassigned Worker or camera"):
		return
	panel.agent_list.grab_focus()
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _expect(panel.selected_key == "codex:filter_running" and selections == 1 and panel.filters.quick_filter == 1, "Keyboard did not cycle only visible Live rows"):
		return
	_press(KEY_BRACKETLEFT)
	await process_frame
	if not _expect(panel.selected_key == "orca:ctx_filter_0" and panel.filters.quick_filter == 1, "Keyboard lost filtered Worker identity"):
		return
	await create_timer(0.5).timeout
	camera_before = world.camera.global_position
	panel.filters.provider_filter.select(3)
	panel.filters.provider_filter.item_selected.emit(3)
	panel.filters.status_filter.select(7)
	panel.filters.status_filter.item_selected.emit(7)
	panel.filters.orca_run_filter.select(1)
	panel.filters.orca_run_filter.item_selected.emit(1)
	if not _expect(panel.filters.quick_filter_counts == [5, 1, 1] and panel.live_list.list_keys == ["orca:ctx_filter_0"], "Existing Provider/Status/Run filters or intersection counts changed"):
		return
	await _click_filter(panel, 2)
	if not _expect(panel.live_list.list_keys == ["orca:ctx_filter_3"] and panel.selected_key == "orca:ctx_filter_0" and world.camera.global_position == camera_before, "Action filter changed hidden selection or included unverifiable/blocked"):
		return
	workers[7].workerState = "unknown"
	workers[3].requiresAction = false
	workers[3].attentionCategories = []
	workers[3].workerState = "running"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(panel.live_list.list_keys.is_empty() and panel.live_list.empty_state.visible and panel.filters.quick_filter_counts[2] == 0 and panel.selected_key == "orca:ctx_filter_0", "Resolved attention did not update empty state/counts or lost key"):
		return
	await _click_filter(panel, 1)
	if not _expect(panel.live_list.list_keys == ["orca:ctx_filter_0", "orca:ctx_filter_3"] and panel.agent_list.is_selected(0) and panel.agent_list.get_item_text(1).begins_with(panel.live_list.HIGHLIGHT_MARKER), "Returning visible selection or transition star was lost"):
		return
	workers[0].workerState = "succeeded"
	workers[0].outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(panel.live_list.list_keys == ["orca:ctx_filter_3"] and panel.selected_key == "orca:ctx_filter_0" and panel.detail_view.detail.text.contains("결과: succeeded"), "Completion retained Running row or changed selected detail"):
		return
	world.agent_slots.on_orca_snapshot([run], "disconnected")
	if not _expect(panel.live_list.list_keys.is_empty() and panel.live_list.empty_state.visible, "Disconnected Worker remained Running"):
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(panel.live_list.list_keys == ["orca:ctx_filter_3"] and panel.selected_key == "orca:ctx_filter_0", "Reconnect lost filter/identity"):
		return
	panel.filters.status_filter.select(0)
	panel.filters.provider_filter.select(0)
	panel.filters.orca_run_filter.select(0)
	panel.refresh()
	panel.view_mode.select(1)
	panel.refresh()
	_press(KEY_BRACKETRIGHT)
	await process_frame
	if not _expect(panel.history.history_view.visible and panel.selected_key == "orca:ctx_filter_0" and panel.filters.quick_filter == 1, "History changed Live filter/selection"):
		return
	panel.view_mode.select(0)
	panel.refresh()
	panel.agent_list.grab_focus()
	_press(KEY_F1)
	await process_frame
	if not _expect(world.control_panel.controls_help.visible and panel.filters.quick_filter == 1, "F1 help regressed with filter"):
		return
	_press(KEY_F1)
	await process_frame
	_press(KEY_H)
	await process_frame
	if not _expect(world.village_view_mode and not panel.visible, "H did not hide filtered monitor"):
		return
	_press(KEY_H)
	await process_frame
	if not _expect(panel.visible and panel.filters.quick_filter == 1 and panel.selected_key == "orca:ctx_filter_0", "H restore lost filter or selected key"):
		return
	await _click_filter(panel, 0)
	var row: int = panel.live_list.list_keys.find("orca:ctx_filter_0")
	if not _expect(row >= 0 and panel.agent_list.is_selected(row) and panel.agent_list.get_item_text(row).begins_with(panel.live_list.HIGHLIGHT_MARKER), "All did not restore selected completion star"):
		return
	await process_frame
	for button in panel.filters.quick_filter_buttons:
		if not _expect(button.get_global_rect().end.x <= 900 and button.get_global_rect().end.y <= 600, "Quick filter overflows 900x600"):
			return
	if DisplayServer.get_name() != "headless":
		panel.agent_list.ensure_current_is_visible()
		await process_frame
		await RenderingServer.frame_post_draw
		var screenshot := "/private/tmp/chiikawa-agent-quick-filter-900x600.png"
		if not _expect(root.get_texture().get_image().save_png(screenshot) == OK, "GUI screenshot failed"):
			return
		print("QUICK FILTER screenshot: " + screenshot)
	print("QUICK FILTER PASS: mixed fixture, actual counts, button clicks, existing filters, hidden keyed selection, visible keyboard cycle, completion/star, reconnect, empty, History, H/F1, 900x600")
	quit(0)


func _provider(world, key: String, lifecycle: String, activity: String, event: String) -> void:
	world.registry.upsert_live({"key": key, "provider": key.get_slice(":", 0), "sessionId": key,
		"lifecycle": lifecycle, "currentActivity": activity, "lastEvent": event,
		"connectionStatus": "connected", "connected": true, "eventSequence": 1})


func _click_filter(panel, index: int) -> void:
	await process_frame
	var button: Button = panel.filters.quick_filter_buttons[index]
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = point
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		root.push_input(click, true)
		await process_frame
	button.release_focus()


func _press(code: int) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	root.push_input(key, true)


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error("QUICK FILTER FAIL: " + message)
	quit(1)
	return false
