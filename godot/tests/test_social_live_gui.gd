extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var run_id := OS.get_environment("CHIIKAWA_SOCIAL_RUN")
	if run_id.is_empty():
		_fail("CHIIKAWA_SOCIAL_RUN is required")
		return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	var deadline := Time.get_ticks_msec() + 90000
	var keys: Array[String] = []
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.25).timeout
		keys.clear()
		for key in world.orca_slots:
			if world.registry.records.get(key, {}).get("runId", "") == run_id:
				keys.append(key)
		if keys.size() >= 2 and world.social_director.social_scene.get("phase", "") == "greet":
			break
	if keys.size() < 2 or world.social_director.social_scene.get("phase", "") != "greet":
		_fail("Two actual same-Run Workers did not start a greeting")
		return
	for key in keys:
		if world.registry.records[key].currentActivity != "unknown":
			_fail("Orca activity was inferred")
			return
	root.size = Vector2i(1280, 720)
	var first: int = world.orca_slots[keys[0]]
	world.camera.global_position = world.agents[first].global_position
	await create_timer(0.25).timeout
	RenderingServer.force_draw()
	var capture := "/private/tmp/chiikawa-task07-live-social.png"
	if root.get_texture().get_image().save_png(capture) != OK:
		_fail("Live social GUI capture failed")
		return
	print("SOCIAL LIVE START PASS: ", run_id, " workers=", keys, " capture=", capture)
	deadline = Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.25).timeout
		var completed := true
		for key in keys:
			if world.registry.status(key) != "completed":
				completed = false
		if completed:
			break
	for key in keys:
		if world.registry.status(key) != "completed" or world.registry.records[key].orcaOutcome != "succeeded":
			_fail("Actual Worker outcome was not reflected: " + key)
			return
	print("SOCIAL LIVE COMPLETE PASS: confirmed outcomes and no inferred activity")
	quit(0)


func _fail(message: String) -> void:
	push_error("SOCIAL LIVE FAIL: " + message)
	quit(1)
