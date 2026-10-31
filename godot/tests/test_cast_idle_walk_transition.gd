extends SceneTree

const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

# Body-colored rows, with thin top features excluded. This is a diagnostic;
# exact pixels below remain the stronger transition invariant.
func _body_size(image: Image, id: String) -> Vector2i:
	var rows: Array[int] = []
	var widest := 0
	for y in range(image.get_height()):
		var left := image.get_width()
		var right := -1
		for x in range(image.get_width()):
			var c := image.get_pixel(x, y)
			var body := c.a > 0.5 and c.r8 > 210 and c.g8 > 175 and c.b8 > 145
			if id == "usagi":
				body = body and c.b8 < 230
			elif id == "momonga":
				body = body and c.r8 > 225 and c.g8 > 225 and c.b8 > 225 and absi(c.r8 - c.b8) < 12
			elif id == "kurimanju":
				body = body and c.r8 > c.b8 + 15
			if body:
				left = mini(left, x)
				right = maxi(right, x)
		var width := maxi(0, right - left + 1)
		rows.append(width)
		widest = maxi(widest, width)
	var first := -1
	var last := -1
	for y in range(rows.size()):
		if rows[y] * 2 >= widest and widest > 0:
			if first < 0:
				first = y
			last = y
	return Vector2i(widest, last - first + 1) if first >= 0 else Vector2i.ZERO

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(5):
		await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	var checked := 0
	for index in range(world.agents.size()):
		var actor = world.agents[index]
		actor.set_physics_process(false)
		var startup_walks := {}
		for live in [false, true]:
			if live:
				world.cast.apply_codex_pet_walk_art(index)
			var frames: SpriteFrames = actor.sprite.sprite_frames
			for direction in DIRECTIONS:
				var idle: String = "idle_" + direction
				var walk: String = "walk_" + direction
				if not frames.has_animation(idle) or not frames.has_animation(walk) or frames.get_frame_count(idle) == 0 or frames.get_frame_count(walk) == 0:
					push_error("Missing transition %s %s live=%s" % [actor.behavior_profile.character_id, direction, live])
					quit(1)
					return
				var walk_images: Array = []
				for frame in range(frames.get_frame_count(walk)):
					walk_images.append(frames.get_frame_texture(walk, frame).get_image().get_data())
				if live and walk_images != startup_walks[direction]:
					push_error("Walk art changes on Live: %s %s" % [actor.behavior_profile.character_id, direction])
					quit(1)
					return
				startup_walks[direction] = walk_images
				var neutral := frames.get_frame_texture(walk, 0).get_image()
				var size := _body_size(neutral, String(actor.behavior_profile.character_id))
				if size == Vector2i.ZERO:
					push_error("Body measurement failed")
					quit(1)
					return
				print("BODY %s live=%s %s idle=walk %dx%d px" % [actor.behavior_profile.character_id, live, direction, size.x, size.y])
				var minimum := size
				var maximum := size
				for frame in range(frames.get_frame_count(walk)):
					var walk_size := _body_size(frames.get_frame_texture(walk, frame).get_image(), String(actor.behavior_profile.character_id))
					if walk_size == Vector2i.ZERO:
						push_error("Walk body measurement failed")
						quit(1)
						return
					minimum = Vector2i(mini(minimum.x, walk_size.x), mini(minimum.y, walk_size.y))
					maximum = Vector2i(maxi(maximum.x, walk_size.x), maxi(maximum.y, walk_size.y))
				print("WALK BODY %s live=%s %s width=%d..%d height=%d..%d px" % [actor.behavior_profile.character_id, live, direction, minimum.x, maximum.x, minimum.y, maximum.y])
				for frame in range(frames.get_frame_count(idle)):
					var standing := frames.get_frame_texture(idle, frame).get_image()
					# Pixel equality is stronger than a body bounding box: face and body,
					# including width and height without counting mane or ears, are identical.
					if standing.get_size() != neutral.get_size() or standing.get_data() != neutral.get_data():
						push_error("Idle/walk silhouette mismatch %s %s live=%s frame=%d" % [actor.behavior_profile.character_id, direction, live, frame])
						quit(1)
						return
				checked += 1
	print("CAST IDLE/WALK TRANSITION PASS: %d startup/Live directions" % checked)
	quit()
