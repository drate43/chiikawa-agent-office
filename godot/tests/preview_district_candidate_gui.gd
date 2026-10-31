extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("District candidate preview requires GUI rendering")
		quit(1)
		return
	var zone := OS.get_environment("CHIIKAWA_PREVIEW_ZONE")
	var image_path := OS.get_environment("CHIIKAWA_PREVIEW_IMAGE")
	var output_path := OS.get_environment("CHIIKAWA_PREVIEW_OUTPUT")
	if zone.is_empty() or image_path.is_empty() or output_path.is_empty():
		push_error("Set CHIIKAWA_PREVIEW_ZONE, CHIIKAWA_PREVIEW_IMAGE and CHIIKAWA_PREVIEW_OUTPUT")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/district-candidate-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.camera_director.follow_selected = false
	main.get_node("CanvasLayer").hide()
	if zone == "outer_living":
		world.map_switcher.apply_map_comparison(true)
	var image := Image.load_from_file(ProjectSettings.globalize_path(image_path))
	if image == null or image.is_empty():
		push_error("Cannot load candidate image: " + image_path)
		quit(1)
		return
	var scenery = world.get_node("DistrictScenery")
	var found := false
	for index in range(scenery.plates.size()):
		if scenery.plates[index].zone != zone:
			continue
		var plate: Dictionary = scenery.plates[index]
		plate.texture = ImageTexture.create_from_image(image)
		plate.draw = true
		if OS.get_environment("CHIIKAWA_PREVIEW_USE_BOUNDS") == "1":
			plate.rect = world.ZONE_INFO[zone].bounds
		scenery.plates[index] = plate
		found = true
		break
	if not found:
		push_error("Unknown district: " + zone)
		quit(1)
		return
	scenery.queue_redraw()
	world.camera.global_position = world.ZONES[zone]
	world.camera.zoom = Vector2.ONE * 1.15
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	for _frame in range(6):
		await process_frame
	RenderingServer.force_draw()
	if root.get_texture().get_image().save_png(output_path) != OK:
		push_error("Cannot save preview: " + output_path)
		quit(1)
		return
	print("DISTRICT CANDIDATE GUI PASS: ", zone, " → ", output_path)
	quit(0)
