extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/ambient-crossing-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.set_process(false)
	world.cast.set_process(false)
	for core in world.agents:
		core.hide()
	var ambient = world.ambient_villagers
	for _frame in range(8):
		await physics_frame
		ambient._process(0.1)
	if ambient.actors.size() < 2:
		_fail("two residents did not spawn")
		return
	var start := Vector2.INF
	for x in range(150, int(world.world_size.x) - 250, 80):
		for y in range(150, int(world.world_size.y) - 150, 80):
			var left := Vector2(x, y)
			var right := left + Vector2(110, 0)
			if ambient.safe_point(left).distance_to(left) > 2.0 or ambient.safe_point(right).distance_to(right) > 2.0:
				continue
			var blocked := false
			for obstacle in world.blocking_props:
				if obstacle.distance_to(left) < 65.0 or obstacle.distance_to(right) < 65.0:
					blocked = true
					break
			if not blocked:
				start = left
				break
		if start != Vector2.INF:
			break
	if start == Vector2.INF:
		_fail("no open crossing area")
		return
	var first = ambient.actors[0]
	var second = ambient.actors[1]
	first.position = start
	second.position = start + Vector2(110, 0)
	first.pause_remaining = 0.0
	second.pause_remaining = 0.0
	first.yield_target = Vector2.INF
	second.yield_target = Vector2.INF
	first.assign_route(PackedVector2Array([second.position]))
	second.assign_route(PackedVector2Array([first.position]))
	var minimum_distance := INF
	var first_progress := 0.0
	var second_progress := 0.0
	for _frame in range(600):
		await physics_frame
		ambient._process(0.05)
		minimum_distance = minf(minimum_distance, first.position.distance_to(second.position))
		first_progress = maxf(first_progress, first.position.x - start.x)
		second_progress = maxf(second_progress, start.x + 110.0 - second.position.x)
		if first_progress > 75.0 and second_progress > 75.0:
			break
	if minimum_distance < 35.0 or first_progress <= 75.0 or second_progress <= 75.0:
		_fail("mob crossing stuck or overlapping: min=%.1f progress=%.1f/%.1f positions=%s/%s" % [minimum_distance, first_progress, second_progress, first.position, second.position])
		return
	print("AMBIENT MOB CROSSING PASS: min_distance=%.1f progress=%.1f/%.1f" % [minimum_distance, first_progress, second_progress])
	main.free()
	quit()


func _fail(message: String) -> void:
	push_error("AMBIENT MOB CROSSING FAIL: " + message)
	quit(1)
