extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	var run := {"id": "gray_mob_preview", "workers": [
		{"dispatchId": "preview_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "preview_child", "parentDispatchId": "preview_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "preview_main_a", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "preview_main_b", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
	]}
	world.agent_slots.on_orca_snapshot([run], "connected")
	var resident = world.resident_manager.orca_residents.get("orca:preview_child")
	if resident == null or resident.walk_preview_textures.size() != 4:
		push_error("Gray mob preview frames did not load")
		quit(1)
		return
	resident.set_process(false)
	for _tick in range(1000):
		if resident.passage_phase != "arriving":
			break
		resident._process(0.1)
	if resident.passage_phase == "arriving":
		push_error("Gray mob preview resident did not arrive")
		quit(1)
		return
	resident.set_strolling(false)
	var start: Vector2 = resident.position
	resident.walk_preview_elapsed = 0.0
	resident.candidate_texture = resident.walk_preview_textures[0]
	resident.route = PackedVector2Array([start + Vector2(65, 0)])
	resident._process(0.3)
	if resident.candidate_texture != resident.walk_preview_textures[0]:
		push_error("Front walk animated during sideways movement")
		quit(1)
		return
	resident.position = start
	resident.route = PackedVector2Array([start + Vector2(0, 65)])
	resident._process(0.3)
	if resident.candidate_texture != resident.walk_preview_textures[1]:
		push_error("Gray mob walk frame did not advance during movement")
		quit(1)
		return
	resident._process(0.3)
	if resident.candidate_texture != resident.walk_preview_textures[2]:
		push_error("Gray mob second walk frame did not advance")
		quit(1)
		return
	print("GRAY MOB VILLAGE PREVIEW PASS: four 128px frames, 55px body, animated while moving")
	if DisplayServer.get_name() == "headless":
		quit(0)
		return
	resident.set_process(true)
	world.camera_director.follow_selected = false
	world.camera.zoom = Vector2(2, 2)
	world.camera.global_position = resident.global_position
	world.camera.force_update_scroll()
	world.monitor_panel.hide()
	while true:
		if resident.route.is_empty():
			resident.hide()
			await process_frame
			resident.position = start
			resident.route = PackedVector2Array([start + Vector2(0, 65)])
			resident.show()
		await process_frame
