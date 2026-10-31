extends SceneTree

const CAPTURE := "res://assets/candidates/village_exam_desk_v1/exam-desk-v1-gui.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Exam desk preview requires a GUI display")
		quit(1)
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	DisplayServer.window_set_position(Vector2i(-10000, -10000))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://exam_desk_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.day_night.set_phase(0.0)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.camera.position = world.ZONES.exam + Vector2(-80, -5)
	world.camera.zoom = Vector2.ONE * 2.0
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	world.cast.assign_agent_state(1, "testing")
	var actor = world.agents[1]
	var point = world.controllers[1].action_point
	actor.global_position = point.action_position
	actor._arrive()
	await create_timer(0.4).timeout
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var frame: Image = root.get_texture().get_image()
	var path := ProjectSettings.globalize_path(CAPTURE)
	if frame.get_size() != Vector2i(900, 600) or frame.save_png(path) != OK:
		push_error("Exam desk preview capture failed: " + path)
		quit(1)
		return
	print("EXAM DESK PREVIEW PASS: " + path)
	quit(0)
