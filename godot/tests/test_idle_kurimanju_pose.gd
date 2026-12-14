extends "res://tests/test_idle_armor_requests_world.gd"

const Poses := preload("res://scripts/idle_game/idle_kurimanju_poses.gd")
const Geometry := preload("res://scripts/frame_geometry.gd")
const WALK := "res://assets/candidates/kurimanju_v1_walk_runtime/walk.res"
const FACINGS := {"S": Vector2.DOWN, "N": Vector2.UP, "E": Vector2.RIGHT, "W": Vector2.LEFT}


func _run() -> void:
	var village := _spawn()
	village.set_physics_process(false)
	var index: int = village.resident_states.find_custom(func(state: Dictionary): return state.id == "kurimanju")
	if index < 0:
		village.admit_resident("kurimanju")
		index = village.resident_states.find_custom(func(state: Dictionary): return state.id == "kurimanju")
	var actor: Node2D = village.resident_nodes[index]
	var current: SpriteFrames = actor.sprite.sprite_frames
	for direction in Poses.STANDING:
		var name := StringName("idle_"+direction)
		_check(current.get_frame_count(name)==4, "Blender idle breathes and blinks")
		for frame in 4:
			_check(current.get_frame_texture(name,frame).get_image().get_used_rect().end.y==114,"grounded idle")
		_check(current.get_frame_count("walk_"+direction)==8, "Blender walk has eight steps")
	_check(current.get_frame_count("clip_kurimanju_v1_sip_S")==8, "cup and exhale use Blender frames")
	for animation in current.get_animation_names():
		if not animation.begins_with("clip_") or not animation.ends_with("_S"):
			continue
		for frame in current.get_frame_count(animation):
			var image := current.get_frame_texture(animation, frame).get_image()
			var after_sip := animation == "clip_kurimanju_v1_sip_S" and frame in [5, 6]
			_check(_has_exhale(image) == after_sip, "%s[%d] reserves the exhale for the sip" % [animation, frame])
	# Keep the old fixed-cell checks on the original, still-supported local V1 fixture.
	actor.configure("kurimanju","쿠리만쥬",WALK,["kurimanju_v1_sip"])
	var normal: SpriteFrames = actor.sprite.sprite_frames
	var original := load(WALK) as SpriteFrames
	var capture := ""
	if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless":
		capture = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(capture)
		OS.set_environment("CHIIKAWA_WEATHER", "clear")
		village.environment_elapsed_offset = 200.0
		village._schedule_next_action(index, "rest")
		_check(_arrive(village, index, "rest"), "the comparison takes place at the reached rest spot")
		actor.show_cue("", 0.0)
		_frame_actor(village, actor)
	for direction: String in Poses.STANDING:
		var idle := StringName("idle_" + direction)
		var walk := StringName("walk_" + direction)
		var before := original.get_frame_texture(idle, 0).get_image()
		var after := normal.get_frame_texture(idle, 0).get_image()
		_check(before.get_data() == original.get_frame_texture(walk, 0).get_image().get_data(),
			direction + " old idle is pixel-identical to walk frame zero")
		_check(normal.get_frame_texture(idle, 0) is AtlasTexture, direction + " uses the dedicated standing cell")
		_check(after.get_size() == Vector2i(128, 128), direction + " stays on the 128px canvas")
		for frame in original.get_frame_count(walk):
			_check(normal.get_frame_texture(walk, frame).get_image().get_data() \
				== original.get_frame_texture(walk, frame).get_image().get_data(),
				direction + " retains walking texture " + str(frame))
		_check(original.get_animation_speed(walk) == normal.get_animation_speed(walk) \
			and original.get_animation_loop(walk) == normal.get_animation_loop(walk),
			direction + " retains the cadence and loop")
		if not FACINGS.has(direction):
			continue
		_check(_foot_tips(after) == [113, 113], direction + " both feet reach the same visible row")
		_check(_visible_pixels_equal(before, after, Rect2i(0, 0, 128, 96)),
			direction + " keeps the upper body and cup register")
		actor.play_action("rest", FACINGS[direction])
		_check(actor.sprite.animation == idle and _registration_ok(actor),
			direction + " uses a grounded idle with the existing pivot")
		if not capture.is_empty() and direction in ["S", "N"]:
			actor.sprite.sprite_frames = original
			actor.play_action("rest", FACINGS[direction])
			await _capture(capture, direction + "_old")
			actor.sprite.sprite_frames = normal
			actor.play_action("rest", FACINGS[direction])
			await _capture(capture, direction + "_new")
		actor.play_action("walk", FACINGS[direction])
		actor.sprite.set_frame_and_progress(2, 0.25)
		_check(actor.sprite.animation == walk and actor.sprite.frame == 2 and _registration_ok(actor),
			direction + " enters the genuine walking cycle at the same footprint")
		if not capture.is_empty() and direction in ["S", "N"]:
			for phase in range(4):
				actor.sprite.pause()
				actor.sprite.set_frame_and_progress(phase, 0.0)
				await _capture(capture, "%s_walk_%d" % [direction, phase])
		actor.play_action("rest", FACINGS[direction])
		_check(actor.sprite.animation == idle and _registration_ok(actor),
			direction + " restores the two-foot stance on stopping")
	_test_one_hand_sip(actor)
	_dispose(village)
	print("IDLE KURIMANJU POSE: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _has_exhale(image: Image) -> bool:
	# The exhale has a pink tongue in the center of the mouth, away from the cheeks.
	for y in range(74, 85):
		for x in range(59, 69):
			var color := image.get_pixel(x, y)
			if color.r8 > 220 and color.b8 > color.g8 + 10:
				return true
	return false


func _test_one_hand_sip(actor: Node2D) -> void:
	var can_boxes: Array[Rect2i] = []
	var images: Array[Image] = []
	var far_hand_box := Rect2i(89, 79, 14, 15)
	for phase in 6:
		var texture := Poses.sip_frame(phase)
		_check(texture != null and texture.get_size() == Vector2(128, 128), "sip phase %d is registered" % phase)
		if texture == null:
			return
		var image := texture.get_image()
		images.append(image)
		var can := _blue_can_bounds(image)
		can_boxes.append(can)
		_check(can.size == Vector2i(12, 9) and far_hand_box.position.x - can.end.x >= 23,
			"phase %d keeps an upright can and a clear gap to the free hand" % phase)
		_check(image.get_region(far_hand_box).get_data() == images[0].get_region(far_hand_box).get_data(),
			"phase %d keeps the free hand at the body edge" % phase)
	_check(can_boxes[1].position.y < can_boxes[0].position.y and can_boxes[1].position.x > can_boxes[0].position.x \
		and can_boxes[1].position.y < can_boxes[2].position.y and can_boxes[1].position.x > can_boxes[2].position.x,
		"the same can moves into the mouth and comes down")
	_check(can_boxes[3] == can_boxes[4] and can_boxes[4].end.x < can_boxes[2].end.x,
		"the can stays lowered through the tightened face and held exhale")
	var original: Image = actor.sprite.sprite_frames.get_frame_texture("clip_kurimanju_v1_sip_S", 3).get_image()
	var compressed_image := images[3]
	var exhale_image := images[4]
	for box: Rect2i in [Rect2i(47, 59, 11, 10), Rect2i(59, 59, 11, 12), Rect2i(57, 71, 14, 12)]:
		_check(original.get_region(box).get_data() != exhale_image.get_region(box).get_data(),
			"exhale changes the eye, nose or mouth region " + str(box))
	_check(compressed_image.get_region(Rect2i(47, 59, 34, 23)).get_data() \
		!= exhale_image.get_region(Rect2i(47, 59, 34, 23)).get_data(), "tightening is distinct from the held exhale")
	_check(_visible_pixels_equal(compressed_image, exhale_image, Rect2i(30, 83, 74, 34)),
		"the one-hand grip, free hand and feet keep their positions through the exhale")


func _blue_can_bounds(image: Image) -> Rect2i:
	var bounds := Rect2i()
	for y in range(66, 102):
		for x in range(30, 88):
			var c := image.get_pixel(x, y)
			if c.a > 0.5 and c.r8 < 150 and c.b8 > 170 and c.b8 > c.g8 + 22:
				var pixel := Rect2i(x, y, 1, 1)
				bounds = pixel if not bounds.has_area() else bounds.merge(pixel)
	return bounds


func _foot_tips(image: Image) -> Array[int]:
	var tips: Array[int] = [-1, -1]
	for y in range(108, 118):
		for x in range(40, 88):
			if image.get_pixel(x, y).a > 0.5:
				tips[0 if x < 64 else 1] = y
	return tips


func _visible_pixels_equal(before: Image, after: Image, region: Rect2i) -> bool:
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var left := before.get_pixel(x, y)
			var right := after.get_pixel(x, y)
			if maxf(left.a, right.a) >= 0.5 and left != right:
				return false
	return true


func _registration_ok(actor: Node2D) -> bool:
	return (actor.sprite.position + Vector2(Geometry.FOOT_PIVOT - Vector2(64, 64)) * actor.sprite.scale) \
		.is_equal_approx(Vector2(0, Geometry.AGENT_GROUND_SINK))


func _frame_actor(village: Node, actor: Node2D) -> void:
	var camera: Camera2D = village.camera_controller.camera
	camera.position = actor.position + Vector2(0, -42)
	camera.zoom = Vector2.ONE
	camera.position_smoothing_enabled = false
	camera.force_update_scroll()
	village.get_node("UI").hide()
	for other: Node2D in village.resident_nodes + village.background_mobs + village.neighborhood_passers:
		other.visible = other == actor


func _capture(directory: String, name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var rect := Rect2i(image.get_size() / 2 - Vector2i(76, 103), Vector2i(152, 176))
	var result := image.get_region(rect).save_png(directory.path_join(name + ".png"))
	_check(result == OK, name + " captured")
