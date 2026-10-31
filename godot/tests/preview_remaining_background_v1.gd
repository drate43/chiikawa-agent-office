extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Village background preview requires GUI")
		quit(1)
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://remaining_background_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	for zone in ["central", "rest"]:
		world.camera.position = world.ZONES[zone]
		world.camera.zoom = Vector2.ONE * 2.0
		world.camera.reset_smoothing()
		world.camera.force_update_scroll()
		for _frame in range(5):
			await process_frame
		RenderingServer.force_draw()
		var path := ProjectSettings.globalize_path("res://../docs/images/captures/world/concepts/village-%s-remaining-v4-900x600.png" % zone)
		if root.get_texture().get_image().save_png(path) != OK:
			push_error("Background capture failed: " + path)
			quit(1)
			return
	print("REMAINING BACKGROUND GUI PASS")
	quit(0)
