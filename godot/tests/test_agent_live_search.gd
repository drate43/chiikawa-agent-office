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
	world.live_bridge.orca_history_received.disconnect(world.agent_slots.on_orca_history)
	world.registry.records.clear()
	world.agent_slots.orca_workers.clear()
	world.control_panel.resize_ui()
	# Synthetic snapshots only; never publish fixtures to Bridge.
	var workers := []
	for index in range(4):
		workers.append({"dispatchId": "ctx_Search_%d" % index, "taskId": "task_Search_%d" % index,
			"agent": "codex", "workerState": "running", "outcome": "unknown", "activity": "unknown"})
	workers[1].workerState = "blocked"
	workers[1].requiresAction = true
	workers[1].attentionCategories = ["question"]
	workers[2].workerState = "succeeded"
	workers[2].outcome = "succeeded"
	var run := {"id": "run_Search", "derivedStatus": "running", "tasks": [], "workers": workers}
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.registry.upsert_live({"key": "codex:SESSION_ONLY", "provider": "codex", "sessionId": "SESSION_ONLY",
		"providerSessionId": "PROVIDER_ONLY", "taskTitle": "TITLE_ONLY", "currentActivity": "coding",
		"lifecycle": "running", "connectionStatus": "connected", "eventSequence": 1})
	var panel = world.monitor_panel
	panel.show_agent("orca:ctx_Search_0")
	for actor in world.agents:
		actor.move_speed = 0.0
	await create_timer(0.5).timeout
	if not _expect(panel.live_list.list_keys.size() == 6 and panel.filters.search_count.text == "6건", "Blank search changed initial list"):
		return
	for query in ["CTX_sEARCH_1", "task_SEARCH_1", "  tAsK_Search_1  "]:
		_search(panel, query)
		if not _expect(panel.live_list.list_keys == ["orca:ctx_Search_1"] and panel.filters.search_count.text == "1건" and panel.filters.quick_filter_counts == [1, 0, 1], "Observed ID substring/case/count failed: " + query):
			return
	var camera_before: Vector2 = world.camera.global_position
	if not _expect(panel.selected_key == "orca:ctx_Search_0" and panel.agent_list.get_selected_items().is_empty() and panel.detail_view.detail.text.contains("Worker: ctx_Search_0"), "Hidden keyed selection/detail changed"):
		return
	_search(panel, "run_SEARCH")
	panel.filters.quick_filter = 1
	panel.refresh()
	if not _expect(panel.live_list.list_keys == ["orca:ctx_Search_0", "orca:ctx_Search_3"], "Running intersection failed"):
		return
	panel.filters.quick_filter = 2
	panel.refresh()
	if not _expect(panel.live_list.list_keys == ["orca:ctx_Search_1"], "Action needed intersection failed"):
		return
	panel.filters.provider_filter.select(2)
	panel.refresh()
	if not _expect(panel.live_list.list_keys.is_empty(), "Provider intersection failed"):
		return
	panel.filters.provider_filter.select(3)
	panel.filters.status_filter.select(3)
	panel.filters.quick_filter = 0
	panel.refresh()
	if not _expect(panel.live_list.list_keys == ["orca:ctx_Search_2"], "Detailed status intersection failed"):
		return
	panel.filters.status_filter.select(0)
	panel.filters.orca_run_filter.select(1)
	_search(panel, "TASK_SEARCH_1")
	if not _expect(panel.live_list.list_keys == ["orca:ctx_Search_1"] and world.camera.global_position == camera_before, "Run intersection or search moved camera"):
		return
	panel.filters.orca_run_filter.select(0)
	panel.filters.provider_filter.select(0)
	for query in ["SESSION_ONLY", "PROVIDER_ONLY", "TITLE_ONLY", "정보 없음", "null", "codex:"]:
		_search(panel, query)
		if not _expect(panel.live_list.list_keys.is_empty() and panel.live_list.empty_state.visible and panel.filters.search_count.text == "0건", "Invented/missing identity matched: " + query):
			return
	world.registry.records["codex:SESSION_ONLY"].taskProgress.taskId = "observed_provider_task"
	_search(panel, "PROVIDER_TASK")
	if not _expect(panel.live_list.list_keys == ["codex:SESSION_ONLY"], "Observed provider Task did not match"):
		return
	_search(panel, "ctx_Search_3")
	panel.filters.quick_filter = 1
	workers[3].workerState = "succeeded"
	workers[3].outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(panel.live_list.list_keys.is_empty(), "Confirmed completion did not refresh search"):
		return
	_search(panel, "ctx_Search_0")
	world.agent_slots.on_orca_snapshot([run], "disconnected")
	if not _expect(panel.live_list.list_keys.is_empty(), "Disconnected Worker remained Running"):
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(panel.live_list.list_keys == ["orca:ctx_Search_0"], "Reconnect did not refresh search"):
		return
	panel.filters.quick_filter = 0
	panel.set_orca_history({"entries": [{"entityType": "worker", "dispatchId": "ctx_history_only", "runId": "history_run", "eventType": "started"}], "pollingGaps": []})
	_search(panel, "NO_MATCH")
	panel.view_mode.select(1)
	panel.refresh()
	if not _expect(panel.history.history_list.item_count == 1 and not panel.live_view.visible and panel.history.history_view.visible, "Live search affected History"):
		return
	panel.view_mode.select(0)
	panel.show_agent("orca:ctx_Search_1")
	_search(panel, "task_Search_0")
	await process_frame
	await _click(panel.agent_list.get_global_rect().position + Vector2(70, 13))
	await create_timer(0.6).timeout
	if not _expect(panel.selected_key == "orca:ctx_Search_0" and world.selected_agent == world.actor_keys.find("orca:ctx_Search_0") and panel.detail_view.detail.text.contains("Task: task_Search_0") and world.camera.global_position.distance_to(world.agents[world.selected_agent].global_position) < 1.0, "Result click failed detail/Quick Focus"):
		return
	panel.filters.live_search.grab_focus()
	world.camera.zoom = Vector2.ONE * 1.3
	camera_before = world.camera.global_position
	var key_before: String = panel.selected_key
	for code in [KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_H, KEY_0]:
		await _press(code, code if code != KEY_H else 104)
		if not _expect(panel.selected_key == key_before and not world.village_view_mode and panel.visible and world.camera.global_position == camera_before and world.camera.zoom == Vector2.ONE * 1.3 and root.gui_get_focus_owner() == panel.filters.live_search, "Focused typing leaked game shortcut: %s" % code):
			return
	if not _expect(panel.filters.live_search.text.contains("[]h0"), "Keyboard fixture did not type actual searchable characters"):
		return
	await _press(KEY_F1)
	if not _expect(world.control_panel.controls_help.visible, "F1 failed from search focus"):
		return
	await _press(KEY_F1)
	if not _expect(not world.control_panel.controls_help.visible and root.gui_get_focus_owner() == panel.filters.live_search, "F1 failed to restore search focus"):
		return
	_search(panel, "task_Search_1")
	await process_frame
	# Exercise LineEdit's native clear control, including text_changed refresh.
	var search_rect: Rect2 = panel.filters.live_search.get_global_rect()
	await _click(Vector2(search_rect.end.x - 12, search_rect.get_center().y))
	await create_timer(0.25).timeout
	if not _expect(panel.filters.live_search.text.is_empty() and panel.live_list.list_keys.size() == world.registry.records.size() and panel.filters.search_count.text == "%d건" % world.registry.records.size(), "Clear control did not restore results"):
		return
	_search(panel, "task_Search_1")
	await process_frame
	if not _expect(Rect2(Vector2.ZERO, Vector2(root.size)).encloses(panel.filters.search_count.get_global_rect()) and search_rect.size.x > 180, "Search controls overflow 900x600"):
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var path := "/private/tmp/chiikawa-agent-live-search-900x600.png"
		if not _expect(root.get_texture().get_image().save_png(path) == OK, "GUI capture failed"):
			return
		print("LIVE SEARCH GUI capture: " + path)
	print("LIVE SEARCH PASS: synthetic observed IDs, case/substring/trim, clear/count/empty, all filter intersections, hidden keyed detail, completion/reconnect, History isolation, result Quick Focus, focused [ ] H 0 and F1, 900x600")
	quit(0)


func _search(panel, text: String) -> void:
	panel.filters.live_search.text = text
	panel.filters.live_search.text_changed.emit(text)


func _press(code: int, unicode_value: int = 0) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.unicode = unicode_value
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)


func _click(point: Vector2) -> void:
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


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error("LIVE SEARCH FAIL: " + message)
	quit(1)
	return false
