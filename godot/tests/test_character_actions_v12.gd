extends SceneTree

const IDS := ["chiikawa", "hachiware", "usagi"]
const STYLES := ["cautious", "cheerful", "energetic"]
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const ACTIONS := {"debugging": ["TrainingMonster", "hunting", "attack"], "planning": ["StudyBook", "studying", "page_turn"], "testing": ["ExamDesk", "exam", "writing"]}


func _initialize() -> void:
	# These checks cover the Godot prop/tween and candidate-manifest motions; contract clips (temporary v1 art included) replace them, so search only approved clips.
	preload("res://scripts/action_clips.gd").set_roots(["res://assets/generated/"])
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	var world = main.get_node("World")
	for _frame in range(5):
		await physics_frame
	for index in range(3):
		var initial := "testing" if index == 1 else "planning"
		if world.controllers[index].agent_activity != initial or world.agents[index].task_state != initial:
			_fail("Wrong initial study/exam demo state: " + IDS[index])
			return
	if DisplayServer.get_name() != "headless":
		for index in range(3):
			var actor = world.agents[index]
			var point = world.controllers[index].action_point
			actor.global_position = point.action_position
			actor._arrive()
		await create_timer(0.36).timeout
		root.size = Vector2i(1280, 720)
		world.camera.global_position = (world.agents[0].global_position + world.agents[1].global_position + world.agents[2].global_position) / 3.0
		world.camera.zoom = Vector2.ONE * 1.3
		world.control_panel.controls_panel.hide()
		world.monitor_panel.hide()
		await create_timer(0.2).timeout
		await process_frame
		await process_frame
		if root.get_texture().get_image().save_png("/private/tmp/chiikawa-study-exam-trio.png") != OK:
			_fail("Initial trio screenshot could not be saved")
			return
	var visible_heights := []
	# Usagi is sized by head width, not body height (docs/CAST_SCALE_CONSISTENCY_2026-10-29.md); test_usagi_scale_consistency and test_all_cast_walk_scale_consistency pin it.
	for actor in world.agents.slice(0, 2):
		var idle_frame: Texture2D = actor.sprite.sprite_frames.get_frame_texture("idle_S", 0)
		# display_scale, not sprite.scale: sprite.scale follows the clip playing right now (a walk_N clip scales 0.935), which depends on the first step's direction
		visible_heights.append(float(FrameGeometry.body_height(idle_frame.get_image())) * actor.display_scale)
	# The Chiikawa front is the standing pose of its registered runtime walk build (v2 art since 2026-10-25).
	var registered: SpriteFrames = world.CHARACTER_CAST[0].walk
	if not registered.has_animation("idle_S"):
		_fail("Chiikawa runtime walk has no standing front")
		return
	var front_image: Image = registered.get_frame_texture("idle_S", 0).get_image()
	var active_front: Image = world.agents[0].sprite.sprite_frames.get_frame_texture("idle_S", 0).get_image()
	if front_image.get_size() != Vector2i(128, 128) or active_front.get_size() != Vector2i(160, 160):
		_fail("Chiikawa front differs from its registered runtime walk")
		return
	for y in range(128):
		for x in range(128):
			var expected_pixel := front_image.get_pixel(x, y)
			var actual_pixel := active_front.get_pixel(x + 16, y + 16)
			if expected_pixel.a > 0.5 and not expected_pixel.is_equal_approx(actual_pixel):
				_fail("Runtime padding changed opaque front pixels")
				return
	if visible_heights.max() / visible_heights.min() > 1.03:
		_fail("Character body height mismatch: " + str(visible_heights))
		return
	var capture_only := OS.get_environment("CHI_ACTION_CAPTURE_ONLY")
	for activity in ACTIONS:
		if not capture_only.is_empty() and activity != capture_only:
			continue
		var seen_markers := {}
		var reserved_points := {}
		for index in range(3):
			var actor = world.agents[index]
			var controller = world.controllers[index]
			var previous_activity: String = actor.task_state
			controller.dwell_remaining = 0.0
			world.cast.assign_agent_state(index, activity)
			if activity == "testing" and capture_only.is_empty() and previous_activity != "planning":
				_fail("Planning did not transition directly to testing: " + IDS[index])
				return
			if actor.behavior_profile.character_id != IDS[index] or controller.action_point == null or controller.action_point.kind != ACTIONS[activity][0]:
				_fail("Wrong assignment: " + IDS[index] + " " + activity)
				return
			if reserved_points.has(controller.action_point.interaction_id):
				_fail("Study/exam slot collision: " + activity)
				return
			reserved_points[controller.action_point.interaction_id] = true
			controller.action_point.action_marker.connect(func(interaction_id: String, marker: String) -> void: seen_markers[interaction_id + marker] = true)
			if activity == "testing" and index == 0:
				controller.apply_verified_test_result("failed", 7)
				if controller.pending_test_result != "failed":
					_fail("Fast test result was not queued during travel")
					return
			actor.route_index = actor.route.size() - 1
			actor.global_position = controller.action_point.action_position
			actor._arrive()
		await physics_frame
		await create_timer(0.36).timeout
		for index in range(3):
			var actor = world.agents[index]
			var controller = world.controllers[index]
			var expected: String = "actions/" + STYLES[index] + "_" + ACTIONS[activity][1]
			var expected_stage: String = "actions/" + STYLES[index] + "_" + ("exam_fail" if activity == "testing" and index == 0 else ACTIONS[activity][1] + "_" + actor.last_action_marker)
			if controller.behavior_state != ("Reacting" if activity == "testing" and index == 0 else "Working") or controller.current_animation != ("exam_failed" if activity == "testing" and index == 0 else expected) or actor.action_motion.current_animation != expected_stage:
				_fail("Missing distinct motion: %s %s state=%s current=%s player=%s" % [IDS[index], activity, controller.behavior_state, controller.current_animation, actor.action_motion.current_animation])
				return
			if not actor.action_motion.is_playing() or controller.action_point.animation_state != "working":
				_fail("Motion or prop did not start: " + IDS[index] + " " + activity)
				return
		if activity == "testing":
			for actor in world.agents.slice(1, 3):
				if actor.reaction_kind in ["test_passed", "test_failed"]:
					_fail("Exam result inferred without an event")
					return
			if world.agents[0].reaction_kind != "test_failed" or world.controllers[0].current_animation != "exam_failed":
				_fail("Explicit test failure did not reach actor")
				return
			world.controllers[0].apply_verified_test_result("passed", 7)
			if world.agents[0].reaction_kind != "test_failed":
				_fail("Duplicate result changed exam response")
				return
		if DisplayServer.get_name() != "headless":
			root.size = Vector2i(1280, 720)
			var center := Vector2.ZERO
			for actor in world.agents.slice(0, 3):
				center += actor.global_position
			world.camera.global_position = center / 3.0
			world.camera.zoom = Vector2.ONE * 1.3
			world.control_panel.controls_panel.hide()
			world.monitor_panel.hide()
			await create_timer(0.2).timeout
			await process_frame
			await process_frame
			root.get_texture().get_image().save_png("/private/tmp/chiikawa-v12-%s.png" % activity)
		await create_timer(0.9).timeout
		for index in range(3):
			var actor = world.agents[index]
			if not seen_markers.has(world.controllers[index].action_point.interaction_id + ACTIONS[activity][2]):
				_fail("Prop marker did not reach " + IDS[index] + " " + activity + ": " + actor.last_action_marker)
				return
			if not (activity == "testing" and index == 0):
				var active_stage: String = "actions/" + STYLES[index] + "_" + ACTIONS[activity][1] + "_" + actor.last_action_marker
				var signature: bool = actor.UNIQUE_POSES.has(actor.unique_action) and actor.unique_action_remaining > 0.0
				if actor.action_motion.current_animation != active_stage and not signature:
					_fail("Motion lost prop timing: " + IDS[index] + " " + activity + " " + actor.action_motion.current_animation)
					return
		if activity == "debugging":
			var hunting_actor = world.agents[0]
			var hunting_controller = world.controllers[0]
			if hunting_actor.facing != "S" or hunting_actor.sprite.animation != &"idle_S" or hunting_controller.zone_name != "battle":
				_fail("Chiikawa hunting lost its front pose or battle zone")
				return
			world.cast.assign_agent_state(0, "coding")
			if hunting_controller.agent_activity != "coding" or hunting_actor.task_state != "debugging":
				_fail("A new activity was not observed while finishing the hunting dwell")
				return
			hunting_controller.dwell_remaining = 0.0
			hunting_controller._process(0.01)
			if hunting_actor.task_state != "coding" or hunting_controller.zone_name != "meadow" or hunting_actor.action_motion.is_playing():
				_fail("Chiikawa did not leave hunting for the next activity")
				return
	if capture_only.is_empty():
		var exam_point = world.controllers[0].action_point
		world.controllers[0].dwell_remaining = 0.0
		world.cast.assign_agent_state(0, "coding")
		if world.agents[0].task_state != "coding" or world.controllers[0].action_point.kind != "Weed" or exam_point.reserved_by != -1:
			_fail("Testing did not release the exam desk for coding")
			return
		var other_exam_point = world.controllers[1].action_point
		world.controllers[1].dwell_remaining = 0.0
		world.cast.assign_agent_state(1, "idle")
		if world.agents[1].task_state != "idle" or world.controllers[1].action_point.kind != "RestSpot" or other_exam_point.reserved_by != -1:
			_fail("Testing did not release the exam desk for idle")
			return
	for index in range(3):
		world.controllers[index].dwell_remaining = 0.0
		world.cast.assign_agent_state(index, "idle")
		if world.agents[index].action_motion.is_playing():
			_fail("Motion continued after leaving action")
			return
	print("CHARACTER V1.2 PASS: three character motions, hunting/study/exam props and markers, explicit exam result, idle interruption")
	quit(0)


func _fail(message: String) -> void:
	push_error("CHARACTER V1.2 FAIL: " + message)
	quit(1)
