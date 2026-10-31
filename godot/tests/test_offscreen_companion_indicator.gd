extends SceneTree

var world
var failures: Array[String] = []
var run: Dictionary


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://offscreen_fixture_%d.cfg" % OS.get_process_id()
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
	world.map_switcher.set_map_comparison(false)
	world.set_process(false)
	world.registry.records.clear()
	world.agent_slots.orca_workers.clear()
	world.social_director.social_cooldown = 10000.0
	# Same snapshot shape/path as test_orca_group_camera; never published to Bridge.
	var workers := []
	for index in range(4):
		workers.append({"dispatchId": "edge_%d" % index, "taskId": "edge_task_%d" % index,
			"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "unknown"})
	run = {"id": "observed_edge_run", "tasks": [], "workers": workers}
	var initial_run: Dictionary = run.duplicate(true)
	initial_run.workers = workers.slice(0, 3)
	world.agent_slots.on_orca_snapshot([initial_run], "connected")
	# Independent Live sessions occupy the remaining cast; only the three Orca actors belong to this camera scenario.
	for index in range(3, world.CHARACTER_CAST.size()):
		world.agent_slots.on_live_session({"key": "claude:camera_filler_%d" % index, "provider": "claude", "sessionId": "camera_filler_%d" % index, "state": "unknown", "currentActivity": "unknown", "lifecycle": "running", "connected": true, "connectionStatus": "connected", "lastEvent": "session_started", "eventSequence": 1})
	world.agent_slots.on_orca_snapshot([run], "connected")

	world.registry.records["orca:edge_2"].runId = "other_run"
	for index in range(3):
		world.controllers[index].clear_assignment()
		world.agents[index].set_physics_process(false)
		world.agents[index].route.clear()
		world.agents[index].task_state = "idle"
	# The group camera centers the pair in the unobscured area, so a symmetric pair is either both
	# inside or both outside. Near the east world limit the Camera2D clamp leaves exactly one outside.
	world.agents[0].global_position = Vector2(1600, 600)
	world.agents[1].global_position = Vector2(2500, 600)
	world.agents[2].global_position = Vector2(1500, 600)
	world.monitor_panel.show_agent("orca:edge_0")
	await _press(KEY_G)
	# At the east world limit, the camera places the group center beneath the side panels.
	# Keep the camera clamped and place the visible fixture in the actual clear viewport area.
	world.camera.force_update_scroll()
	var clear_screen: Rect2 = world.camera_director.group_world_screen_rect()
	var camera_inverse: Transform2D = root.get_canvas_transform().affine_inverse()
	world.agents[0].global_position = camera_inverse * clear_screen.get_center() + Vector2(0, 48)
	world.camera_director.update_companion_indicators()
	_expect(world.camera_director.group_camera_indices() == [0, 1] and not world.camera_director.group_camera_fits and is_equal_approx(world.camera.zoom.x, 0.8), "Fixture did not naturally hit minimum group zoom")
	var visible_actor0_point: Vector2 = root.get_canvas_transform() * (world.agents[0].global_position + Vector2(0, -48))
	_expect(clear_screen.grow(-10.0).has_point(visible_actor0_point), "Onscreen fixture landed outside the unobscured viewport: clear=%s projected=%s" % [clear_screen, visible_actor0_point])
	_expect(_visible("orca:edge_1") and not _visible("orca:edge_0"), "Natural offscreen/onscreen pair was not distinguished: camera=%s zoom=%s indicators=%s viewport=%s projected=%s,%s limits=%s clear=%s" % [world.camera.global_position, world.camera.zoom, world.camera_director.companion_indicators, root.size, root.get_canvas_transform() * world.agents[0].global_position, root.get_canvas_transform() * world.agents[1].global_position, Vector2(world.camera.limit_right, world.camera.limit_bottom), clear_screen])
	_expect(not world.camera_director.companion_indicators.has("orca:edge_2") and not world.camera_director.companion_indicators.has("orca:edge_3"), "Other Run or unassigned worker received indicator")
	var label: Label = world.camera_director.companion_indicators["orca:edge_1"]
	_expect(label.text.contains(world.agents[1].behavior_profile.display_name) and label.text.contains("→"), "Indicator omitted actual character name/right direction")
	_expect(label.mouse_filter == Control.MOUSE_FILTER_IGNORE and label.get_parent() == main.get_node("CanvasLayer"), "Indicator interferes with input or follows world canvas")
	_check_bounds()
	var original_label_position: Vector2 = label.position
	world.camera.zoom = Vector2.ONE * 1.2
	world.camera.position.y = 800
	world.camera_director.update_companion_indicators()
	_expect(label.position != original_label_position, "Projection ignored camera zoom/position")
	_check_bounds()
	# Actor returns fully inside; leave the camera fixed to isolate movement/hysteresis.
	world.camera.force_update_scroll()
	var inverse: Transform2D = root.get_canvas_transform().affine_inverse()
	var screen: Rect2 = world.camera_director.group_world_screen_rect()
	world.agents[1].global_position = inverse * screen.get_center() + Vector2(0, 48)
	world.camera_director.update_companion_indicators()
	_expect(not label.visible, "Returning actor retained its indicator")
	world.agents[1].global_position = inverse * Vector2(screen.end.x + 3, screen.get_center().y) + Vector2(0, 48)
	world.camera_director.update_companion_indicators()
	_expect(not label.visible, "Small boundary motion caused flicker")
	world.agents[1].global_position = inverse * Vector2(screen.end.x + 8, screen.get_center().y) + Vector2(0, 48)
	world.camera_director.update_companion_indicators()
	_expect(label.visible, "Actor outside hysteresis threshold remained hidden")
	world.agents[1].global_position = inverse * Vector2(screen.end.x - 3, screen.get_center().y) + Vector2(0, 48)
	world.camera_director.update_companion_indicators()
	_expect(label.visible, "Visible indicator flickered just inside boundary")
	# Two offscreen peers along the same edge must remain separate.
	world.agents[0].global_position = world.agents[1].global_position + Vector2(1000, 0)
	world.agents[1].global_position += Vector2(1000, 0)
	world.camera_director.update_companion_indicators()
	_expect(_visible("orca:edge_0") and _visible("orca:edge_1"), "Overlap fixture did not display both peers")
	_expect(not world.camera_director.companion_indicators["orca:edge_0"].get_rect().intersects(label.get_rect()), "Same-edge indicators overlap")
	_check_bounds()
	world.registry.records["orca:edge_1"].runId = "other_run"
	world.camera_director.update_companion_indicators()
	_expect(not world.camera_director.companion_indicators.has("orca:edge_1"), "Run change retained stale indicator")
	world.registry.records["orca:edge_1"].runId = "observed_edge_run"
	world.actor_keys[1] = "mock:1"
	world.camera_director.update_companion_indicators()
	_expect(not world.camera_director.companion_indicators.has("orca:edge_1"), "Mismatched actor assignment retained indicator")
	world.actor_keys[1] = "orca:edge_1"
	world.camera_director.update_companion_indicators()
	# History clears synchronously, even with processing disabled.
	world.monitor_panel.view_mode.select(1)
	world.monitor_panel.view_mode.item_selected.emit(1)
	_expect(world.camera_director.companion_indicators.is_empty(), "History retained live indicators")
	world.monitor_panel.view_mode.select(0)
	world.monitor_panel.view_mode.item_selected.emit(0)
	_expect(_visible("orca:edge_1"), "Live return did not restore eligible indicator")
	world.agent_slots.release_orca_slot("orca:edge_1")
	_expect(not world.camera_director.companion_indicators.has("orca:edge_1"), "Release did not remove indicator immediately")
	world.camera_director.exit_group_camera(true)
	_expect(world.camera_director.companion_indicators.is_empty(), "Group exit retained indicators")
	# Reassign through snapshot, then exercise real existing social pair focus.
	world.agent_slots.on_orca_snapshot([run], "connected")
	for index in range(3):
		world.controllers[index].clear_assignment()
		world.agents[index].route.clear()
		world.agents[index].task_state = "idle"
		world.agents[index].global_position = Vector2(700 + index * 100, 600)
	world.agents[2].global_position = Vector2(1500, 600)
	world.monitor_panel.show_agent("orca:edge_0")
	await _press(KEY_G)
	var positions := _positions()
	world.social_director.social_cooldown = 0.0
	world.social_director.start_social([0, 1], "observed_edge_run")
	_expect(world.camera_director.social_focus_remaining > 0.0, "Existing social focus did not start")
	for _step in range(20):
		world.camera_director.update_group_camera(0.05)
		world.camera_director.update_companion_indicators()
	_expect(_visible("orca:edge_2"), "Social pair focus lost offscreen third peer")
	_expect(_positions() == positions and world.registry.records["orca:edge_0"].currentActivity == "unknown", "Indicators changed actor motion or observed activity")
	_check_bounds()
	await _press(KEY_H)
	world.camera_director.update_group_camera(0.05)
	world.camera_director.update_companion_indicators()
	_expect(world.village_view_mode and not world.camera_director.group_camera_run_id.is_empty(), "H view lost group behavior")
	_check_bounds()
	await _press(KEY_H)
	world.camera_director.update_companion_indicators()
	_check_bounds()
	for _step in range(40):
		world.camera_director.update_group_camera(0.05)
		world.camera_director.update_companion_indicators()
	_expect(world.camera_director.social_focus_remaining == 0.0 and not world.camera_director.social_focus_returning, "Indicator updates interfered with social focus return")
	world.agents[2].global_position = Vector2(1550, 850)
	world._process(0.0)
	_expect(_visible("orca:edge_2"), "Normal frame processing did not update moved offscreen peer")
	_check_bounds()
	# Terminal snapshot removes an indicator while the reward actor remains assigned.
	run.workers[2].workerState = "succeeded"
	run.workers[2].outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	_expect(world.orca_slots.has("orca:edge_2") and not world.camera_director.companion_indicators.has("orca:edge_2"), "Completed reward actor retained indicator")
	world.camera_director.exit_group_camera(false)
	_expect(world.camera_director.companion_indicators.is_empty(), "Final exit leaked indicators")
	if not failures.is_empty():
		for message in failures:
			push_error("COMPANION INDICATOR FAIL: " + message)
		quit(1)
		return
	print("COMPANION INDICATOR PASS: snapshot min-zoom pair, projection/motion/hysteresis, names/directions, separation, Run/unassigned/History/completion/release/exit, social focus, H view and 900x600 safe bounds")
	quit(0)


func _check_bounds() -> void:
	var screen: Rect2 = world.camera_director.group_world_screen_rect()
	for indicator in world.camera_director.companion_indicators.values():
		if not indicator.visible:
			continue
		var rect: Rect2 = indicator.get_rect()
		_expect(screen.encloses(rect) and Rect2(Vector2.ZERO, Vector2(900, 600)).encloses(rect), "Indicator escaped unobscured 900x600 viewport")
		for panel in [world.monitor_panel, world.control_panel.controls_host, world.overview_panel, world.attention_panel, world.status_label]:
			if panel.is_visible_in_tree():
				_expect(not panel.get_global_rect().intersects(rect), "Indicator overlaps existing panel/status")
		for bubble in world.agent_badges + world.agent_labels + world.social_effects:
			if is_instance_valid(bubble) and bubble.is_visible_in_tree():
				var bubble_rect: Rect2 = bubble.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, bubble.size)
				_expect(not rect.intersects(bubble_rect), "Indicator overlaps actor bubble/name")


func _positions() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for actor in world.agents:
		result.append(actor.global_position)
	return result


func _visible(key: String) -> bool:
	return world.camera_director.companion_indicators.has(key) and world.camera_director.companion_indicators[key].visible


func _press(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
