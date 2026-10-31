extends SceneTree

const CAPTURE_DIR := "res://../docs/images/captures/world/concepts/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("ROAD STAMP PREVIEW requires a GUI display")
		quit(1)
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://road_stamp_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded)
		world.camera.position = Vector2(world.world_size) / 2.0
		world.camera.zoom = Vector2.ONE * minf(900.0 / world.world_size.x, 600.0 / world.world_size.y)
		world.camera.reset_smoothing()
		world.camera.force_update_scroll()
		await process_frame
		RenderingServer.force_draw()
		var frame: Image = root.get_texture().get_image()
		var label := "expanded" if expanded else "base"
		var prefix := OS.get_environment("CHIIKAWA_ROAD_CAPTURE_PREFIX")
		if prefix.is_empty():
			prefix = "village-road-stamp-v1"
		var path := ProjectSettings.globalize_path(CAPTURE_DIR + "%s-%s.png" % [prefix, label])
		if frame.get_size() != Vector2i(900, 600) or frame.save_png(path) != OK:
			push_error("ROAD STAMP PREVIEW capture failed: " + path)
			quit(1)
			return
	print("ROAD STAMP PREVIEW PASS: 2048×1152 and 2560×1440 GUI captures")
	quit(0)
