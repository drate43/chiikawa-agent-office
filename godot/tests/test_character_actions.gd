extends SceneTree

const EXPECTED := ["grass_pull_N", "cheerful_grass_pull_S", "energetic_grass_pull_N"]
const FRAME_COUNTS := [4, 1, 4]
const IDS := ["chiikawa", "hachiware", "usagi"]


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
		var controller = world.controllers[index]
		controller.dwell_remaining = 0.0
		world.cast.assign_agent_state(index, "coding")
		var actor = world.agents[index]
		if controller.action_point == null or controller.action_point.kind != "Weed" or actor.behavior_profile.character_id != IDS[index]:
			_fail("Missing character-specific coding assignment: " + IDS[index])
			return
		actor.route_index = maxi(0, actor.route.size() - 1)
		actor.global_position = controller.action_point.action_position
		actor._arrive()
	var observed_actions := {}
	for _sample in range(90):
		await physics_frame
		for index in range(3):
			var controller = world.controllers[index]
			var sprite: AnimatedSprite2D = world.agents[index].sprite
			if controller.current_action_type == "grass_pull" and controller.current_animation == EXPECTED[index] and sprite.animation == EXPECTED[index]:
				observed_actions[index] = true
		if observed_actions.size() == 3:
			break
	for index in range(3):
		var actor = world.agents[index]
		var controller = world.controllers[index]
		var sprite: AnimatedSprite2D = actor.get_node("Sprite")
		if not observed_actions.has(index):
			_fail("Wrong coding action: " + IDS[index] + " / " + String(sprite.animation))
			return
		if (controller.action_point.visual_offset != Vector2.ZERO) != (index == 1):
			_fail("Front weed alignment or rear fallback is wrong: " + IDS[index])
			return
		if index == 1 and actor.action_motion.current_animation != "actions/cheerful_grass_pull":
			_fail("Front keypose has no character-specific pull motion")
			return
		if sprite.sprite_frames.get_frame_count(EXPECTED[index]) != FRAME_COUNTS[index]:
			_fail("Wrong frame count: " + IDS[index])
			return
		for frame in range(FRAME_COUNTS[index]):
			var image: Image = sprite.sprite_frames.get_frame_texture(EXPECTED[index], frame).get_image()
			if image.get_size() != Vector2i(160, 160) or image.get_pixel(0, 0).a > 0.0 or image.get_used_rect().end.y != 130 and index > 0:
				_fail("Frame size, alpha or feet baseline: " + IDS[index])
				return
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280, 720)
		var center := Vector2.ZERO
		for actor in world.agents.slice(0, 3):
			center += actor.global_position
		world.camera.global_position = center / 3.0
		world.camera.zoom = Vector2.ONE * 1.8
		world.control_panel.controls_panel.hide()
		world.monitor_panel.hide()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/private/tmp/chiikawa-three-character-actions.png")
	for index in range(3):
		var controller = world.controllers[index]
		controller.dwell_remaining = 0.0
		controller.action_point.motion_phase = 0.85
		world.cast.assign_agent_state(index, "testing")
		var actor = world.agents[index]
		if controller.action_point == null or controller.action_point.kind != "ExamDesk":
			_fail("Coding did not transition to Testing: " + IDS[index])
			return
		actor.route_index = maxi(0, actor.route.size() - 1)
		actor.global_position = controller.action_point.action_position
		actor._arrive()
	await physics_frame
	await create_timer(0.32).timeout
	for index in range(3):
		if world.controllers[index].current_action_type != "exam" or world.agents[index].active_action_point == null:
			_fail("Testing action did not start: " + IDS[index])
			return
	for state in ["idle", "completed"]:
		for index in range(3):
			var controller = world.controllers[index]
			controller.dwell_remaining = 0.0
			controller.action_point.motion_phase = 0.85
			world.cast.assign_agent_state(index, state)
			var actor = world.agents[index]
			if controller.action_point == null:
				_fail("No point for " + state + ": " + IDS[index])
				return
			actor.route_index = maxi(0, actor.route.size() - 1)
			actor.global_position = controller.action_point.action_position
			actor._arrive()
		await physics_frame
		await create_timer(0.32).timeout
		for index in range(3):
			var controller = world.controllers[index]
			if world.agents[index].task_state != state or controller.current_action_type != ("resting" if state == "idle" else "receive_reward"):
				_fail("State transition failed: " + state + " / " + IDS[index])
				return
		var low := [INF, INF, INF]
		var high := [-INF, -INF, -INF]
		for _frame in range(60):
			await physics_frame
			for index in range(3):
				var sprite: AnimatedSprite2D = world.agents[index].get_node("Sprite")
				var sample: float = sprite.rotation if state == "idle" else sprite.position.y
				low[index] = minf(low[index], sample)
				high[index] = maxf(high[index], sample)
		if high[2] - low[2] <= high[0] - low[0] or high[1] - low[1] <= high[0] - low[0]:
			_fail("Personality reactions are not distinct in " + state)
			return
		if DisplayServer.get_name() != "headless":
			var center := Vector2.ZERO
			for actor in world.agents.slice(0, 3):
				center += actor.global_position
			world.camera.global_position = center / 3.0
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/private/tmp/chiikawa-three-character-%s.png" % state)
	print("CHARACTER ACTIONS PASS: three identities, distinct coding frames, synchronized weeds, idle/completed transitions")
	quit(0)


func _fail(message: String) -> void:
	push_error("CHARACTER ACTIONS FAIL: " + message)
	quit(1)
