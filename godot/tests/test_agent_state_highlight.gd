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
	for index in range(4):
		workers.append({"dispatchId": "ctx_highlight_%d" % index, "taskId": "task_highlight_%d" % index,
			"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "unknown"})
	var run := {"id": "run_highlight", "derivedStatus": "running", "tasks": [], "workers": workers}
	for index in range(4):
		run.tasks.append({"id": "task_highlight_%d" % index, "title": "Highlight task %d" % index, "status": "in_progress"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	var panel = world.monitor_panel
	panel.show()
	if not _expect(panel.live_list.list_keys.has("orca:ctx_highlight_3") and panel.live_list.highlight_until.is_empty(), "Initial snapshot highlighted a Worker or lost the overflow row"):
		return
	if not _expect(not panel.agent_list.get_item_text(panel.live_list.list_keys.find("orca:ctx_highlight_3")).begins_with(panel.live_list.HIGHLIGHT_MARKER), "Initial snapshot showed a transition marker"):
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(panel.live_list.highlight_until.is_empty(), "Same-state poll highlighted a Worker"):
		return
	workers[0].activity = "coding"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(panel.live_list.highlight_until.is_empty(), "Unknown activity became a confirmed transition"):
		return
	workers[0].workerState = "running"
	world.agent_slots.on_orca_snapshot([run], "connected")
	var key := "orca:ctx_highlight_0"
	var started_at: int = panel.live_list.highlight_until.get(key, 0)
	if not _expect(started_at > 0 and _highlighted(panel, key), "Observed start did not highlight its keyed row"):
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(panel.live_list.highlight_until[key] == started_at, "Repeated start restarted the highlight"):
		return
	workers[1].requiresAction = true
	workers[1].attentionCategories = ["unverifiable"]
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(not panel.live_list.highlight_until.has("orca:ctx_highlight_1"), "Unverifiable attention highlighted a Worker"):
		return
	workers[1].attentionCategories = ["approval"]
	world.agent_slots.on_orca_snapshot([run], "connected")
	var action_key := "orca:ctx_highlight_1"
	if not _expect(_highlighted(panel, action_key) and panel.live_list.highlight_until.has(action_key), "Confirmed action did not highlight its keyed row"):
		return
	var action_until: int = panel.live_list.highlight_until[action_key]
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(panel.live_list.highlight_until[action_key] == action_until, "Repeated action restarted the highlight"):
		return
	workers[2].workerState = "failed"
	workers[2].outcome = "failed"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(_highlighted(panel, "orca:ctx_highlight_2") and world.registry.status("orca:ctx_highlight_2") == "failed", "Failure did not keep its own status and highlight"):
		return
	workers[3].workerState = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(not panel.live_list.highlight_until.has("orca:ctx_highlight_3") and world.registry.status("orca:ctx_highlight_3") != "completed", "Worker state alone was treated as confirmed success"):
		return
	workers[3].outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	var completed_key := "orca:ctx_highlight_3"
	if not _expect(_highlighted(panel, completed_key) and world.registry.status(completed_key) == "completed", "Confirmed completion did not highlight the overflow row"):
		return
	panel.agent_list.select(panel.live_list.list_keys.find(completed_key))
	panel.agent_list.item_selected.emit(panel.live_list.list_keys.find(completed_key))
	var completed_row: int = panel.live_list.list_keys.find(completed_key)
	if not _expect(panel.selected_key == completed_key and panel.agent_list.is_selected(completed_row) and _highlighted(panel, completed_key) and panel.detail_view.detail.text.find("Worker: ctx_highlight_3") != -1, "Selected row lost its visible transition or detail"):
		return
	panel.view_mode.select(1)
	panel.refresh()
	if not _expect(panel.history.history_view.visible and not panel.live_view.visible and panel.live_list.highlight_until.has(completed_key), "History view lost the Live transition"):
		return
	panel.view_mode.select(0)
	panel.refresh()
	if not _expect(_highlighted(panel, completed_key) and panel.selected_key == completed_key, "Live view lost the selected highlight"):
		return
	var h := InputEventKey.new()
	h.keycode = KEY_H
	h.pressed = true
	root.push_input(h, true)
	await process_frame
	if not _expect(world.village_view_mode and not panel.visible, "H view did not hide the monitor"):
		return
	root.push_input(h, true)
	await process_frame
	if not _expect(not world.village_view_mode and panel.visible and panel.selected_key == completed_key and _highlighted(panel, completed_key), "H view did not restore the selected highlight"):
		return
	if DisplayServer.get_name() != "headless":
		panel.agent_list.ensure_current_is_visible()
		await process_frame
		var screenshot := "/private/tmp/chiikawa-agent-state-highlight-selected-900x600.png"
		if not _expect(root.get_texture().get_image().save_png(screenshot) == OK, "GUI screenshot failed"):
			return
		print("STATE HIGHLIGHT screenshot: " + screenshot)
	# The highlight expires on the wall clock (Time.get_ticks_msec); engine timers run faster under --fixed-fps.
	var expiry_deadline := Time.get_ticks_msec() + 3100
	while Time.get_ticks_msec() < expiry_deadline:
		await process_frame
	completed_row = panel.live_list.list_keys.find(completed_key)
	if not _expect(panel.live_list.highlight_until.is_empty() and not _highlighted(panel, completed_key) \
		and not panel.agent_list.get_item_text(completed_row).begins_with(panel.live_list.HIGHLIGHT_MARKER) \
		and panel.agent_list.is_selected(completed_row), "Selected row did not return to its normal label after about three seconds"):
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _expect(panel.live_list.highlight_until.is_empty(), "Same-state poll restarted an expired highlight"):
		return
	print("STATE HIGHLIGHT PASS: initial/same-state exclusions, start, confirmed action, failure, completion, keying, History, selection, expiry, 900x600")
	quit(0)


func _highlighted(panel, key: String) -> bool:
	var row: int = panel.live_list.list_keys.find(key)
	return row >= 0 and panel.agent_list.get_item_custom_bg_color(row).a > 0.0 \
		and panel.agent_list.get_item_text(row).begins_with(panel.live_list.HIGHLIGHT_MARKER)


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error("STATE HIGHLIGHT FAIL: " + message)
	quit(1)
	return false
