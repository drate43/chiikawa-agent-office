extends SceneTree

var world
var dust
var resident
var failures := 0
var peak := 0
var gui := false
const KEY := "orca:task69_child"
var child := {"dispatchId": "task69_child", "parentDispatchId": "task69_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
var run := {"id": "task69_fixture", "workers": [
	{"dispatchId": "task69_parent", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "task69_two", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "task69_three", "workerState": "ready", "activity": "unknown"}, child]}

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("TASK69 FAIL: " + message)

func _run() -> void:
	gui = "--gui" in OS.get_cmdline_user_args()
	if gui:
		root.size = Vector2i(900, 600)
	var main = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.map_settings_path = "user://dust_map_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	for _frame in range(6):
		await physics_frame
	world.set_process(false)
	for index in range(5):
		run.workers.insert(index + 3, {"dispatchId": "task69_extra_%d" % index, "workerState": "ready", "activity": "unknown"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.resident_manager.end_resident_greeting()
	resident = world.resident_manager.orca_residents[KEY]
	resident.set_process(false)
	while resident.passage_phase == "arriving":
		resident._process(0.1)
	resident.set_strolling(false)
	dust = world.movement_dust
	for controller in world.controllers:
		controller.set_process(false)
		controller.set_physics_process(false)
	# Fixture staging only. All following measured travel uses real movement methods.
	for i in range(3):
		var actor = world.agents[i]
		actor.set_physics_process(false)
		actor.controlled = false
		actor.bind_action_point(null)
		actor.assign_task("idle", PackedVector2Array())
		actor.position = Vector2(1630 + i * 100, 610)
	resident.position = Vector2(1930, 610)
	dust.puffs.clear()
	dust.strides.clear()
	_check(world.WORLD_SIZE == Vector2i(2048, 1152) and world.agents.size() == world.CHARACTER_CAST.size(), "layout/cast count")
	if gui:
		await _gui_run()
	else:
		_headless_run()
	print("TASK69 ", "GUI" if gui else "HEADLESS", " ", "PASS" if failures == 0 else "FAIL", "; Fixture only; Live NOT_TESTED; peak_puffs=", peak, "; effect_nodes=", dust.get_child_count() + 1)
	quit(0 if failures == 0 else 1)

func _start(direction: Vector2) -> void:
	for actor in world.agents.slice(0, 3):
		actor.social_destination = actor.global_position + direction * 110.0
	resident.route = PackedVector2Array([resident.position + direction * 110.0])

func _step(delta: float) -> void:
	for actor in world.agents.slice(0, 3):
		actor._physics_process(delta)
	resident._process(delta)
	dust._process(delta)
	peak = maxi(peak, dust.puffs.size())
	_check(dust.puffs.size() <= dust.MAX_PUFFS, "puff cap")

func _stop() -> void:
	for actor in world.agents.slice(0, 3):
		actor.social_destination = Vector2.INF
		actor.assign_task("idle", PackedVector2Array())
	resident.route.clear()
	resident.set_strolling(false)

func _headless_run() -> void:
	dust.set_process(false)
	_start(Vector2.UP)
	for _tick in range(30):
		_step(1.0 / 60.0)
	var owners := {}
	for puff in dust.puffs:
		owners[puff.owner] = true
	_check(owners.size() == 4, "three cast + confirmed resident simultaneous displacement must emit")
	_stop()
	for actor in world.agents.slice(0, 3):
		for state in ["idle", "coding", "waiting_approval", "unknown"]:
			actor.task_state = state
			actor._physics_process(1.0 / 60.0)
	_check(dust.puffs.size() == peak, "stationary task states emitted dust")
	# External placement is outside both measured operations.
	var count: int = dust.puffs.size()
	world.agents[0].position += Vector2(60, 0)
	world.agents[0]._physics_process(1.0 / 60.0)
	_check(dust.puffs.size() == count, "teleport emitted dust")
	world.agent_slots.on_orca_snapshot([], "disconnected")
	var before: Vector2 = resident.position
	resident._process(0.1)
	_check(resident.position == before and dust.puffs.size() == count, "disconnect emitted or moved")
	world.agent_slots.on_orca_snapshot([run], "connected")
	resident.set_strolling(false)
	dust._process(2.0)
	_check(not dust.puffs.is_empty(), "trails expired before 2 seconds")
	dust._process(1.1)
	_check(dust.puffs.is_empty(), "stopped trails did not fade within 3 seconds")
	var node_count := get_node_count()
	var start := Time.get_ticks_usec()
	for cycle in range(120):
		# Exercise all eight actual velocity octants, reversing to avoid drifting.
		var direction := Vector2.RIGHT.rotated((cycle % 8) * PI / 4.0)
		for sign_value in [1.0, -1.0]:
			_start(direction * sign_value)
			for _tick in range(18):
				_step(1.0 / 60.0)
			_stop()
			_step(1.0 / 60.0)
	_check(get_node_count() == node_count, "120 cycles grew scene nodes: before=%d after=%d" % [node_count, get_node_count()])
	print("TASK69 repeat_usec=", Time.get_ticks_usec() - start, "; cycles=120; physics_steps=4560; nodes=", node_count)
	# Service-level throttle and teleport/gap contracts, separate from physical travel.
	dust.puffs.clear()
	dust.strides.clear()
	for _tick in range(10):
		dust.record_motion(resident, resident.position, resident.position + Vector2(20, 0), 0.01)
	_check(dust.puffs.is_empty(), "time throttle was bypassed by distance")
	dust.strides.clear()
	for _tick in range(10):
		dust.record_motion(resident, resident.position, resident.position + Vector2(1, 0), 0.2)
	_check(dust.puffs.is_empty(), "distance throttle was bypassed by time")
	dust.record_motion(resident, resident.position, resident.position + Vector2(200, 0), 0.2)
	dust.record_motion(resident, resident.position, resident.position + Vector2(20, 0), 1.0)
	_check(dust.puffs.is_empty(), "long jump/frame gap emitted dust")
	# Force pressure above the normal four-actor rate to prove the hard cap.
	for _tick in range(200):
		dust.record_motion(resident, resident.position, resident.position + Vector2(20, 0), 0.2)
	_check(dust.puffs.size() == dust.MAX_PUFFS, "hard cap not enforced")
	var point: Vector2 = dust.puffs.back().point
	for phase in [0.0, 0.55, 0.78]:
		world.day_night.set_phase(phase)
		_check(dust.self_modulate.is_equal_approx(world.ground.self_modulate), "day/night tint mismatch")
	for zoom in [0.65, 1.0, 1.8]:
		world.camera.zoom = Vector2.ONE * zoom
		world.camera.position += Vector2(25, 0)
		world.camera.force_update_scroll()
		_check(dust.to_global(point).is_equal_approx(resident.position + Vector2(20, 0)), "camera altered world dust point")
	child.outcome = "failed"
	world.agent_slots.on_orca_snapshot([run], "connected")
	dust._process(0.01)
	for puff in dust.puffs:
		_check(puff.owner != resident.get_instance_id(), "terminal departure residue")
	_check(not world.resident_manager.orca_residents.has(KEY), "terminal resident retained")
	dust._process(3.1)
	_check(dust.puffs.is_empty() and dust.strides.is_empty(), "final residue/owner records")

func _gui_run() -> void:
	world.village_view_mode = false
	world.control_panel.update_village_panels()
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	world.camera.position = Vector2(1780, 555)
	world.camera.zoom = Vector2.ONE * 1.4
	world.camera.force_update_scroll()
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var label := Label.new()
	world.status_label.hide()
	label.position = Vector2(14, 14)
	label.text = "Task69 FIXTURE | continuous movement | Live NOT_TESTED"
	label.add_theme_color_override("font_color", Color.BLACK)
	layer.add_child(label)
	for actor in world.agents.slice(0, 3):
		actor.set_physics_process(true)
	resident.set_process(true)
	_start(Vector2.UP)
	var origins := []
	for actor in world.agents.slice(0, 3):
		origins.append(actor.position)
	origins.append(resident.position)
	await _capture("start")
	for frame in range(100):
		await physics_frame
		peak = maxi(peak, dust.puffs.size())
		if frame in [20, 40, 60]:
			await _capture("walk-%03d" % frame)
	var owners := {}
	for puff in dust.puffs:
		owners[puff.owner] = true
	_check(owners.size() == 4, "GUI four moving owners")
	for i in range(3):
		_check(world.agents[i].position.distance_to(origins[i]) > 30.0, "GUI cast did not physically travel")
	_check(resident.position.distance_to(origins[3]) > 30.0, "GUI resident did not physically travel")
	_stop()
	await _capture("stop")
	for sample in [["evening", 0.55, 1.0], ["night", 0.78, 1.8]]:
		world.day_night.set_phase(sample[1])
		world.camera.zoom = Vector2.ONE * sample[2]
		world.camera.force_update_scroll()
		await _capture(sample[0])
	await create_timer(3.2).timeout
	_check(dust.puffs.is_empty(), "GUI stop left dust")
	await _capture("faded")
	child.outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	for frame in range(900):
		await physics_frame
		if not world.resident_manager.orca_residents.has(KEY):
			break
		if frame == 40:
			await _capture("departure")
	_check(not world.resident_manager.orca_residents.has(KEY), "GUI departure did not finish")
	await process_frame
	_check(dust.puffs.is_empty(), "GUI departure residue")
	await _capture("departed")

func _capture(tag: String) -> void:
	await process_frame
	await process_frame
	var image = root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "GUI is not a separate 900x600 window")
	_check(image.save_jpg("res://../docs/images/captures/world/effects/task69-dust-" + tag + ".jpg", 0.94) == OK, "GUI capture failed")
