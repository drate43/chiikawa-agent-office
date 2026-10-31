extends SceneTree

const CAPTURE_DIR := "res://../docs/images/captures/world/staff/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		return _fail("GUI display required")
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://manager_assignment_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.camera_director.follow_selected = false
	world.explorer.follow_camera = false
	for _frame in range(6):
		await physics_frame
	var actor = world.agents[0]
	actor.controlled = false
	world.controllers[0].clear_assignment()
	actor.global_position = world.ZONES.rest
	world.camera.position = Vector2(660, 580)
	world.camera.zoom = Vector2.ONE * 1.25
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAPTURE_DIR))
	var armor = world.staff_npcs.figures.labor_armor.node
	var gestures: int = armor.gestures_played
	world.cast.assign_agent_state(0, "coding", true)
	var frames := 0
	while armor.gestures_played == gestures and frames < 900:
		await physics_frame
		frames += 1
	if armor.gestures_played != gestures + 1 or world.controllers[0].zone_name != "meadow":
		return _fail("Actor did not walk to the manager and continue to work")
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	for _frame in range(8):
		await process_frame
	world.camera.position = Vector2(470, 580)
	world.camera.zoom = Vector2.ONE
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	if not _capture("labor_armor-assignment-handoff"):
		return
	frames = 0
	while world.controllers[0].behavior_state != "Working" and frames < 900:
		await physics_frame
		frames += 1
	if world.controllers[0].behavior_state != "Working" or world.controllers[0].zone_name != "meadow":
		return _fail("Actor did not arrive at the assigned work")
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	for _frame in range(3):
		await process_frame
	world.camera.position = Vector2(470, 580)
	world.camera.zoom = Vector2.ONE
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	if not _capture("labor_armor-assignment-work"):
		return
	print("MANAGER ASSIGNMENT GUI PASS: walked to manager, gestured, continued to confirmed work")
	if OS.get_cmdline_user_args().has("--stay-open"):
		return
	quit(0)


func _capture(label: String) -> bool:
	RenderingServer.force_draw()
	var path := ProjectSettings.globalize_path(CAPTURE_DIR + label + "-1280x720.png")
	var image: Image = root.get_texture().get_image()
	if image.get_size() == Vector2i(1280, 720) and image.save_png(path) == OK:
		return true
	_fail("Capture failed: " + path)
	return false


func _fail(message: String) -> void:
	push_error("MANAGER ASSIGNMENT GUI FAIL: " + message)
	quit(1)
