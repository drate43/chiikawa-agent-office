extends SceneTree

const CAPTURE_DIR := "res://../docs/images/captures/world/staff/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Armor staff preview requires a GUI display")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://armor_staff_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.map_switcher.apply_map_comparison(true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAPTURE_DIR))
	for id in ["labor_armor", "pochette_armor", "ramen_armor"]:
		var figure: Node2D = world.staff_npcs.figures[id].node
		world.camera.position = figure.position
		world.camera.zoom = Vector2.ONE * 2.0
		world.camera.reset_smoothing()
		world.camera.force_update_scroll()
		for _frame in range(4):
			await process_frame
		if not _capture(id + "-idle"):
			return
		world.staff_npcs.gesture(id)
		for _frame in range(24):
			await process_frame
		if not _capture(id + "-gesture"):
			return
	print("ARMOR STAFF GUI PASS: three candidate staff and gesture frames captured")
	quit(0)


func _capture(label: String) -> bool:
	RenderingServer.force_draw()
	var path := ProjectSettings.globalize_path(CAPTURE_DIR + label + "-1280x720.png")
	if root.get_texture().get_image().save_png(path) == OK:
		return true
	push_error("Armor staff capture failed: " + path)
	quit(1)
	return false
