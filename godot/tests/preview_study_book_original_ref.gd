extends SceneTree

const CAPTURE := "res://../docs/images/captures/activities/study/original-reference-book.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Study book preview requires a GUI display")
		quit(1)
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://study_book_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.camera.position = world.ZONES.study + Vector2(-80, 0)
	world.camera.zoom = Vector2.ONE * 2.4
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var frame: Image = root.get_texture().get_image()
	var path := ProjectSettings.globalize_path(CAPTURE)
	if frame.get_size() != Vector2i(900, 600) or frame.save_png(path) != OK:
		push_error("Study book preview capture failed: " + path)
		quit(1)
		return
	print("STUDY BOOK PREVIEW PASS: " + path)
	quit(0)
