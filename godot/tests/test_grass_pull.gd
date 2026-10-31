extends SceneTree

const ACTION_MANIFEST := preload("res://scripts/character_action_manifest.gd")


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
	for _frame in range(5):
		await physics_frame
	var world = main.get_node("World")
	var actor = world.agents[0]
	var controller = world.controllers[0]
	world.cast.assign_agent_state(0, "coding")
	var weed = controller.action_point
	if weed == null or weed.kind != "Weed":
		_fail("Coding has no reserved weed")
		return
	actor.global_position = weed.action_position
	actor.assign_task("coding", PackedVector2Array())
	await physics_frame
	await create_timer(0.9).timeout
	var sprite: AnimatedSprite2D = actor.get_node("Sprite")
	if sprite.animation != &"grass_pull_N" or sprite.sprite_frames.get_frame_count("grass_pull_N") != 4:
		_fail("The rear-facing candidate action did not start: sprite=%s state=%s facing=%s route=%s action=%s" % [sprite.animation, controller.behavior_state, actor.facing, actor.route.size(), controller.current_animation])
		return
	for frame_index in range(4):
		var image: Image = sprite.sprite_frames.get_frame_texture("grass_pull_N", frame_index).get_image()
		if image.get_size() != Vector2i(160, 160) or image.get_pixel(0, 0).a > 0.0:
			_fail("Candidate frame has wrong size or alpha")
			return
	if sprite.sprite_frames.get_frame_texture("grass_pull_N", 0).get_image().get_data() == sprite.sprite_frames.get_frame_texture("grass_pull_N", 1).get_image().get_data():
		_fail("Grip pose is identical to ready pose")
		return
	if actor.last_action_marker != "contact" or weed.motion_phase <= 0.0:
		_fail("Contact marker and weed motion are not synchronized")
		return
	# A living weed depletes right after its first pull and the actor walks to the next one in the
	# same frame, so sample the actor when the pull marker is emitted (the actor's handler runs first).
	var pull_sample := {}
	weed.action_marker.connect(func(_id: String, marker: String) -> void:
		if marker == "pull" and pull_sample.is_empty():
			pull_sample.merge({"marker": actor.last_action_marker, "animation": controller.current_animation, "type": controller.current_action_type, "position": actor.global_position})
	)
	await create_timer(0.58).timeout
	if pull_sample.get("marker") != "pull" or pull_sample.get("animation") != "grass_pull_N":
		_fail("Pull marker did not reach the actor")
		return
	if pull_sample.type != "grass_pull" or actor.action_manifest.character_id != "chiikawa":
		_fail("Character action manifest or activity mapping was not applied")
		return
	if pull_sample.position.distance_to(weed.action_position) > 18.0 or pull_sample.position.distance_to(weed.global_position) > 70.0:
		_fail("Actor drifted from the weed: actor=%s stand=%s weed=%s" % [pull_sample.position, weed.action_position, weed.global_position])
		return
	# The pulled weed is depleted; continue the interruption checks on the next reserved weed.
	weed = controller.action_point
	if weed == null or weed.kind != "Weed" or weed.reservation_state != "occupied":
		_fail("Coding did not continue at the next living weed")
		return
	actor.global_position = weed.action_position
	actor.assign_task("coding", PackedVector2Array())
	await physics_frame
	await create_timer(0.9).timeout
	if weed.animation_state != "working" or controller.current_animation != "grass_pull_N":
		_fail("The next weed did not start the rear-facing pull")
		return
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(900, 600)
		world.camera.global_position = actor.global_position
		world.camera.zoom = Vector2.ONE * 1.5
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/private/tmp/chiikawa-grass-pull-candidate.png")
	controller.dwell_remaining = 0.0
	weed.motion_phase = 0.2
	controller.request_activity("testing", true)
	if controller.agent_activity != "testing" or controller.pending_activity != "testing" or controller.action_point != weed:
		_fail("Immediate activity update interrupted the visible grass pull")
		return
	weed.motion_phase = 0.85
	controller._process(0.02)
	if controller.action_point == weed or controller.current_animation != "walk":
		_fail("Finished grass pull did not transition to the next activity")
		return
	controller.clear_assignment()
	await physics_frame
	if actor.active_action_point != null or sprite.animation == &"grass_pull_N" or weed.animation_state != "idle":
		_fail("The action did not stop after release: bound=%s sprite=%s weed=%s" % [actor.active_action_point != null, sprite.animation, weed.animation_state])
		return
	var replacement: CharacterBody2D = load("res://scenes/mock_agent.tscn").instantiate()
	var replacement_frames := SpriteFrames.new()
	replacement_frames.add_animation("grass_pull_N")
	var rear_pose: Texture2D = sprite.sprite_frames.get_frame_texture("idle_N", 0)
	for _frame in range(4):
		replacement_frames.add_frame("grass_pull_N", rear_pose)
	replacement_frames.add_animation("studying_N")
	replacement_frames.add_frame("studying_N", rear_pose)
	var replacement_manifest = ACTION_MANIFEST.new()
	replacement_manifest.character_id = "chiikawa"
	replacement_manifest.action_frames = replacement_frames
	replacement_manifest.animations = {"grass_pull_N": "grass_pull_N", "studying_N": "studying_N"}
	replacement.action_manifest = replacement_manifest
	root.add_child(replacement)
	if replacement.grass_animation != "grass_pull_N" or replacement.get_node("Sprite").sprite_frames.get_frame_count("grass_pull_N") != 4:
		_fail("Character-specific SpriteFrames action was not loaded")
		return
	replacement.task_state = "planning"
	replacement.facing = "N"
	weed.animation_state = "working"
	replacement.bind_action_point(weed, "studying")
	replacement._physics_process(0.01)
	if replacement.get_node("Sprite").animation != &"studying_N":
		_fail("Manifest action other than grass pull did not play")
		return
	replacement.queue_free()
	# A front pose is optional. Exercise its route with an in-memory test frame only.
	var front_frames := SpriteFrames.new()
	front_frames.add_animation("grass_pull_S")
	front_frames.add_frame("grass_pull_S", sprite.sprite_frames.get_frame_texture("idle_S", 0))
	var front_manifest = ACTION_MANIFEST.new()
	front_manifest.character_id = "chiikawa"
	front_manifest.action_frames = front_frames
	front_manifest.animations = {"grass_pull_S": "grass_pull_S"}
	actor.action_manifest = front_manifest
	actor.behavior_profile = actor.behavior_profile.duplicate(true)
	actor.behavior_profile.available_animations.append("grass_pull_S")
	sprite.sprite_frames.add_animation("grass_pull_S")
	sprite.sprite_frames.add_frame("grass_pull_S", front_frames.get_frame_texture("grass_pull_S", 0))
	controller.action_point = weed
	controller._on_arrived("coding")
	if actor.facing != "S":
		_fail("A supplied front keypose did not select the front direction")
		return
	actor.task_state = "coding"
	weed.animation_state = "working"
	actor.bind_action_point(weed, "grass_pull")
	actor._physics_process(0.01)
	if sprite.animation != &"grass_pull_S" or actor.action_motion.current_animation != "actions/cautious_grass_pull":
		_fail("Front keypose and pull motion did not start together")
		return
	print("GRASS PULL PASS: four candidate frames, contact/pull markers, weed sync, release")
	quit(0)


func _fail(message: String) -> void:
	push_error("GRASS PULL FAIL: " + message)
	quit(1)
