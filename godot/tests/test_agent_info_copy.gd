extends SceneTree

var original_clipboard := ""
var gui := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	gui = DisplayServer.get_name() != "headless"
	root.size = Vector2i(900, 600)
	if gui:
		original_clipboard = DisplayServer.clipboard_get()
		DisplayServer.window_set_size(root.size)
	var panel = load("res://scripts/agent_monitor_panel.gd").new()
	panel.registry = load("res://scripts/agent_registry.gd").new()
	root.add_child(panel)
	panel.position = Vector2(494, 16)
	panel.size = Vector2(390, 568)
	panel.refresh()
	if not _expect(panel.detail_view.copy_info_button.disabled and panel.detail_view.selected_info_text().is_empty(), "Missing selection enabled copy"):
		return
	# All records in this test are synthetic fixtures, including nonmock providers.
	panel.registry.upsert_live({"key": "orca:ctx_copy_fixture", "provider": "orca",
		"dispatchId": "ctx_copy_fixture", "orcaTaskId": "task_copy_fixture", "runId": "run_copy_fixture",
		"providerSessionId": "DO_NOT_COPY_SESSION", "sessionId": "DO_NOT_MAP_SESSION",
		"orcaWorkerState": "running", "currentActivity": "unknown", "lifecycle": "running",
		"connectionStatus": "connected", "eventSequence": 1, "prompt": "DO_NOT_COPY_PROMPT",
		"token": "DO_NOT_COPY_TOKEN", "log": "DO_NOT_COPY_LOG"})
	panel.show_agent("orca:ctx_copy_fixture")
	var expected := "Provider: orca\nWorker: ctx_copy_fixture\nTask: task_copy_fixture\nRun: run_copy_fixture\nStatus: running\nActivity: unknown\nSource: LIVE"
	if not _expect(panel.detail_view.selected_info_text() == expected and not panel.detail_view.copy_info_button.disabled, "Orca whitelist, unknown Activity or runtime source is wrong"):
		return
	panel.registry.upsert_live({"key": "codex:copy_fixture", "provider": "codex", "sessionId": "DO_NOT_MAP_SESSION",
		"currentActivity": "testing", "lifecycle": "running", "connectionStatus": "connected", "eventSequence": 1})
	panel.show_agent("codex:copy_fixture")
	if not _expect(panel.detail_view.selected_info_text() == "Provider: codex\nStatus: working\nActivity: testing\nSource: LIVE", "Provider session or fallback Task became a Worker/Task/Run ID"):
		return
	panel.registry.records["codex:copy_fixture"].taskProgress.taskId = "known_provider_task"
	if not _expect(panel.detail_view.selected_info_text().contains("Task: known_provider_task"), "Observed provider Task ID missing"):
		return
	panel.registry.upsert_mock(0, "coding")
	panel.show_agent("mock:0")
	if not _expect(panel.detail_view.selected_info_text() == "Provider: mock\nStatus: working\nActivity: coding\nSource: FIXTURE", "Mock fixture source or missing IDs are wrong"):
		return
	panel.show_agent("orca:ctx_copy_fixture")
	panel.history.orca_history = {"entries": [{"entityType": "worker", "dispatchId": "HISTORY_ONLY", "runId": "history_run", "eventType": "started"}], "pollingGaps": []}
	panel.view_mode.select(1)
	panel.refresh()
	if not _expect(panel.detail_view.copy_info_button.disabled and panel.detail_view.selected_info_text().is_empty(), "History enabled Live copy"):
		return
	panel.view_mode.select(0)
	panel.refresh()
	panel.filters.provider_filter.select(1)
	panel.filters.quick_filter = 1
	panel.refresh()
	if not _expect(panel.live_list.list_keys.is_empty() and panel.selected_key == "orca:ctx_copy_fixture" and panel.detail_view.selected_info_text() == expected, "Filtering changed keyed selected detail"):
		return
	panel.filters.provider_filter.select(0)
	panel.filters.quick_filter = 0
	panel.refresh()
	if gui:
		if not _expect(DisplayServer.clipboard_get() == original_clipboard, "Refresh/selection/filter/History updated OS clipboard without a click"):
			return
		await process_frame
		await _click(panel.detail_view.copy_info_button)
		if not _expect(DisplayServer.clipboard_get() == expected and panel.detail_view.copy_feedback.text == "복사했습니다.", "UI mouse click did not update actual OS clipboard/feedback"):
			return
		var rect: Rect2 = panel.detail_view.copy_info_button.get_global_rect()
		if not _expect(Rect2(Vector2.ZERO, Vector2(900, 600)).encloses(rect), "Copy button overflows 900x600"):
			return
		await RenderingServer.frame_post_draw
		var path := "/private/tmp/chiikawa-agent-info-copy-900x600.png"
		if not _expect(root.get_texture().get_image().save_png(path) == OK, "GUI capture failed"):
			return
		print("INFO COPY GUI capture: " + path)
		await create_timer(1.0).timeout
		if not _expect(not panel.detail_view.copy_feedback.text.is_empty(), "Feedback disappeared before 1.5s"):
			return
		await _click(panel.detail_view.copy_info_button)
		await create_timer(0.7).timeout
		if not _expect(not panel.detail_view.copy_feedback.text.is_empty(), "Repeated click did not renew feedback"):
			return
		await create_timer(0.9).timeout
		if not _expect(panel.detail_view.copy_feedback.text.is_empty(), "Feedback did not clear after about 1.5s"):
			return
	panel.selected_key = "missing"
	panel.refresh()
	if not _expect(panel.detail_view.copy_info_button.disabled and panel.detail_view.selected_info_text().is_empty(), "Stale selected key enabled copy"):
		return
	if gui:
		panel.detail_view.on_copy_pressed()
		if not _expect(DisplayServer.clipboard_get() == expected, "Invalid copy changed clipboard"):
			return
		DisplayServer.clipboard_set(original_clipboard)
	print("INFO COPY PASS: synthetic fixtures only; whitelist, missing IDs, no session mapping, unknown Activity, LIVE/FIXTURE runtime labels, History isolation, keyed filters, disabled selection" + (", actual GUI mouse/OS clipboard, 1.5s feedback, renewal, 900x600, clipboard text restored" if gui else "; headless format only"))
	quit(0)


func _click(button: Button) -> void:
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


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	if gui:
		DisplayServer.clipboard_set(original_clipboard)
	push_error("INFO COPY FAIL: " + message)
	quit(1)
	return false
