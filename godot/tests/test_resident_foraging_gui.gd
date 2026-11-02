extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(900, 600)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.village_view_mode = false
	world.control_panel.update_village_panels()
	for _frame in range(5):
		await physics_frame
	var child := {"dispatchId": "forage_gui_child", "parentDispatchId": "forage_gui_parent", "workerState": "ready", "activity": "researching"}
	# Fill every cast slot so the child becomes a resident (docs/CHARACTER_ASSIGNMENT.md: residents only when the cast is full).
	var workers := [{"dispatchId": "forage_gui_parent", "workerState": "ready", "activity": "researching"}]
	for n in range(world.agents.size() - 1):
		workers.append({"dispatchId": "forage_gui_main_%d" % n, "workerState": "ready", "activity": "researching"})
	workers.append(child)
	var run := {"id": "forage_gui_fixture", "workers": workers}
	world.agent_slots.on_orca_snapshot([run], "connected")
	var resident = world.resident_manager.orca_residents["orca:forage_gui_child"]
	world.camera.zoom = Vector2.ONE * 1.45
	var origin: Vector2 = resident.position
	var captured_move := false
	var worked := false
	for _frame in range(7200):
		await physics_frame
		world.camera.global_position = resident.position + Vector2(0, -50)
		world.camera.force_update_scroll()
		if not captured_move and resident.position.distance_to(origin) > 180.0:
			await _capture("move")
			captured_move = true
		if resident.forage_tween != null and resident.foraging_point.motion_phase > 0.35:
			assert(resident.body_offset != Vector2.ZERO)
			await _capture("work")
			worked = true
			break
	assert(captured_move and worked and world.orca_slots.size() == world.agents.size())
	var bush = resident.foraging_point
	child.activity = "unknown"
	world.agent_slots.on_orca_snapshot([run], "connected")
	assert(resident.forage_tween == null and bush.reserved_by != resident.get_instance_id())
	var returned := false
	for _frame in range(7200):
		await physics_frame
		world.camera.global_position = resident.position + Vector2(0, -50)
		world.camera.force_update_scroll()
		if resident.strolling:
			returned = true
			break
	assert(returned and resident.zone_name == "hamlet")
	assert(world.registry.records["orca:forage_gui_child"].currentActivity == "unknown")
	await _capture("return")
	print("RESIDENT FORAGING GUI PASS: 900x600 Fixture continuous natural move/body+bush/cancel/return, three cast; Live NOT_TESTED")
	quit(0)

func _capture(phase: String) -> void:
	await process_frame
	await process_frame
	var frame = root.get_texture().get_image()
	assert(frame.save_png("/private/tmp/task61-resident-" + phase + ".png") == OK)
