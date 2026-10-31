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
	world.map_settings_path = "/private/tmp/ambient-signs-gui-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.map_switcher.apply_map_comparison(true)
	for _frame in range(8):
		await physics_frame
		world.ambient_villagers._process(0.1)
	for index in range(world.ambient_villagers.actors.size()):
		var resident = world.ambient_villagers.actors[index]
		resident.position = Vector2(850 + index * 90, 540)
		resident.assign_route(PackedVector2Array())
		resident.pause_remaining = 2.0
	world.camera_director.follow_selected = false
	world.camera.global_position = Vector2(985, 490)
	world.camera.zoom = Vector2(1.25, 1.25)
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	for _frame in range(4):
		await process_frame
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	var path := "/private/tmp/chiikawa-mob-signs-20261030.png"
	if image.save_png(path) != OK:
		push_error("GUI screenshot failed")
		quit(1)
		return
	print("AMBIENT SIGNS GUI CAPTURE: " + path)
	quit()
