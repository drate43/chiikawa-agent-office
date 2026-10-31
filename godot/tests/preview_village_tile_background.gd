extends SceneTree

const CAPTURE_DIR := "res://../docs/images/captures/world/concepts/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Tile background preview requires GUI")
		quit(1)
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://tile_background_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	for spot in ["overview", "forest", "rest"]:
		if spot == "overview":
			world.camera.position = Vector2(world.world_size) / 2.0
		elif spot == "forest":
			world.camera.position = world.ZONES.forest
		else:
			world.camera.position = world.ZONES.rest
		world.camera.zoom = Vector2.ONE * (0.35 if spot == "overview" else 1.0)
		world.camera.reset_smoothing()
		world.camera.force_update_scroll()
		for _frame in range(3):
			await process_frame
		RenderingServer.force_draw()
		var image: Image = root.get_texture().get_image()
		var path := ProjectSettings.globalize_path(CAPTURE_DIR + "village-tile-background-%s.png" % spot)
		if image.get_size() != Vector2i(900, 600) or image.save_png(path) != OK:
			push_error("Tile background capture failed: " + path)
			quit(1)
			return
	print("VILLAGE TILES GUI PASS: overview, forest and rest")
	quit(0)
