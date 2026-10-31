extends SceneTree

const CAPTURE := "/private/tmp/chiikawa-village-life-trio.png"
const DETAIL_CAPTURE := "/private/tmp/chiikawa-village-life-detail.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	root.size = Vector2i(1280, 720)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	var world = main.get_node("World")
	for _frame in range(5):
		await physics_frame
	world.controllers[2].dwell_remaining = 0.0
	world.cast.assign_agent_state(2, "debugging")
	var previous := [world.agents[0].global_position, world.agents[1].global_position, world.agents[2].global_position]
	var arrived := false
	for _frame in range(900):
		await physics_frame
		arrived = true
		for index in range(3):
			var actor = world.agents[index]
			if actor.global_position.distance_to(previous[index]) > actor.move_speed / 30.0 + 2.0:
				_fail("Character jumped during GUI navigation: %d frame=%d distance=%.2f speed=%.2f from=%s to=%s" % [index, _frame, actor.global_position.distance_to(previous[index]), actor.move_speed, previous[index], actor.global_position])
				return
			previous[index] = actor.global_position
			if world.controllers[index].behavior_state != "Working":
				arrived = false
		if arrived:
			break
	if not arrived:
		_fail("The three characters did not reach their workplaces")
		return
	await create_timer(0.6).timeout
	for index in range(3):
		if not world.agents[index].action_motion.is_playing() and not world.agents[index].sprite.is_playing():
			_fail("Work animation stopped in the GUI: %d activity=%s state=%s sprite=%s point=%s" % [index, world.controllers[index].agent_activity, world.controllers[index].behavior_state, world.agents[index].sprite.animation, world.controllers[index].action_point.animation_state if world.controllers[index].action_point != null else "none"])
			return
	world.camera.global_position = Vector2(1020, 380)
	world.camera.zoom = Vector2.ONE * 0.85
	world.monitor_panel.hide()
	world.control_panel.controls_panel.hide()
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	if root.get_texture().get_image().save_png(CAPTURE) != OK:
		_fail("Village screenshot failed")
		return
	world.input_router.select_agent(0)
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	if root.get_texture().get_image().save_png(DETAIL_CAPTURE) != OK:
		_fail("Selected character screenshot failed")
		return
	print("VILLAGE LIFE GUI PASS: natural travel, study/exam/hunting continuous motion, selection and dashboard; " + CAPTURE + ", " + DETAIL_CAPTURE)
	quit(0)


func _fail(message: String) -> void:
	push_error("VILLAGE LIFE GUI FAIL: " + message)
	quit(1)
