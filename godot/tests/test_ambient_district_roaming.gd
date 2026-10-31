extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/ambient-district-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.set_process(false)
	world.cast.set_process(false)
	for core in world.agents:
		core.hide()
	var ambient = world.ambient_villagers
	for frame in range(8):
		await physics_frame
		ambient._process(0.1)
	var visited := [{}, {}]
	var distance := [0.0, 0.0]
	var previous := [ambient.actors[0].position, ambient.actors[1].position]
	for frame in range(5000):
		await physics_frame
		ambient._process(0.1)
		for index in range(2):
			var actor = ambient.actors[index]
			distance[index] += previous[index].distance_to(actor.position)
			previous[index] = actor.position
			for zone in ["rest", "hamlet", "forest", "study", "meadow"]:
				if world.ZONE_INFO[zone].bounds.has_point(actor.position):
					visited[index][zone] = true
		if visited[0].size() >= 2 or visited[1].size() >= 2:
			print("DISTRICT PASS: bounds visited=", visited, " distance=", distance, " frame=", frame)
			quit()
			return
	push_error("no resident entered two district bounds: visited=%s distance=%s positions=%s" % [visited, distance, previous])
	quit(1)
