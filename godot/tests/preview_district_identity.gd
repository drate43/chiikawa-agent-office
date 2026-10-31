extends SceneTree

const OUTPUT := "res://../docs/images/captures/world/district_identity_20261029/"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("District preview requires GUI rendering")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://district_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.set_process(false)
	world.cast.set_process(false)
	main.get_node("CanvasLayer").hide()
	for label in world.agent_labels + world.agent_badges:
		label.hide()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for spot in ["overview", "forest", "meadow", "study", "exam", "review", "battle", "rest", "central", "hamlet", "east_trail", "riverside", "expanded"]:
		if spot == "expanded":
			world.map_switcher.apply_map_comparison(true)
		var overview: bool = spot in ["overview", "expanded"]
		world.camera.position = Vector2(world.world_size) / 2.0 if overview else world.ZONES[spot]
		world.camera.zoom = Vector2.ONE * (minf(1280.0 / world.world_size.x, 720.0 / world.world_size.y) if overview else 1.0)
		world.camera.reset_smoothing()
		world.camera.force_update_scroll()
		for frame in range(3):
			await process_frame
		RenderingServer.force_draw()
		var path := ProjectSettings.globalize_path(OUTPUT + spot + ".png")
		if root.get_texture().get_image().save_png(path) != OK:
			push_error("District preview save failed: " + path)
			quit(1)
			return
	print("DISTRICT IDENTITY GUI CAPTURE PASS: base/expanded overviews and all eleven districts")
	quit(0)
