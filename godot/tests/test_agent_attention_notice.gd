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
	var workers := []
	for index in range(world.CHARACTER_CAST.size() + 1):
		workers.append({"dispatchId": "ctx_attention_%d" % index, "taskId": "task_attention_%d" % index,
			"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "unknown"})
	var run := {"id": "run_attention", "derivedStatus": "running", "tasks": [], "workers": workers}
	for index in range(world.CHARACTER_CAST.size() + 1):
		run.tasks.append({"id": "task_attention_%d" % index, "title": "Attention task %d" % index, "status": "in_progress"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	workers[0].requiresAction = true
	workers[0].attentionCategories = ["unverifiable"]
	workers[1].requiresAction = true
	workers[1].attentionCategories = ["question"]
	workers[2].workerState = "blocked"
	workers[8].requiresAction = true
	workers[8].attentionCategories = ["input_required"]
	world.agent_slots.on_orca_snapshot([run], "connected")
	await process_frame
	if not _expect(world.attention_panel.visible and world.attention_rows.get_child_count() == 2, "Only confirmed question and input notices should appear"):
		return
	if not _expect(world.attention_rows.get_child(0).text.find("ctx_attention_1") != -1 and world.attention_rows.get_child(1).text.find("ctx_attention_8") != -1, "Notice identities are wrong"):
		return
	var first_button = world.attention_rows.get_child(0)
	var first_signature: String = world.overview.attention_signature
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(world.overview.attention_signature == first_signature and world.attention_rows.get_child(0) == first_button, "Repeated snapshot duplicated notices"):
		return
	world.input_router.select_agent(0)
	var start: Vector2 = world.camera.global_position
	_click(first_button)
	# Quick Focus moves to the character's position at selection; Live neutral actors may keep walking to rest.
	var focus_target: Vector2 = world.agents[1].global_position
	await process_frame
	if not _expect(world.monitor_panel.visible and world.monitor_panel.selected_key == "orca:ctx_attention_1" and world.selected_agent == 1, "Assigned notice did not select its Worker"):
		return
	if not _expect(world.monitor_panel.detail_view.detail.text.find("Worker: ctx_attention_1\nTask: task_attention_1\nRun: run_attention") != -1, "Assigned notice opened wrong detail"):
		return
	await create_timer(0.5).timeout
	if not _expect(world.camera.global_position.distance_to(focus_target) < 1.0 and start.distance_to(world.camera.global_position) > 1.0, "Assigned notice did not use Quick Focus"):
		return
	var h := InputEventKey.new()
	h.keycode = KEY_H
	h.pressed = true
	root.push_input(h, true)
	await process_frame
	if not _expect(world.attention_panel.visible and not world.monitor_panel.visible and world.attention_panel.position.x + world.attention_panel.size.x < world.monitor_panel.position.x, "H view notice or 900x600 layout is wrong"):
		return
	var before_unassigned: Vector2 = world.camera.global_position
	_click(world.attention_rows.get_child(1))
	await create_timer(0.5).timeout
	if not _expect(not world.village_view_mode and world.monitor_panel.visible and world.monitor_panel.selected_key == "orca:ctx_attention_8", "Unassigned notice did not open its detail from H view"):
		return
	if not _expect(world.monitor_panel.detail_view.detail.text.find("Worker: ctx_attention_8\nTask: task_attention_8\nRun: run_attention") != -1 and world.camera.global_position.distance_to(before_unassigned) < 1.0, "Unassigned notice moved camera or opened wrong detail"):
		return
	workers[1].attentionCategories = ["approval"]
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(world.attention_rows.get_child(0).text.find("승인") != -1, "Confirmed approval was not shown"):
		return
	workers[1].requiresAction = false
	workers[8].requiresAction = false
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(not world.attention_panel.visible, "Resolved notices remained visible"):
		return
	var live := {"key": "claude:attention", "provider": "claude", "sessionId": "attention", "state": "waiting_approval",
		"currentActivity": "waiting_approval", "lifecycle": "waiting", "connected": true, "connectionStatus": "connected",
		"lastEvent": "approval", "eventSequence": 1}
	world.agent_slots.on_live_session(live)
	if not _expect(world.attention_panel.visible and world.attention_rows.get_child(0).text.find("Claude attention") != -1, "Confirmed Claude approval was not shown"):
		return
	live = live.duplicate(true)
	live.eventSequence = 2
	live.lastEvent = "input_required"
	world.agent_slots.on_live_session(live)
	if not _expect(world.attention_rows.get_child(0).text.find("입력") != -1, "Confirmed provider input was not shown"):
		return
	live = live.duplicate(true)
	live.eventSequence = 3
	live.lastEvent = "tool_started"
	live.currentActivity = "coding"
	live.state = "coding"
	world.agent_slots.on_live_session(live)
	if not _expect(not world.attention_panel.visible, "Resolved provider notice remained visible"):
		return
	var codex := {"key": "codex:attention", "provider": "codex", "sessionId": "attention", "state": "waiting_approval",
		"currentActivity": "waiting_approval", "lifecycle": "waiting", "connected": true, "connectionStatus": "connected",
		"lastEvent": "input_required", "eventSequence": 1}
	world.agent_slots.on_live_session(codex)
	if not _expect(world.attention_panel.visible and world.attention_rows.get_child(0).text.find("Codex attention") != -1, "Confirmed Codex input was not shown"):
		return
	codex = codex.duplicate(true)
	codex.eventSequence = 2
	codex.currentActivity = "coding"
	codex.state = "coding"
	codex.lastEvent = "tool_started"
	world.agent_slots.on_live_session(codex)
	if not _expect(not world.attention_panel.visible, "Resolved Codex notice remained visible"):
		return
	workers[1].requiresAction = true
	workers[1].attentionCategories = ["approval"]
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.agent_slots.on_orca_snapshot([run], "disconnected")
	if not _expect(not world.attention_panel.visible, "Disconnect was treated as approval"):
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.monitor_panel.hide()
	if DisplayServer.get_name() != "headless":
		await process_frame
		var screenshot := "/private/tmp/chiikawa-attention-notice-900x600.png"
		if not _expect(root.get_texture().get_image().save_png(screenshot) == OK, "GUI screenshot failed"):
			return
		print("ATTENTION NOTICE screenshot: " + screenshot)
	print("ATTENTION NOTICE PASS: confirmed question/approval/input, exclusion, dedup, resolution, identity, Quick Focus, H view, 900x600")
	quit(0)


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error("ATTENTION NOTICE FAIL: " + message)
	quit(1)
	return false


func _click(button: Button) -> void:
	var click := InputEventMouseButton.new()
	click.position = button.global_position + button.size * 0.5
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	click.pressed = false
	root.push_input(click, true)
