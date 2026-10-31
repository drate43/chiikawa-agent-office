extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/ambient-startup-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded)
		var positions := {}
		var distances := {}
		for frame in range(900):
			await physics_frame
			for actor in world.ambient_villagers.actors:
				if positions.has(actor):
					distances[actor] += positions[actor].distance_to(actor.position)
				else:
					distances[actor] = 0.0
				positions[actor] = actor.position
		var expected := 4 if expanded else 2
		if distances.size() != expected:
			push_error("wrong ambient actor count: %s" % distances.size())
			quit(1)
			return
		for actor in distances:
			if distances[actor] <= 0.0:
				push_error("no movement in 900 frames: %s" % actor.name)
				quit(1)
				return
		print("STARTUP MOVEMENT expanded=", expanded, " distance=", distances.values())
	quit()
