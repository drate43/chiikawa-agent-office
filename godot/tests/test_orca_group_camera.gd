extends SceneTree

var world
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(8):
		await process_frame
	world.live_mode = 0
	world.live_bridge.orca_snapshot_received.disconnect(world.agent_slots.on_orca_snapshot)
	world.live_bridge.snapshot_received.disconnect(world.agent_slots.on_live_snapshot)
	world.live_bridge.session_update.disconnect(world.agent_slots.on_live_session)
	world.live_bridge.connection_changed.disconnect(world.agent_slots.on_bridge_connection)
	world.registry.records.clear()
	world.agent_slots.orca_workers.clear()
	world.social_director.social_cooldown = 10000.0
	world.mock_demo.scenario_remaining = -1.0
	var workers := []
	for index in range(4):
		workers.append({"dispatchId": "group_%d" % index, "taskId": "task_%d" % index,
			"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "unknown"})
	var run := {"id": "observed_run", "derivedStatus": "running", "tasks": [], "workers": workers}
	var initial_run: Dictionary = run.duplicate(true)
	initial_run.workers = workers.slice(0, 3)
	world.agent_slots.on_orca_snapshot([initial_run], "connected")
	# Independent Live sessions occupy the remaining cast; only the three Orca actors belong to this camera scenario.
	for index in range(3, world.CHARACTER_CAST.size()):
		world.agent_slots.on_live_session({"key": "claude:camera_filler_%d" % index, "provider": "claude", "sessionId": "camera_filler_%d" % index, "state": "unknown", "currentActivity": "unknown", "lifecycle": "running", "connected": true, "connectionStatus": "connected", "lastEvent": "session_started", "eventSequence": 1})
	world.agent_slots.on_orca_snapshot([run], "connected")

	for actor in world.agents:
		actor.move_speed = 0.0
	for index in range(3):
		world.controllers[index].clear_assignment()
		world.agents[index].move_speed = 0.0
		world.agents[index].global_position = Vector2(700 + index * 70, 600 + index * 20)
	world.monitor_panel.show_agent("orca:group_0")
	world.selected_agent = 0
	world.camera.global_position = world.agents[0].global_position
	world.camera.zoom = Vector2.ONE * 1.2
	world.camera_director.follow_selected = true
	world.monitor_panel.follow_button.set_pressed_no_signal(true)
	var before: Vector2 = world.camera.global_position
	var positions := _positions()
	world.monitor_panel.agent_list.grab_focus()
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_run_id == "observed_run" and world.camera_director.group_camera_indices().size() == 3, "G did not frame three actually assigned unknown-activity Workers")
	_expect(not world.camera_director.follow_selected and not world.monitor_panel.follow_button.button_pressed, "Group fought Follow")
	_expect(_positions() == positions, "Group teleported actors")
	_check_bounds([0, 1, 2])
	world.agents[2].global_position += Vector2(70, 45)
	await process_frame
	_check_bounds([0, 1, 2])
	_expect(world.camera.global_position != before, "Moving actor did not update framing")
	await _press(KEY_H)
	_expect(world.village_view_mode and world.camera_director.group_camera_run_id == "observed_run", "H exited group")
	_check_bounds([0, 1, 2])
	await _press(KEY_H)
	await _press(KEY_F1)
	for _frame in range(4):
		await process_frame
	_expect(world.control_panel.controls_help.visible and world.camera_director.group_camera_run_id == "observed_run", "F1 lost group")
	_expect(world.control_panel.controls_help.position.y >= 0 and world.control_panel.controls_help.get_rect().end.y <= 600 and world.control_panel.controls_help.get_rect().end.x <= 900, "F1 guide overflows 900x600")
	_expect(String(world.control_panel.controls_help.find_child("Guide", true, false).text).contains("G  "), "Guide omits G")
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_run_id == "observed_run", "G changed mode while help was open")
	await _press(KEY_F1)
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_run_id.is_empty() and world.camera_director.follow_selected and world.monitor_panel.follow_button.button_pressed, "G did not restore Follow")
	_expect(world.camera.global_position.is_equal_approx(before) and world.camera.zoom.is_equal_approx(Vector2.ONE * 1.2), "G did not restore camera")
	world.camera_director.follow_selected = false
	world.monitor_panel.follow_button.set_pressed_no_signal(false)
	world.camera.global_position = Vector2(321, 456)
	await _press(KEY_G)
	await _press(KEY_G)
	_expect(world.camera.global_position.is_equal_approx(Vector2(321, 456)) and not world.camera_director.follow_selected, "Non-Follow camera was not restored")
	# Different observed runs never join the selected Run.
	world.registry.records["orca:group_2"].runId = "separate_run"
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_indices() == [0, 1], "Separate Run entered group")
	_check_bounds([0, 1])
	world.agents[1].global_position = Vector2(2300, 1600)
	await process_frame
	_expect(is_equal_approx(world.camera.zoom.x, 0.8) and not world.camera_director.group_camera_fits and world.status_label.text.contains("담을 수 없"), "Impossible framing exceeded zoom bounds or omitted report")
	await _press(KEY_G)
	world.agents[1].global_position = Vector2(770, 620)
	# Text and selector focus, History and missing run must not infer membership.
	var edit := LineEdit.new()
	world.monitor_panel.add_child(edit)
	edit.grab_focus()
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_run_id.is_empty(), "Text input enabled group")
	edit.release_focus()
	edit.queue_free()
	world.monitor_panel.view_mode.grab_focus()
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_run_id.is_empty(), "Selector focus enabled group")
	world.monitor_panel.view_mode.release_focus()
	world.monitor_panel.view_mode.select(1)
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_run_id.is_empty(), "History enabled group")
	world.monitor_panel.view_mode.select(0)
	world.registry.records["orca:group_0"].runId = ""
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_run_id.is_empty(), "Missing runId was inferred")
	world.registry.records["orca:group_0"].runId = "observed_run"
	world.monitor_panel.show_agent("orca:group_3")
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_run_id.is_empty() and not world.orca_slots.has("orca:group_3"), "Excess unassigned Worker enabled group")
	world.monitor_panel.show_agent("orca:group_2")
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_run_id.is_empty(), "Single assigned Run enabled group")
	world.monitor_panel.show_agent("orca:group_0")
	await _press(KEY_G)
	await _press(KEY_0)
	_expect(world.camera_director.group_camera_run_id.is_empty() and world.camera.zoom == Vector2.ONE, "0 did not reset zoom and exit automatic framing")
	await _press(KEY_G)
	var drag_start: Vector2 = world.camera.global_position
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_MIDDLE
	mouse.position = Vector2(420, 560)
	mouse.pressed = true
	root.push_input(mouse, true)
	var motion := InputEventMouseMotion.new()
	motion.position = mouse.position + Vector2(40, 0)
	motion.relative = Vector2(40, 0)
	root.push_input(motion, true)
	mouse.pressed = false
	root.push_input(mouse, true)
	await process_frame
	_expect(world.camera_director.group_camera_run_id.is_empty() and not world.camera_director.follow_selected and world.camera.global_position != drag_start, "Drag failed to exit group and move camera")
	await _press(KEY_G)
	world.monitor_panel.agent_list.grab_focus()
	await _press(KEY_BRACKETRIGHT)
	_expect(world.camera_director.group_camera_run_id.is_empty() and world.monitor_panel.selected_key == "orca:group_1", "Keyboard Quick Focus did not exit group")
	await create_timer(0.5).timeout
	_expect(world.camera.global_position.distance_to(world.agents[1].global_position) < 1.0, "Keyboard Quick Focus camera regressed")
	await _press(KEY_G)
	world.monitor_panel.agent_selected.emit("orca:group_0")
	_expect(world.camera_director.group_camera_run_id.is_empty(), "List Quick Focus did not exit group")
	world.monitor_panel.show_agent("orca:group_0")
	await _press(KEY_G)
	world.input_router.select_agent(2)
	_expect(world.camera_director.group_camera_run_id.is_empty(), "Actor selection did not exit group")
	# Completion keeps assigned actors through the reward, release removes them.
	world.monitor_panel.show_agent("orca:group_0")
	world.registry.records["orca:group_2"].runId = "observed_run"
	await _press(KEY_G)
	workers[1].workerState = "succeeded"
	workers[1].outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	await process_frame
	_expect(world.camera_director.group_camera_indices().size() == 3 and world.registry.status("orca:group_1") == "completed", "Completion lost its still-assigned actor")
	world.agent_slots.release_orca_slot("orca:group_1")
	await process_frame
	_expect(world.camera_director.group_camera_run_id == "observed_run" and world.camera_director.group_camera_indices() == [0, 2], "Release did not reduce group to two actual assignments")
	world.agent_slots.release_orca_slot("orca:group_2")
	await process_frame
	_expect(world.camera_director.group_camera_run_id.is_empty(), "One remaining assignment did not end group")
	world.agent_slots.release_orca_slot("orca:group_0")
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_run_id.is_empty(), "Zero assignments enabled group")
	if not failures.is_empty():
		for message in failures:
			push_error("GROUP CAMERA FAIL: " + message)
		quit(1)
		return
	print("GROUP CAMERA PASS: 2/3 assigned, observed Run isolation, missing/unknown/history/unassigned, movement, bounds/zoom limit, completion/release, camera/Follow restore, drag, Quick Focus, H/0/F1/keyboard and 900x600 guide")
	quit(0)


func _positions() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for actor in world.agents:
		result.append(actor.global_position)
	return result


func _check_bounds(indices: Array) -> void:
	world.camera.force_update_scroll()
	var transform: Transform2D = root.get_canvas_transform()
	var viewport := Rect2(Vector2.ZERO, Vector2(root.size))
	for index in indices:
		var feet: Vector2 = world.agents[index].global_position
		_expect(viewport.has_point(transform * (feet + Vector2(-48, -100))) and viewport.has_point(transform * (feet + Vector2(48, 24))), "Actor sprite outside screen bounds")
		if world.monitor_panel.visible:
			_expect((transform * (feet + Vector2(48, 24))).x < world.monitor_panel.position.x, "Actor hidden beneath monitor")
	_expect(world.camera.zoom.x >= 0.8 and world.camera.zoom.x <= 1.55, "Zoom outside existing bounds")


func _press(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
