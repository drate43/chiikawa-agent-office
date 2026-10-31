extends SceneTree

const CAPTURE_PATH := "res://../docs/images/captures/world/concepts/village-explorer-active.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Explorer preview requires a GUI display")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://explorer_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	main.find_child("VillageExplorerButton", true, false).pressed.emit()
	Input.action_press("move_right")
	Input.action_press("move_down")
	for _frame in range(25):
		await physics_frame
	Input.action_release("move_right")
	Input.action_release("move_down")
	for _frame in range(3):
		await process_frame
	RenderingServer.force_draw()
	var frame: Image = root.get_texture().get_image()
	var path := ProjectSettings.globalize_path(CAPTURE_PATH)
	if frame.get_size() != Vector2i(1280, 720) or frame.save_png(path) != OK:
		push_error("Explorer capture failed: " + path)
		quit(1)
		return
	print("VILLAGE EXPLORER GUI PASS: " + path)
	quit(0)
