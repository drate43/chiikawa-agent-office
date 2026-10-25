extends SceneTree

const IDS := ["chiikawa", "hachiware", "usagi"]
const STATES := ["planning", "testing", "coding"]
const ZONES := ["study", "exam", "meadow"]
const POINTS := ["StudyBook", "ExamDesk", "Weed"]
const ACTIONS := ["studying", "exam", "grass_pull"]
const CODING_SPRITES := ["grass_pull_N", "cheerful_grass_pull_S", "energetic_grass_pull_N"]
const SCREENSHOT := "/private/tmp/chiikawa-study-exam-gui.png"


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
	for phase in range(STATES.size()):
		var positions := {}
		for index in range(3):
			var controller = world.controllers[index]
			controller.dwell_remaining = 0.0
			world.cast.assign_agent_state(index, STATES[phase])
			var actor = world.agents[index]
			if controller.action_point == null or controller.action_point.kind != POINTS[phase]:
				_fail("Missing %s point for %s" % [STATES[phase], IDS[index]])
				return
			actor.route_index = maxi(0, actor.route.size() - 1)
			actor.global_position = controller.action_point.action_position
			actor._arrive()
		await physics_frame
		await create_timer(0.36).timeout
		for index in range(3):
			var actor = world.agents[index]
			var controller = world.controllers[index]
			var point = controller.action_point
			if actor.behavior_profile.character_id != IDS[index] or actor.task_state != STATES[phase] or controller.zone_name != ZONES[phase]:
				_fail("Wrong identity, state or zone: %s %s" % [IDS[index], STATES[phase]])
				return
			if actor.global_position.distance_to(point.action_position) > 2.0 or positions.has(point.interaction_id):
				_fail("Wrong position or shared slot: %s %s" % [IDS[index], STATES[phase]])
				return
			positions[point.interaction_id] = true
			if controller.behavior_state != "Working" or controller.current_action_type != ACTIONS[phase]:
				_fail("Action did not animate: %s %s state=%s animation=%s" % [IDS[index], STATES[phase], controller.behavior_state, actor.action_motion.current_animation])
				return
			if phase < 2 and (not actor.action_motion.is_playing() or not String(actor.action_motion.current_animation).contains(ACTIONS[phase])):
				_fail("Wrong study/exam motion: %s %s" % [IDS[index], actor.action_motion.current_animation])
				return
			if phase == 2 and String(actor.sprite.animation) != CODING_SPRITES[index]:
				_fail("Wrong coding sprite: %s %s" % [IDS[index], actor.sprite.animation])
				return
			world.input_router.select_agent(index)
			await process_frame
			var detail: String = world.monitor_panel.detail_view.detail.text
			var overview: String = world.overview_rows.get_child(index).text
			if not world.monitor_panel.visible or detail.find("활동: " + STATES[phase]) == -1 or detail.find(ZONES[phase]) == -1 or overview.find(STATES[phase]) == -1:
				_fail("Dashboard did not follow %s %s: %s" % [IDS[index], STATES[phase], detail])
				return
		if phase == 1:
			world.input_router.select_agent(1)
			world.camera.global_position = (world.agents[0].global_position + world.agents[1].global_position + world.agents[2].global_position) / 3.0
			world.camera.zoom = Vector2.ONE * 1.3
			await create_timer(0.2).timeout
			await process_frame
			await process_frame
			if root.get_texture().get_image().save_png(SCREENSHOT) != OK:
				_fail("Screenshot could not be saved")
				return
	print("STUDY EXAM GUI PASS: three characters, planning -> testing -> coding, positions, animations, dashboard; " + SCREENSHOT)
	quit(0)


func _fail(message: String) -> void:
	push_error("STUDY EXAM GUI FAIL: " + message)
	quit(1)
