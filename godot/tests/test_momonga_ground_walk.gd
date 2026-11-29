extends SceneTree

const Resident := preload("res://scripts/idle_game/idle_resident.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(4):
		await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	var index := -1
	for i in range(world.agents.size()):
		if String(world.agents[i].behavior_profile.character_id) == "momonga":
			index = i
	if index < 0:
		return _fail("Momonga missing")
	for mode in ["startup", "Live pet override"]:
		if mode == "Live pet override":
			world.cast.apply_codex_pet_walk_art(index)
		var actor = world.agents[index]
		var frames: SpriteFrames = actor.sprite.sprite_frames
		for direction in ["E", "NE", "SE", "W", "NW", "SW"]:
			var name: String = "walk_" + direction
			if frames.get_frame_count(name) != 4 or frames.get_animation_speed(name) != 6.0:
				return _fail(mode + " did not select grounded four-frame gait")
			for f in range(4):
				var image := frames.get_frame_texture(name, f).get_image()
				var used := image.get_used_rect()
				if image.get_size() != Vector2i(160, 160) or used.position.x <= 0 or used.end.x >= 160 or used.position.y <= 0 or used.end.y >= 160:
					return _fail(mode + " clipped the body or tail")
				if absf(float(used.end.y) - 130.0) > 2.0:
					return _fail(mode + " did not preserve grounded baseline")
		if frames.get_frame_texture("walk_E", 0).get_image().get_data() == frames.get_frame_texture("walk_E", 1).get_image().get_data():
			return _fail("walk frame did not change")
	var resident := Resident.new()
	root.add_child(resident)
	resident.configure("momonga", "모몽가", "res://assets/candidates/momonga_v1_walk_runtime/walk.res", ["grass_pull"])
	var idle_frames := resident.sprite.sprite_frames
	var side_duration := idle_frames.get_frame_count("walk_E") / idle_frames.get_animation_speed("walk_E")
	var side_height := idle_frames.get_frame_texture("walk_E", 0).get_image().get_used_rect().size.y
	for direction in ["walk_N", "walk_S"]:
		var count := idle_frames.get_frame_count(direction)
		var duration := count / idle_frames.get_animation_speed(direction)
		if count != 2 or not is_equal_approx(duration, side_duration):
			return _fail("idle village vertical gait must preserve two drawings and the side cycle duration")
		for frame in count:
			var body := idle_frames.get_frame_texture(direction, frame).get_image().get_used_rect()
			if body.end.y != 130 or absi(body.size.y - side_height) > 4:
				return _fail("idle village vertical gait lost foot contact or size consistency")
	print("MOMONGA GROUND WALK PASS: startup and Live override, six side directions, four frames, tail bounds and foot baseline")
	quit(0)

func _fail(message: String) -> void:
	push_error("MOMONGA GROUND WALK FAIL: " + message)
	quit(1)
