extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	for _frame in range(6):
		await physics_frame
	root.size = Vector2i(1280, 720)
	var scales := []
	for actor in world.agents:
		scales.append(actor.sprite.scale)
	var entries := []
	for index in range(24):
		entries.append({"entityType": "worker", "runId": "run_history", "taskId": "task_history",
			"dispatchId": "ctx_%02d" % (index % 2), "agent": "codex", "eventType": "state_changed",
			"lifecycle": "running" if index < 23 else "completed", "workerState": "ready" if index < 23 else "succeeded",
			"outcome": "in_progress" if index < 23 else "succeeded", "observedAt": null,
			"receivedAt": "2026-10-24T01:00:%02dZ" % index,
			"lastReceivedAt": "2026-10-24T01:00:%02dZ" % index, "source": "orca"})
	world.agent_slots.on_orca_history({"entries": entries, "pollingGaps": []})
	world.monitor_panel.show()
	world.monitor_panel.view_mode.select(1)
	world.monitor_panel.refresh()
	world.monitor_panel.history.history_list.select(23)
	world.monitor_panel.history.history_list.item_selected.emit(23)
	if world.monitor_panel.history.history_detail.text.find("결과: succeeded") == -1 or not world.monitor_panel.history.next_button.disabled:
		_fail("Scrolled History selection is wrong")
		return
	for index in range(world.agents.size()):
		if world.agents[index].sprite.scale != scales[index]:
			_fail("History view changed character scale")
			return
	await create_timer(0.3).timeout
	await process_frame
	RenderingServer.force_draw()
	var capture := "/private/tmp/chiikawa-task08-history-gui.png"
	if root.get_texture().get_image().save_png(capture) != OK:
		_fail("History GUI capture failed")
		return
	print("ORCA HISTORY GUI PASS: 24 scrollable events, last selection, unchanged character scales, capture=" + capture)
	quit(0)


func _fail(message: String) -> void:
	push_error("ORCA HISTORY GUI FAIL: " + message)
	quit(1)
