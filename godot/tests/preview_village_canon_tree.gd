extends SceneTree

const CAPTURE_PATH := "res://../docs/images/captures/world/concepts/village-canon-style-tree-v1.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Tree preview requires GUI")
		quit(1)
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://canon_tree_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.camera.position = world.ZONES.forest
	world.camera.zoom = Vector2.ONE
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	for _frame in range(3):
		await process_frame
	RenderingServer.force_draw()
	var capture: Image = root.get_texture().get_image()
	var path := ProjectSettings.globalize_path(CAPTURE_PATH)
	if capture.get_size() != Vector2i(900, 600) or capture.save_png(path) != OK:
		push_error("Tree preview capture failed: " + path)
		quit(1)
		return
	print("CANON STYLE TREE GUI PASS: " + path)
	quit(0)
