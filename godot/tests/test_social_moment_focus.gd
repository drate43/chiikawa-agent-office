extends SceneTree

var world
var failures: Array[String] = []
var run: Dictionary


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
	world.set_process(false)
	# Waiting roam (ROADMAP D17) would re-route the settled fixture pair on a random pause.
	world.cast.set_process(false)
	world.registry.records.clear()
	world.agent_slots.orca_workers.clear()
	world.social_director.social_cooldown = 10000.0
	var workers := []
	for index in range(3):
		workers.append({"dispatchId": "moment_%d" % index, "taskId": "moment_task_%d" % index,
			"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "coding" if index == 2 else "unknown"})
	run = {"id": "observed_moment", "tasks": [], "workers": workers}
	world.agent_slots.on_orca_snapshot([run], "connected")
	for index in range(3):
		world.agents[index].set_physics_process(false)
		world.agents[index].global_position = Vector2(700 + index * 100, 600)
	for index in range(2):
		world.controllers[index].clear_assignment()
		world.agents[index].route.clear()
		world.agents[index].task_state = "idle"
	world.monitor_panel.show_agent("orca:moment_0")
	world.camera.global_position = Vector2(456, 321)
	world.camera.zoom = Vector2.ONE * 1.2
	var original_position: Vector2 = world.camera.global_position
	await _press(KEY_G)
	var general_position: Vector2 = world.camera.global_position
	var general_zoom: Vector2 = world.camera.zoom
	var positions := _positions()
	_start_from_snapshot()
	_expect(world.social_director.social_scene.get("phase") == "greet" and world.social_director.social_scene.get("indices") == [0, 1], "Existing snapshot path did not start two assigned participants")
	_expect(world.camera_director.social_focus_remaining == 1.5 and world.camera_director.social_focus_indices == [0, 1], "Greeting did not start focus")
	_expect(world.camera.global_position == general_position, "Focus start jumped camera")
	world.camera_director.update_group_camera(0.05)
	_expect(world.camera.global_position != general_position and world.camera.global_position.distance_to(general_position) < 100.0, "Focus did not ease toward pair")
	var remaining: float = world.camera_director.social_focus_remaining
	for _duplicate in range(20):
		world.agent_slots.on_orca_snapshot([run], "connected")
		world.camera_director.focus_social_moment("greet")
	_expect(world.camera_director.social_focus_remaining == remaining, "Duplicate snapshot/phase restarted focus")
	for _step in range(28):
		world.camera_director.update_group_camera(0.05)
	_check_bounds([0, 1])
	var pair_position: Vector2 = world.camera.global_position
	world.camera_director.update_group_camera(0.1)
	_expect(world.camera_director.social_focus_remaining == 0.0 and world.camera_director.social_focus_indices.is_empty(), "Focus did not expire near 1.5 seconds")
	_expect(world.camera.global_position.distance_to(pair_position) < pair_position.distance_to(general_position), "Return jumped camera")
	_expect(world.camera.global_position != general_position, "Return snapped directly to group")
	for _step in range(30):
		world.camera_director.update_group_camera(0.05)
	_expect(world.camera.global_position.distance_to(general_position) < 0.1 and world.camera.zoom.distance_to(general_zoom) < 0.001, "Focus did not return to general group")
	_expect(_positions() == positions and world.registry.records["orca:moment_0"].currentActivity == "unknown", "Focus changed motion or Provider activity")
	for _phase in range(3):
		world.social_director.tick_social(3.0)
	_expect(world.social_director.social_scene.get("phase") == "encourage" and world.camera_director.social_focus_remaining == 1.5, "Existing encourage phase did not focus")
	await _press(KEY_H)
	world.camera_director.update_group_camera(0.1)
	_expect(world.village_view_mode and not world.camera_director.group_camera_run_id.is_empty() and world.camera_director.social_focus_remaining > 0.0, "H lost focus/group")
	await _press(KEY_H)
	await _press(KEY_F1)
	_expect(world.control_panel.controls_help.visible and world.camera_director.social_focus_remaining > 0.0, "F1 lost focus")
	await _press(KEY_F1)
	await _press(KEY_G)
	_expect(world.camera_director.social_focus_remaining == 0.0 and world.camera.global_position == original_position and world.camera.zoom == Vector2.ONE * 1.2, "G did not cancel focus and restore camera")
	await _press(KEY_G)
	_expect(world.camera_director.social_focus_remaining == 0.0, "Re-entering G replayed an existing phase")
	await _press(KEY_G)
	for code in [KEY_0, KEY_BRACKETRIGHT]:
		await _press(KEY_G)
		_start_from_snapshot()
		world.monitor_panel.agent_list.grab_focus()
		await _press(code)
		_expect(world.camera_director.group_camera_run_id.is_empty() and world.camera_director.social_focus_remaining == 0.0 and not world.camera_director.social_focus_returning, "Keyboard interrupt left focus running")
		if code == KEY_0:
			_expect(world.camera.zoom == Vector2.ONE, "0 did not restore zoom")
		await create_timer(0.5).timeout
	world.monitor_panel.show_agent("orca:moment_0")
	for button in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_WHEEL_UP]:
		await _press(KEY_G)
		_start_from_snapshot()
		var mouse := InputEventMouseButton.new()
		mouse.button_index = button
		mouse.position = Vector2(420, 560)
		mouse.pressed = true
		root.push_input(mouse, true)
		mouse.pressed = false
		root.push_input(mouse, true)
		_expect(world.camera_director.group_camera_run_id.is_empty() and world.camera_director.social_focus_remaining == 0.0 and not world.camera_director.social_focus_returning, "Mouse interrupt left focus running")
	await _press(KEY_G)
	_start_from_snapshot()
	world.monitor_panel.agent_selected.emit("orca:moment_0")
	_expect(world.camera_director.social_focus_remaining == 0.0 and world.camera_director.group_camera_run_id.is_empty(), "Quick Focus did not cancel")
	await create_timer(0.5).timeout
	await _press(KEY_G)
	world.social_director.end_social()
	world.social_director.social_cooldown = 0.0
	world.social_director.start_social([0, 1], "other_run")
	_expect(world.camera_director.social_focus_remaining == 0.0, "Other Run focused")
	world.social_director.end_social()
	world.social_director.social_cooldown = 0.0
	world.social_director.start_social([0, 1], "observed_moment", true)
	_expect(world.camera_director.social_focus_remaining == 0.0, "Mock scene focused")
	# Three participants and unassigned/other-Run participants are never a pair focus.
	world.social_director.end_social()
	world.controllers[2].clear_assignment()
	world.agents[2].task_state = "idle"
	world.agents[2].route.clear()
	world.social_director.social_cooldown = 0.0
	world.social_director.start_social([0, 1, 2], "observed_moment")
	_expect(world.camera_director.social_focus_remaining == 0.0, "Three-participant scene focused")
	world.social_director.end_social()
	world.registry.records["orca:moment_1"].runId = "other_run"
	world.social_director.social_cooldown = 0.0
	world.social_director.start_social([0, 1], "observed_moment")
	_expect(world.camera_director.social_focus_remaining == 0.0, "Other-Run participant entered focus")
	_start_from_snapshot()
	run.workers[2].workerState = "succeeded"
	run.workers[2].outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.camera_director.update_group_camera(0.05)
	_expect(world.camera_director.social_focus_remaining > 0.0 and world.registry.status("orca:moment_2") == "completed", "Completion of nonparticipant lost pair focus")
	world.agent_slots.release_orca_slot("orca:moment_1")
	world.camera_director.update_group_camera(0.05)
	_expect(world.camera_director.social_focus_remaining == 0.0 and world.camera_director.group_camera_indices() == [0, 2], "Release kept stale pair focus")
	world.social_director.end_social()
	_expect(world.camera_director.social_focus_remaining == 0.0, "Ending scene kept focus")
	world.social_director.social_cooldown = 10000.0
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.controllers[1].clear_assignment()
	world.agents[1].route.clear()
	world.agents[1].task_state = "idle"
	_start_from_snapshot()
	_expect(world.camera_director.social_focus_remaining == 1.5, "Reassigned fixture did not focus")
	run.workers[0].workerState = "succeeded"
	run.workers[0].outcome = "succeeded"
	var before_completion: Vector2 = world.camera.global_position
	world.agent_slots.on_orca_snapshot([run], "connected")
	_expect(world.camera_director.social_focus_remaining == 0.0 and world.social_director.social_scene.is_empty(), "Participant completion left focus/social active")
	_expect(world.camera.global_position == before_completion, "Completion jumped camera")
	world.agent_slots.release_orca_slot("orca:moment_1")
	world.agent_slots.release_orca_slot("orca:moment_2")
	world.camera_director.update_group_camera(0.05)
	_expect(world.camera_director.group_camera_run_id.is_empty() and not world.camera_director.social_focus_returning, "Release below two left camera running")
	await _check_exact_two_person_focus()
	if not failures.is_empty():
		for message in failures:
			push_error("SOCIAL MOMENT FAIL: " + message)
		quit(1)
		return
	print("SOCIAL MOMENT PASS: snapshot greeting/encourage, exact pair, dedupe, 1.5s smooth return, Run/Mock isolation, G/H/F1/0/Quick Focus/drag/wheel, completion/release, motion/activity preservation and 900x600 bounds")
	quit(0)


func _check_exact_two_person_focus() -> void:
	world.agent_slots.release_orca_slot("orca:moment_0")
	var workers := []
	for index in range(2):
		workers.append({"dispatchId": "exact_pair_%d" % index, "taskId": "exact_pair_task_%d" % index,
			"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "unknown"})
	run = {"id": "exact_pair_run", "tasks": [], "workers": workers}
	world.social_director.social_cooldown = 10000.0
	world.agent_slots.on_orca_snapshot([run], "connected")
	for index in range(2):
		world.controllers[index].clear_assignment()
		world.agents[index].route.clear()
		world.agents[index].task_state = "idle"
		world.agents[index].global_position = Vector2(700 + index * 100, 600)
	world.monitor_panel.show_agent("orca:exact_pair_0")
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_indices() == [0, 1], "Exact-pair fixture did not have exactly two assigned actors")
	var normal_zoom: Vector2 = world.camera.zoom
	var normal_position: Vector2 = world.camera.global_position
	var positions := _positions()
	_check_bounds([0, 1])
	_start_from_snapshot()
	_expect(world.social_director.social_scene.get("phase") == "greet" and world.camera_director.social_focus_remaining == 1.5, "Exact-pair snapshot did not start greeting focus")
	_expect(world.camera.zoom == normal_zoom and world.camera.global_position == normal_position, "Exact-pair focus start jumped camera")
	world.camera_director.update_group_camera(0.05)
	_expect(world.camera.zoom.x > normal_zoom.x and world.camera.zoom.x < 1.55, "Exact-pair zoom did not ease in")
	_expect(world.camera.global_position != normal_position and world.camera.global_position.distance_to(normal_position) < 100.0, "Exact-pair position did not ease in")
	for _step in range(28):
		world.camera_director.update_group_camera(0.05)
		_check_bounds([0, 1])
	var focused_zoom: Vector2 = world.camera.zoom
	var focused_position: Vector2 = world.camera.global_position
	_expect(focused_zoom.x - normal_zoom.x >= 0.14, "Exactly two assigned actors did not receive visible zoom emphasis")
	_expect(focused_position.distance_to(normal_position) > 1.0, "Exactly two assigned actors did not receive actual position emphasis")
	world.camera_director.update_group_camera(0.1)
	_expect(world.camera_director.social_focus_remaining == 0.0, "Exact-pair focus did not expire")
	_expect(world.camera.zoom.x < focused_zoom.x and world.camera.zoom.x > normal_zoom.x, "Exact-pair zoom return snapped or did not begin")
	_expect(world.camera.global_position.distance_to(focused_position) < focused_position.distance_to(normal_position) and world.camera.global_position != normal_position, "Exact-pair position return jumped")
	for _step in range(30):
		world.camera_director.update_group_camera(0.05)
		_check_bounds([0, 1])
	_expect(world.camera.zoom.distance_to(normal_zoom) < 0.001 and world.camera.global_position.distance_to(normal_position) < 0.1, "Exact-pair camera did not return to previous normal framing")
	_expect(_positions() == positions, "Exact-pair focus moved actors")
	print("EXACT PAIR CAMERA: normal zoom %.3f at %s; focus zoom %.3f at %s; returned zoom %.3f at %s" % [normal_zoom.x, normal_position, focused_zoom.x, focused_position, world.camera.zoom.x, world.camera.global_position])


func _start_from_snapshot() -> void:
	world.social_director.end_social()
	world.social_director.social_cooldown = 0.0
	world.social_director.social_seen_runs.clear()
	world.agent_slots.on_orca_snapshot([run], "connected")


func _positions() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for actor in world.agents:
		result.append(actor.global_position)
	return result


func _check_bounds(indices: Array) -> void:
	world.camera.force_update_scroll()
	var transform: Transform2D = root.get_canvas_transform()
	for index in indices:
		var top: Vector2 = transform * (world.agents[index].global_position + Vector2(-48, -100))
		var bottom: Vector2 = transform * (world.agents[index].global_position + Vector2(48, 24))
		_expect(Rect2(Vector2.ZERO, Vector2(root.size)).has_point(top) and bottom.x < world.monitor_panel.position.x and bottom.y < 600, "Pair outside 900x600 safe area")
	_expect(world.camera.zoom.x >= 0.8 and world.camera.zoom.x <= 1.55, "Zoom escaped bounds")


func _press(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
