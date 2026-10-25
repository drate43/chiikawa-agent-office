extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var dispatch_id := OS.get_environment("CHIIKAWA_HISTORY_DISPATCH")
	if dispatch_id.is_empty():
		_fail("CHIIKAWA_HISTORY_DISPATCH is required")
		return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	var deadline := Time.get_ticks_msec() + 45000
	var matches := []
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.25).timeout
		matches.clear()
		for event in world.monitor_panel.history.orca_history.get("entries", []):
			if event.get("dispatchId") == dispatch_id:
				matches.append(event)
		if matches.any(func(event: Dictionary) -> bool: return event.get("outcome") == "succeeded"):
			break
	if matches.size() < 2 or not matches.any(func(event: Dictionary) -> bool: return event.get("outcome") == "succeeded"):
		_fail("Actual Worker start/completion history was not restored")
		return
	world.monitor_panel.show()
	world.monitor_panel.view_mode.select(1)
	world.monitor_panel.refresh()
	var list_index := -1
	for index in range(world.monitor_panel.history.history_indices.size()):
		var event: Dictionary = world.monitor_panel.history.orca_history.entries[world.monitor_panel.history.history_indices[index]]
		if event.get("dispatchId") == dispatch_id and event.get("outcome") == "succeeded":
			list_index = index
	if list_index < 0:
		_fail("Actual completed event was missing from History UI")
		return
	world.monitor_panel.history.history_list.select(list_index)
	world.monitor_panel.history.history_list.item_selected.emit(list_index)
	if world.monitor_panel.history.history_detail.text.find(dispatch_id) == -1 or world.monitor_panel.history.history_detail.text.find("결과: succeeded") == -1:
		_fail("Actual Worker result was not shown in History detail")
		return
	root.size = Vector2i(1280, 720)
	await create_timer(0.25).timeout
	RenderingServer.force_draw()
	var capture := "/private/tmp/chiikawa-task08-live-history.png"
	if root.get_texture().get_image().save_png(capture) != OK:
		_fail("Actual History GUI capture failed")
		return
	print("ORCA HISTORY LIVE GUI PASS: ", dispatch_id, " entries=", matches.size(), " capture=", capture)
	quit(0)


func _fail(message: String) -> void:
	push_error("ORCA HISTORY LIVE GUI FAIL: " + message)
	quit(1)
