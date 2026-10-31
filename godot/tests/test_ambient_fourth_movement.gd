extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/ambient-fourth-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.set_process(false)
	world.cast.set_process(false)
	for core in world.agents:
		core.hide()
	world.map_switcher.apply_map_comparison(true)
	var ambient = world.ambient_villagers
	for frame in range(5):
		await physics_frame
		ambient._process(0.1)
	if ambient.actors.size() != 4:
		push_error("fourth resident did not spawn")
		quit(1)
		return
	var actor = ambient.actors[3]
	var points: PackedVector2Array = ambient.circuits[actor]
	if points.size() < 2 or points[0].distance_to(points[1]) < 20.0:
		push_error("fourth resident needs two distinct safe points: %s" % [points])
		quit(1)
		return
	var visited_second := false
	var reached_distant := false
	var distance := 0.0
	var previous: Vector2 = actor.position
	for frame in range(3000):
		await physics_frame
		ambient._process(0.1)
		distance += previous.distance_to(actor.position)
		previous = actor.position
		if actor.position.distance_to(points[1]) <= 10.0:
			visited_second = true
		if visited_second and actor.position.distance_to(points[0]) >= 300.0 and distance >= 500.0:
			reached_distant = true
			break
	if not reached_distant:
		push_error("fourth resident failed long walk: points=%s position=%s visited_second=%s distance=%.2f" % [points, actor.position, visited_second, distance])
		quit(1)
		return
	print("FOURTH PASS: points=", points, " distance=", distance, " visited next point and walked 300px away")
	quit()
