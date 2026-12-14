extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE P3 WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-p3-world-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.settings_path = path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.game_seconds = 90.0
	var materials_before: int = village.materials
	village.tick_game(0.25)
	_check(not village.visitor_node.visible and village.roster.snapshot().residents.any(
		func(resident: Dictionary) -> bool: return resident.character_id == "kurimanju"),
		"resident Kurimanju does not duplicate as a visitor")
	_check(village.materials == materials_before, "visitor does not grant virtual materials")
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	var workers := []
	for index in range(5):
		var worker := {"dispatchId": "d%d" % index, "taskId": "task", "workerState": "ready",
			"outcome": "in_progress", "activity": "coding"}
		if index > 0:
			worker.parentDispatchId = "d0"
		workers.append(worker)
	var run := {"id": "run", "tasks": [{"id": "task", "title": "private"}], "workers": workers}
	village.orca_adapter.on_snapshot([run], "connected")
	village.tick_game(0.25)
	var slots: Dictionary = village.temporary_roles.slots
	_check(slots.size() == 2, "unleased child sessions retain their bounded temporary slots")
	var view: Node = village.temporary_role_view
	_check(view.snapshot().is_empty() and view.walking_actors().is_empty() and view.reserved_destination_ids().is_empty(),
		"with the full roster, live child sessions create no map signs, badges or work point reservations")
	for id in village.content.temporary_role_area.approaches:
		var point: Vector2 = village.path_graph.get_point_position(int(id)) + Vector2.UP * 28
		_click(village, point)
		_check(not village.live_detail_panel.visible and village.selected_session_key.is_empty(),
			"the former sign has no invisible child-session click target")
	for point: Vector2 in [village.armor_hub._job_board.get_center(), village.armor_hub.booth_rect("labor").get_center()]:
		_click(village, point)
		_check(village.venue_panel.visible and village.venue_selector.selected == village.content.residents.size() + 2,
			"the real job board and grass counter both open the labor panel during live work")
		village.venue_panel.hide()
	village.live_sessions_button.pressed.emit()
	_check(village.live_detail_panel.visible and village.live_session_list.item_count == workers.size(),
		"the AI session list still exposes all real workers, including overflow")
	for slot: Dictionary in slots.values():
		var found := false
		for row in village.live_session_list.item_count:
			if village.live_session_list.get_item_metadata(row) != slot.key:
				continue
			found = true
			village.live_session_list.item_selected.emit(row)
			_check(village.selected_session_key == slot.key and village.live_detail_panel.visible
				and "코드 작성 중" in village.live_session_list.get_item_text(row),
				"selecting each child opens the matching active session")
		_check(found, "every assigned child retains an accessible list entry")
	village.orca_adapter.on_snapshot([], "connected")
	village.tick_game(0.25)
	_check(village.temporary_roles.slots.is_empty() and view.snapshot().is_empty()
		and view.reserved_destination_ids().is_empty(), "retired sessions do not leave map artifacts")
	_check(village.materials == materials_before, "real session visual roles do not pay game resources")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak", ".cfg"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE P3 WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)


func _click(village: Node, point: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.position = village.get_viewport().get_canvas_transform() * point
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	village._unhandled_input(click)
	click.pressed = false
	village._unhandled_input(click)
