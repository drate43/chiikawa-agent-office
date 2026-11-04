extends SceneTree

var world
var workers: Array = []
var failures: Array[String] = []


func _initialize() -> void:
	# Never connect this fixture to the user's Bridge.
	OS.set_environment("CHIIKAWA_BRIDGE_PORT", "18799")
	call_deferred("_run")


func _snapshot() -> void:
	world.agent_slots.on_orca_snapshot([{"id": "tour_fixture", "tasks": [], "workers": workers}], "connected")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(8):
		await process_frame
	world.set_process(false)
	world.social_director.social_cooldown = 10000.0
	world.mock_demo.scenario_remaining = -1.0
	for index in range(4):
		workers.append({"dispatchId": "tour_%d" % index, "taskId": "task_%d" % index,
			"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "unknown"})
	world.agent_slots.on_orca_snapshot([{ "id": "tour_fixture", "tasks": [], "workers": workers.slice(0, 3)}], "connected")
	# Independent Live sessions occupy the remaining cast; only the three Orca actors belong to this camera scenario.
	for index in range(3, world.CHARACTER_CAST.size()):
		var filler_key := "claude:camera_filler_%d" % index
		world.agent_slots.on_live_session({"key": filler_key, "provider": "claude", "sessionId": "camera_filler_%d" % index, "state": "unknown", "currentActivity": "unknown", "lifecycle": "running", "connected": true, "connectionStatus": "connected", "lastEvent": "session_started", "eventSequence": 1})
		world.actor_visibility.set_hidden(filler_key, true)
	_snapshot()
	for index in range(3):
		world.controllers[index].clear_assignment()
		world.agents[index].move_speed = 0.0
		world.agents[index].global_position = Vector2(400 + index * 400, 400 + index * 80)
	world.monitor_panel.show_agent("orca:tour_0")
	world.monitor_panel.agent_list.grab_focus()
	world.camera.global_position = Vector2(600, 450)
	world.camera.zoom = Vector2.ONE * 1.2
	world.camera_director.follow_selected = true
	world.monitor_panel.follow_button.set_pressed_no_signal(true)
	var before: Vector2 = world.camera.global_position
	await _press(KEY_T)
	_expect(world.camera_director.auto_camera_tour and world.camera_director.tour_target_key == "orca:tour_0", "T did not start at stable first slot")
	_expect(world.village_view_mode and not world.monitor_panel.visible, "Tour did not show the unobscured village area")
	_expect(world.camera_director.tour_worker_keys() == ["orca:tour_0", "orca:tour_1", "orca:tour_2"], "Unassigned Worker entered tour")
	_expect(not world.camera_director.follow_selected and not world.monitor_panel.follow_button.button_pressed, "Tour fought Follow")
	_expect(world.camera_director.focus_tween == null or not world.camera_director.focus_tween.is_running(), "Old Quick Focus tween survived")
	for key in world.camera_director.tour_worker_keys():
		_expect(world.registry.records[key].currentActivity == "unknown" and world.registry.records[key].providerSessionId == "", "Unknown activity or Provider Session ID was inferred")
	if OS.get_cmdline_user_args().has("--tour-gui"):
		await _observe_gui()
		world.set_process(false)
		world.camera_director.stop_auto_camera_tour(true)
		await _press(KEY_T)
	world.camera_director.update_auto_camera_tour(0.1)
	_expect(world.camera.global_position != before and world.camera.global_position.distance_to(before) < 200, "Camera did not move smoothly")
	world.camera_director.update_auto_camera_tour(9.8)
	_expect(world.camera_director.tour_target_key == "orca:tour_0", "Dwell ended before ten seconds")
	world.camera_director.update_auto_camera_tour(0.11)
	_expect(world.camera_director.tour_target_key == "orca:tour_1", "Ten-second dwell did not advance")
	world.camera_director.update_auto_camera_tour(10.0)
	_expect(world.camera_director.tour_target_key == "orca:tour_2", "Slot order skipped third Worker")
	world.camera_director.update_auto_camera_tour(10.0)
	_expect(world.camera_director.tour_target_key == "orca:tour_0", "Tour did not wrap")
	for _index in range(100):
		_snapshot()
	_expect(world.camera_director.tour_remaining == 10.0 and get_processed_tweens().size() == world.staff_npcs.figures.size(), "Snapshots duplicated or reset tour scheduling")
	# Tour owns the camera while actor social behavior remains independent.
	world.social_director.social_scene = {"phase": "greet", "run_id": "tour_fixture", "indices": [0, 1], "mock_success": false}
	world.camera_director.focus_social_moment("greet")
	_expect(world.camera_director.social_focus_remaining == 0.0, "Social camera stole tour priority")
	world.social_director.social_scene.clear()
	await _press(KEY_H)
	_expect(world.camera_director.auto_camera_tour and not world.village_view_mode and world.monitor_panel.visible, "H did not reveal panels during tour")
	await _press(KEY_H)
	_expect(world.camera_director.auto_camera_tour and world.village_view_mode, "H cancelled tour")
	await _press(KEY_F1)
	_expect(world.control_panel.controls_help.visible and world.camera_director.auto_camera_tour, "F1 cancelled tour")
	await _press(KEY_F1)
	await _press(KEY_T)
	_expect(not world.camera_director.auto_camera_tour and world.camera_director.follow_selected and world.monitor_panel.follow_button.button_pressed, "T did not restore Follow")
	_expect(world.village_view_mode, "Explicit H selection was overwritten when tour stopped")
	_expect(world.camera.global_position == before and world.camera.zoom == Vector2.ONE * 1.2, "T did not restore pre-tour camera")
	await _press(KEY_H)
	_expect(not world.village_view_mode and world.monitor_panel.visible, "H did not restore panels after tour")
	world.camera_director.follow_selected = false
	# Every direct action must cancel and retain its requested effect.
	for action in ["zero", "wheel", "drag", "group", "quick", "actor", "follow", "selector"]:
		world.monitor_panel.agent_list.grab_focus()
		await _press(KEY_T)
		match action:
			"zero":
				await _press(KEY_0)
				_expect(world.camera.zoom == Vector2.ONE, "0 did not reset zoom")
			"wheel":
				var zoom_before: float = world.camera.zoom.x
				_mouse(MOUSE_BUTTON_WHEEL_DOWN)
				_expect(world.camera.zoom.x < zoom_before, "Wheel did not zoom")
			"drag":
				_mouse(MOUSE_BUTTON_MIDDLE)
				var position_before: Vector2 = world.camera.position
				var motion := InputEventMouseMotion.new()
				motion.relative = Vector2(30, 0)
				world._unhandled_input(motion)
				_expect(world.camera.position != position_before, "Drag did not move camera")
				_mouse(MOUSE_BUTTON_MIDDLE, false)
			"group":
				await _press(KEY_G)
				_expect(world.camera_director.group_camera_run_id == "tour_fixture", "G did not frame group")
				world.camera_director.exit_group_camera(false)
			"quick":
				world.monitor_panel.agent_selected.emit("orca:tour_1")
				await create_timer(0.5).timeout
				_expect(world.camera.global_position.distance_to(world.agents[1].global_position) < 1.0, "Quick Focus did not finish")
			"actor":
				world.input_router.select_actor_at(world.agents[2].global_position + Vector2(0, -48))
				_expect(world.selected_agent == 2, "Actor selection did not select")
			"follow": world.monitor_panel.follow_changed.emit(true)
			"selector": world.agent_select.item_selected.emit(1)
		_expect(not world.camera_director.auto_camera_tour and world.camera_director.tour_remaining == 0.0 and world.camera_director.camera_before_tour.is_empty(), action + " left tour state")
		world.camera_director.follow_selected = false
	# Completion excludes immediately, even before the reward releases its slot.
	world.monitor_panel.agent_list.grab_focus()
	await _press(KEY_T)
	workers[0].outcome = "succeeded"
	workers[0].workerState = "succeeded"
	_snapshot()
	world.camera_director.update_auto_camera_tour(0.1)
	_expect(world.camera_director.tour_worker_keys().size() == 2 and world.camera_director.tour_target_key == "orca:tour_1" and world.orca_slots.has("orca:tour_0"), "3 to 2 completion did not exclude retained terminal actor")
	workers[1].outcome = "failed"
	_snapshot()
	world.camera_director.update_auto_camera_tour(0.1)
	_expect(world.camera_director.tour_worker_keys() == ["orca:tour_2"], "2 to 1 failed Worker remained eligible")
	world.camera_director.update_auto_camera_tour(10.0)
	_expect(world.camera_director.tour_target_key == "orca:tour_2", "Single Worker did not stay")
	workers[2].outcome = "cancelled"
	_snapshot()
	var empty_position: Vector2 = world.camera.global_position
	world.camera_director.update_auto_camera_tour(10.0)
	_expect(world.camera_director.tour_worker_keys().is_empty() and world.camera.global_position == empty_position and world.camera_director.tour_target_key.is_empty(), "1 to 0 moved camera")
	await _press(KEY_T)
	empty_position = world.camera.global_position
	await _press(KEY_T)
	world.camera_director.update_auto_camera_tour(10.0)
	_expect(world.camera_director.auto_camera_tour and world.camera.global_position == empty_position, "Starting empty tour moved camera")
	for key in world.orca_slots.keys():
		world.agent_slots.release_orca_slot(key)
	workers = [{"dispatchId": "tour_new", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]
	_snapshot()
	world.camera_director.update_auto_camera_tour(0.1)
	_expect(world.camera_director.tour_target_key == "orca:tour_new", "New Worker did not enter armed empty tour")
	workers.push_front({"dispatchId": "tour_added", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
	_snapshot()
	world.camera_director.update_auto_camera_tour(0.1)
	_expect(world.camera_director.tour_worker_keys() == ["orca:tour_new", "orca:tour_added"] and world.camera_director.tour_target_key == "orca:tour_new", "Adding Worker reordered slots or interrupted current dwell")
	world.camera_director.update_auto_camera_tour(10.0)
	_expect(world.camera_director.tour_target_key == "orca:tour_added", "Added Worker was not visited")
	world.agent_slots.on_orca_snapshot([], "disconnected")
	var disconnected_position: Vector2 = world.camera.global_position
	world.camera_director.update_auto_camera_tour(10.0)
	_expect(world.camera_director.tour_target_key.is_empty() and world.camera.global_position == disconnected_position, "Disconnected Worker still moved camera")
	_snapshot()
	world.camera_director.update_auto_camera_tour(0.1)
	_expect(world.camera_director.tour_target_key == "orca:tour_added", "Reconnect did not resume")
	workers.clear()
	_snapshot()
	world.camera_director.update_auto_camera_tour(1.0)
	_expect(world.camera_director.tour_worker_keys().is_empty(), "Worker absent from current snapshot remained eligible")
	await _press(KEY_T)
	for _repeat in range(20):
		await _press(KEY_T)
		await _press(KEY_T)
	_expect(get_processed_tweens().size() == world.staff_npcs.figures.size() and world.camera_director.companion_indicators.is_empty() and not world.status_label.text.contains("대기 중"), "Repeated toggle left tween, indicator or status artifacts")
	if not failures.is_empty():
		for message in failures:
			push_error("AUTO TOUR FAIL: " + message)
		quit(1)
		return
	print("AUTO TOUR PASS: 3/2/1/0, stable order, 10s dwell, completion/add/reconnect/absence, unknown identity, restore, direct interruption, H/F1, social priority, no duplicate scheduling")
	quit(0)


func _observe_gui() -> void:
	world.set_process(true)
	var started := Time.get_ticks_msec()
	var observed := {}
	var moving_samples := 0
	var visible_target_samples := 0
	var obscured_target := ""
	var previous: Vector2 = world.camera.global_position
	for sample in range(128):
		await create_timer(0.25).timeout
		observed[world.camera_director.tour_target_key] = true
		if world.camera.global_position.distance_to(previous) > 0.1:
			moving_samples += 1
		previous = world.camera.global_position
		if world.camera_director.tour_remaining < 7.0 and world.camera_director.tour_remaining > 2.0 and not world.camera_director.tour_target_key.is_empty():
			world.camera.force_update_scroll()
			var projected: Vector2 = root.get_canvas_transform() * (world.agents[world.camera_director.tour_target_slot].global_position + Vector2(0, -48))
			if world.camera_director.group_world_screen_rect().has_point(projected):
				visible_target_samples += 1
			elif obscured_target.is_empty():
				obscured_target = world.camera_director.tour_target_key
		if sample % 4 == 0:
			print("TOUR GUI t=%.2f target=%s position=%s zoom=%.3f" % [(Time.get_ticks_msec() - started) / 1000.0, world.camera_director.tour_target_key, previous, world.camera.zoom.x])
		if sample in [4, 44, 84, 124]:
			root.get_texture().get_image().save_png("/private/tmp/chiikawa-task35-tour-%d.png" % sample)
	_expect(observed.size() == 3 and moving_samples > 20, "Continuous GUI observation did not show three targets and movement")
	_expect(obscured_target.is_empty() and visible_target_samples > 20, "Tour target was obscured by the screen edge or panel: " + obscured_target)
	print("TOUR GUI OBSERVED: 32s at 900x600, targets=%d moving_samples=%d/128" % [observed.size(), moving_samples])


func _mouse(button: MouseButton, pressed: bool = true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = Vector2(420, 560)
	event.pressed = pressed
	world._unhandled_input(event)


func _press(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
