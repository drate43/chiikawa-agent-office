extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("GUI rendering required")
		quit(1)
		return
	root.size = Vector2i(1100, 700)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/foraging-layout-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.camera_director.follow_selected = false
	for area in ["forest", "meadow", "riverside"]:
		world.camera.global_position = world.ZONES[area]
		world.camera.zoom = Vector2(1.8, 1.8)
		world.camera.reset_smoothing()
		world.camera.force_update_scroll()
		for _frame in range(8):
			await process_frame
		RenderingServer.force_draw()
		var path := "/private/tmp/chiikawa-%s-layout-20261030.png" % area
		if root.get_texture().get_image().save_png(path) != OK:
			push_error("Could not capture " + area)
			quit(1)
			return
		print("FORAGING LAYOUT GUI CAPTURE: " + path)
	quit(0)
