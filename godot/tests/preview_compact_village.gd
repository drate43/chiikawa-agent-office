extends SceneTree

const CAPTURE_DIR := "res://../docs/images/captures/world/map/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Compact village preview requires a GUI display")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://compact_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAPTURE_DIR))
	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded)
		world.camera.position = Vector2(world.world_size) / 2.0
		world.camera.zoom = Vector2.ONE * minf(1280.0 / world.world_size.x, 720.0 / world.world_size.y)
		world.camera.reset_smoothing()
		world.camera.force_update_scroll()
		for _frame in range(3):
			await process_frame
		RenderingServer.force_draw()
		var image: Image = root.get_texture().get_image()
		var label := "expanded" if expanded else "base"
		var path := ProjectSettings.globalize_path(CAPTURE_DIR + "village-compact-%s-v15-1280x720.png" % label)
		if image.get_size() != Vector2i(1280, 720) or image.save_png(path) != OK:
			push_error("Compact village capture failed: " + path)
			quit(1)
			return
	print("COMPACT VILLAGE GUI PASS: base and expanded captures")
	quit(0)
