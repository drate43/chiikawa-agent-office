extends SceneTree

const CAPTURE_DIR := "res://../docs/images/captures/world/concepts/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Canon style preview requires GUI")
		quit(1)
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://canon_style_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	for spot in ["overview", "forest", "rest", "hamlet", "east_trail"]:
		if spot == "overview":
			world.camera.position = Vector2(world.world_size) / 2.0
		else:
			world.camera.position = world.ZONES[spot]
		world.camera.zoom = Vector2.ONE * (0.35 if spot == "overview" else 1.0)
		world.camera.reset_smoothing()
		world.camera.force_update_scroll()
		for _frame in range(3):
			await process_frame
		RenderingServer.force_draw()
		var capture: Image = root.get_texture().get_image()
		var path := ProjectSettings.globalize_path(CAPTURE_DIR + "village-canon-style-%s.png" % spot)
		if capture.get_size() != Vector2i(900, 600) or capture.save_png(path) != OK:
			push_error("Canon style capture failed: " + path)
			quit(1)
			return
	print("CANON STYLE GUI PASS: overview, forest, rest, hamlet and east trail")
	quit(0)
