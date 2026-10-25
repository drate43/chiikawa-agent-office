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
	var run := {"id": "run_mouse_poc", "workers": [
		{"dispatchId": "ctx_mouse_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "ctx_mouse_child", "parentDispatchId": "ctx_mouse_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "ctx_mouse_main_a", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "ctx_mouse_main_b", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]}
	world.agent_slots.on_orca_snapshot([run], "connected")
	var key := "orca:ctx_mouse_child"
	var resident = world.resident_manager.orca_residents[key]
	resident.set_process(false)
	# Task68: residents walk in from the entrance before showing their observed status.
	if not _finish_passage(resident, "arriving"):
		return
	if resident.candidate_texture == null:
		_fail("Local candidate did not load")
		return
	var image: Image = resident.candidate_texture.get_image()
	if image.get_size() != Vector2i(128, 128) or image.get_used_rect() != Rect2i(42, 57, 44, 55) or image.get_pixel(0, 0).a != 0.0:
		_fail("Candidate lost transparent padding, 55px height, or foot pivot (64,112)")
		return
	for y in range(128):
		for x in range(128):
			var pixel := image.get_pixel(x, y)
			if pixel.a > 32.0 / 255.0 and pixel.r > pixel.g * 1.5 and pixel.b > pixel.g * 1.5:
				_fail("Visible magenta chroma-key fringe")
				return
	# Both visual branches keep the same Node2D, labels, route speed and hit target.
	for fallback in [false, true]:
		if fallback:
			resident.candidate_texture = resident._load_candidate("res://assets/candidates/resident_mouse_poc/missing.png")
			if resident.candidate_texture != null:
				_fail("Missing candidate did not choose the original drawn fallback")
				return
		resident.queue_redraw()
		resident.set_strolling(false)
		var start: Vector2 = resident.position
		resident.route = PackedVector2Array([start + Vector2(30, 0)])
		resident._process(0.1)
		if not is_equal_approx(resident.position.distance_to(start), 10.5):
			_fail("Appearance changed route movement speed")
			return
		if not world.input_router.select_actor_at(resident.global_position + Vector2(0, -24)) or world.monitor_panel.selected_key != key:
			_fail("Appearance changed resident click selection")
			return
		if not resident.status_label.text.contains("상태 미확인") or resident.greeting_label == null:
			_fail("Appearance changed status or greeting labels")
			return
		if OS.get_cmdline_user_args().has("--fixture-gui"):
			world.monitor_panel.hide()
			world.camera_director.follow_selected = false
			world.camera.zoom = Vector2.ONE
			world.camera.global_position = resident.global_position
			world.camera.force_update_scroll()
			for _frame in range(20):
				await process_frame
			await RenderingServer.frame_post_draw
			var path := "/private/tmp/chiikawa-resident-mouse-" + ("fallback" if fallback else "candidate") + ".png"
			if root.get_texture().get_image().save_png(path) != OK:
				_fail("GUI capture failed: " + path)
				return
	print("RESIDENT MOUSE POC PASS: local RGBA candidate, 55px/foot pivot, fringe, missing-file fallback, route speed, click selection, status/greeting labels; synthetic input")
	quit(0)


func _finish_passage(actor, phase: String) -> bool:
	if actor.passage_phase != phase:
		_fail("Expected " + phase + " passage")
		return false
	var was_processing: bool = actor.is_processing()
	actor.set_process(false)
	for _tick in range(1000):
		if actor.passage_phase != phase:
			actor.set_process(was_processing)
			return true
		var before: Vector2 = actor.position
		actor._process(0.1)
		if actor.position.distance_to(before) > 10.51:
			_fail("Passage exceeded natural walking speed")
			return false
	_fail(phase + " passage exceeded 100 synthetic seconds")
	return false


func _fail(message: String) -> void:
	push_error("RESIDENT MOUSE POC FAIL: " + message)
	quit(1)
