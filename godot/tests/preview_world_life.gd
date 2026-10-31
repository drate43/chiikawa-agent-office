extends SceneTree

# Observe production life; only camera, map selector and provider polling are controlled.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	root.size = Vector2i(1152, 720)
	DisplayServer.window_set_size(root.size)
	var main = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/world-life-gui-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	main.get_node("CanvasLayer").hide()
	var output := ProjectSettings.globalize_path("res://../docs/images/captures/world/life_20261029/")
	DirAccess.make_dir_recursive_absolute(output)
	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded)
		var positions := {}
		var distances := {}
		for frame in range(900):
			await physics_frame
			world.camera.position = Vector2(world.world_size) / 2.0
			world.camera.zoom = Vector2.ONE * 0.5
			for actor in world.ambient_villagers.actors:
				if positions.has(actor): distances[actor] += positions[actor].distance_to(actor.position)
				else: distances[actor] = 0.0
				positions[actor] = actor.position
		world.camera.force_update_scroll()
		await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png(output + ("expanded" if expanded else "base") + ".png")
		print("WORLD LIFE GUI expanded=", expanded, " ambient_count=",world.ambient_villagers.actors.size(), " movement=",distances.values())
	print("WORLD LIFE GUI DONE: natural movement, map selector only; Live NOT_TESTED")
	quit()
