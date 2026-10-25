extends SceneTree

var world
var failures: Array[String] = []
var real_time_clock := true


func _initialize() -> void:
	# Keep this fixture away from the user's Bridge.
	OS.set_environment("CHIIKAWA_BRIDGE_PORT", "18799")
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	for _frame in range(8):
		await physics_frame
	var original_fps := Engine.max_fps
	var original_ticks := Engine.physics_ticks_per_second
	var original_scale := Engine.time_scale
	for limit in [0, 60, 120, 10]:
		Engine.max_fps = limit
		world.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		_expect(Engine.max_fps == (10 if limit == 10 else 30), "Background cap changed original limit %d incorrectly" % limit)
		world.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		_expect(world.foreground_max_fps == limit, "Duplicate focus-out overwrote original limit %d" % limit)
		world._restore_foreground_fps(true)
		_expect(world.foreground_max_fps == limit and Engine.max_fps == (10 if limit == 10 else 30), "Minimized focus-in removed background cap")
		world.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
		world.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
		_expect(Engine.max_fps == limit and world.foreground_max_fps == -1, "Focus-in did not restore exact limit %d" % limit)
	Engine.max_fps = 120
	world.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_expect(not paused and world.is_processing() and world.live_bridge.is_processing() and Engine.physics_ticks_per_second == original_ticks and Engine.time_scale == original_scale, "Eco mode stopped simulation, Bridge, or physics")
	var workers := []
	for index in range(3):
		workers.append({"dispatchId": "eco_%d" % index, "taskId": "task_eco_%d" % index,
			"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "unknown"})
	var run := {"id": "eco_fixture", "tasks": [], "workers": workers}
	world.agent_slots.on_orca_snapshot([run], "connected")
	_expect(world.orca_slots.size() == 3 and world.camera_director.tour_worker_keys().size() == 3, "Three Workers did not occupy distinct Live slots")
	world.monitor_panel.show_agent("orca:eco_0")
	world.monitor_panel.agent_list.grab_focus()
	await _press(KEY_T)
	_expect(world.camera_director.auto_camera_tour and world.camera_director.tour_target_key == "orca:eco_0", "T tour did not start at background cap")
	# Calibrate under the background cap: `--fixed-fps` advances engine timers faster than the wall clock.
	var clock_started := Time.get_ticks_msec()
	await create_timer(0.25).timeout
	real_time_clock = Time.get_ticks_msec() - clock_started >= 200
	if not real_time_clock:
		print("BACKGROUND ECO NOTE: engine clock is not real-time (--fixed-fps); wall-clock tour timing not observable")
	world.camera_director.tour_remaining = 0.45
	var started := Time.get_ticks_msec()
	await create_timer(0.8).timeout
	_expect((not real_time_clock or Time.get_ticks_msec() - started >= 750) and world.camera_director.tour_target_key == "orca:eco_1", "T tour did not advance by elapsed time at background cap")
	await _press(KEY_H)
	_expect(world.camera_director.auto_camera_tour and world.monitor_panel.visible, "H failed while background-capped")
	await _press(KEY_F1)
	_expect(world.control_panel.controls_help.visible and world.camera_director.auto_camera_tour, "F1 failed while background-capped")
	await _press(KEY_F1)
	await _press(KEY_T)
	world.monitor_panel.show_agent("orca:eco_0")
	world.monitor_panel.agent_list.grab_focus()
	await _press(KEY_G)
	_expect(world.camera_director.group_camera_run_id == "eco_fixture", "G failed while background-capped")
	await _press(KEY_G)
	world.monitor_panel.agent_selected.emit("orca:eco_1")
	# Quick Focus moves to the character's position at selection; Live neutral actors may keep walking to rest.
	var focus_target: Vector2 = world.agents[1].global_position
	await create_timer(0.55).timeout
	_expect(world.camera.global_position.distance_to(focus_target) < 1.0, "Quick Focus failed while background-capped")
	world.monitor_panel.agent_list.grab_focus()
	await _press(KEY_T)
	for index in range(3):
		workers[index].workerState = "succeeded"
		workers[index].outcome = "succeeded"
		world.agent_slots.on_orca_snapshot([run], "connected")
		world.camera_director.update_auto_camera_tour(0.0)
		_expect(world.camera_director.tour_worker_keys().size() == 2 - index and world.registry.status("orca:eco_%d" % index) == "completed", "Worker completion did not update tour/Registry at step %d" % index)
	_expect(world.camera_director.tour_target_key.is_empty() and world.camera_director.auto_camera_tour and world.live_bridge.is_processing(), "Empty tour or Bridge processing stopped")
	await _press(KEY_T)
	world.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_expect(Engine.max_fps == 120, "Focus restore lost the pre-background 120 FPS limit")
	world.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	main.queue_free()
	await process_frame
	_expect(Engine.max_fps == 120, "World exit left a global FPS cap behind")
	Engine.max_fps = original_fps
	if not failures.is_empty():
		for failure in failures:
			push_error("BACKGROUND ECO FAIL: " + failure)
		quit(1)
		return
	print("BACKGROUND ECO PASS: exact 0/60/120 FPS restore, duplicate focus/minimized guard, 30 FPS cap, Bridge/physics, 3→2→1→0 Registry, elapsed T, H/F1/G, exit restore")
	quit(0)


func _press(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)
	await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
