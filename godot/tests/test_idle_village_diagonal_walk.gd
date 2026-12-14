extends SceneTree

const Resident := preload("res://scripts/idle_game/idle_resident.gd")
const CastArt := preload("res://scripts/cast_art.gd")
const Geometry := preload("res://scripts/frame_geometry.gd")
const HEADINGS := {
	"NE": Vector2(1, -1), "SE": Vector2(1, 1), "SW": Vector2(-1, 1), "NW": Vector2(-1, -1),
}
const CENTERED_CONTACT := {
	"shisa": ["NE", "NW", "SE", "SW"], "kani": ["SE", "SW"], "rakko": ["NW", "SE", "SW"],
	"kurimanju": ["NW", "SE", "SW"], "momonga": ["NE", "NW", "SE", "SW"],
}
const SHALLOW_VIEWS := {
	"rakko": ["SE"], "kurimanju": ["SE", "SW"],
}

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var roster: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/roster_additions.json"))
	for definition: Dictionary in roster.residents:
		var actor := Resident.new()
		root.add_child(actor)
		actor.configure(definition.id, definition.name, definition.walk, [], {}, null, definition.action_index)
		var frames: SpriteFrames = actor.sprite.sprite_frames
		_check_profiles(definition.id, frames)
		for direction in HEADINGS:
			var animation := StringName("walk_" + direction)
			var side := &"walk_E" if HEADINGS[direction].x > 0 else &"walk_W"
			actor.play_action("walk",HEADINGS[direction])
			_expect(actor.sprite.animation == animation and not actor.sprite.flip_h,
				"%s uses the authored %s view" % [definition.id,direction])
			_expect(frames.get_frame_count(animation)==8 and is_equal_approx(_period(frames,animation),_period(frames,side)),
				"eight-frame walk maintains cadence")
			for i in 8:
				var img := frames.get_frame_texture(animation,i).get_image()
				var bounds := img.get_used_rect()
				_expect(bounds.position.x >= 2 and bounds.end.x <= img.get_width() - 2 and bounds.position.y >= 2,
					"%s %s frame %d keeps the silhouette inside the canvas" % [definition.id,direction,i])
				_expect(bounds.end.y == Geometry.FOOT_PIVOT.y and img.get_data()!=frames.get_frame_texture(side,i).get_image().get_data(),
					"%s %s frame %d is grounded and distinct from profile" % [definition.id,direction,i])
		# The separate V1 fixtures still exercise the fallback for reused profile frames.
		actor.queue_free()
		actor = Resident.new()
		root.add_child(actor)
		actor.configure(definition.id,definition.name,"res://assets/candidates/%s_v1_walk_runtime/walk.res" % definition.id,[])
		await _check_resident(actor)
		actor.queue_free()
	var authored := SpriteFrames.new()
	authored.add_animation("walk_E")
	authored.add_frame("walk_E", _solid_frame(Color.RED))
	authored.add_animation("walk_NE")
	var unique := _solid_frame(Color.BLUE)
	authored.add_frame("walk_NE", unique)
	_expect(CastArt.apply_village_diagonal_fallbacks(authored, "kani").is_empty()
		and authored.get_frame_texture("walk_NE", 0) == unique, "preserve a dedicated diagonal")
	for message in failures:
		push_error(message)
	print("IDLE VILLAGE DIAGONAL WALK: ", "PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)


func _check_profiles(id: String, frames: SpriteFrames) -> void:
	for motion in ["idle", "walk"]:
		for i in frames.get_frame_count(motion + "_N"):
			if id == "shisa":
				var back := frames.get_frame_texture(motion + "_N", i).get_image()
				# Below the mane the only orange area is the curl at the base of the back.
				var body := back.get_used_rect()
				var left := back.get_width()
				var right := -1
				for y in range(body.position.y + roundi(body.size.y * .72), body.end.y):
					for x in range(body.position.x, body.end.x):
						var pixel := back.get_pixel(x, y)
						if pixel.a > .8 and pixel.r > .83 and pixel.g < .74 and pixel.b < .58:
							left = mini(left, x)
							right = maxi(right, x)
				_expect(right > left and absf((right + left + 1) * .5 - Geometry.FOOT_PIVOT.x) <= body.size.x * .08,
					"Shisa's rear curl stays near the centre in %s frame %d" % [motion, i])
			elif id == "momonga":
				var east := frames.get_frame_texture(motion + "_E", i).get_image()
				var west := frames.get_frame_texture(motion + "_W", i).get_image()
				var span := _cheek_width(east)
				_expect(span > 0 and absi(span - _cheek_width(west)) <= 2,
					"Momonga's tail leaves both cheeks equally visible in %s frame %d" % [motion, i])


func _cheek_width(image: Image) -> int:
	var body := image.get_used_rect()
	# Count the white fill, not the span to an isolated bright pixel on a tail hatch.
	var widest := 0
	for y in range(body.position.y + roundi(body.size.y * .28), body.position.y + roundi(body.size.y * .66)):
		var white := 0
		for x in range(body.position.x, body.end.x):
			var pixel := image.get_pixel(x, y)
			if pixel.a > .8 and pixel.r > .94 and pixel.g > .94 and pixel.b > .94:
				white += 1
		widest = maxi(widest, white)
	return widest



func _check_resident(actor: Node2D) -> void:
	var id: String = actor.character_id
	var sprite: AnimatedSprite2D = actor.sprite
	var frames := sprite.sprite_frames
	actor.position = Vector2(200, 300)
	var start := actor.position
	for direction: String in HEADINGS:
		var heading: Vector2 = HEADINGS[direction]
		var side := &"walk_E" if heading.x > 0.0 else &"walk_W"
		var original := StringName("walk_" + direction)
		var source := &"walk_N" if heading.y < 0.0 else &"walk_S"
		if direction == "SE" and id == "rakko":
			source = side
		var animation := original if source == side else StringName("walk_%s_view" % direction)
		actor.play_action("walk", Vector2(signf(heading.x), 0))
		sprite.set_frame_and_progress(3, 0.4)
		var phase := _phase(sprite)
		actor.play_action("walk", heading)
		_expect(sprite.animation == animation and is_equal_approx(_phase(sprite), phase),
			"%s %s keeps gait phase on its turn" % [id, direction])
		_expect(frames.get_animation_loop(animation) == frames.get_animation_loop(side)
			and is_equal_approx(_period(frames, animation), _period(frames, side)),
			"%s %s keeps cadence and loop" % [id, direction])
		var pose := sprite.transform
		actor._process(1.0 / 30.0)
		_expect(actor.position == start and pose.is_equal_approx(sprite.transform)
			and sprite.transform.y.x * heading.x < 0.0 and actor.body_bounds.has_area(),
			"%s %s retains its fixed lean and route position" % [id, direction])
		if direction in SHALLOW_VIEWS.get(id, []):
			var lean := -pose.y.x / pose.y.y
			_expect(is_equal_approx(lean, signf(heading.x) * 0.11),
				"%s %s uses the shallow directional cue around its contact" % [id, direction])
		var reflect := id == "momonga" and direction in ["NW", "SW"] or id == "rakko" and direction == "NW"
		_expect(sprite.flip_h == reflect,
			"%s %s preserves the prop side or trails the tail" % [id, direction])
		var pose_offset := frames.get_frame_count(source) / 2 if reflect and not (id == "momonga" and direction == "NW") else 0
		var first_size := frames.get_frame_texture(animation, 0).get_size()
		if direction in CENTERED_CONTACT[id]:
			var contact_x := CastArt.walk_contact_center_x(frames, animation)
			if reflect:
				contact_x = first_size.x - contact_x
			var pivot_y := Geometry.RUNTIME_FOOT_PIVOT.y if first_size.x == Geometry.RUNTIME_FRAME_SIZE else Geometry.FOOT_PIVOT.y
			var contact := sprite.transform * (Vector2(contact_x, pivot_y) - first_size * 0.5)
			_expect(contact.is_equal_approx(Vector2(0.0, Geometry.AGENT_GROUND_SINK)),
				"%s %s registers the visible foot mean without altering the route" % [id, direction])
		for index in frames.get_frame_count(animation):
			var texture := frames.get_frame_texture(animation, index)
			var image := texture.get_image()
			var source_pose := (index + pose_offset) % frames.get_frame_count(source)
			_expect(image.get_data() == frames.get_frame_texture(source, source_pose).get_image().get_data(),
				"%s %s reuses the expected pose" % [id, direction])
			var used := image.get_used_rect()
			var pivot := Geometry.RUNTIME_FOOT_PIVOT if image.get_width() == Geometry.RUNTIME_FRAME_SIZE else Geometry.FOOT_PIVOT
			var sole := sprite.transform * Vector2(0, used.end.y - float(image.get_height()) * 0.5)
			_expect(used.position.x > 0 and used.position.y > 0 and used.end.x < image.get_width()
				and used.end.y == int(pivot.y) and is_equal_approx(sole.y, Geometry.AGENT_GROUND_SINK),
				"%s %s does not move the baseline or crop the cel" % [id, direction])
		for index in frames.get_frame_count(original):
			_expect(frames.get_frame_texture(original, index).get_image().get_data()
				== frames.get_frame_texture(side, index).get_image().get_data(),
				"%s %s keeps its existing walk frames available" % [id, direction])
		actor.play_action("walk", Vector2(signf(heading.x), 0))
		_expect(is_equal_approx(_phase(sprite), phase) and is_zero_approx(sprite.transform.y.x) and not sprite.flip_h,
			"%s %s clears lean and keeps phase on return to side" % [id, direction])
		if id == "momonga":
			var size := frames.get_frame_texture(side, 0).get_size()
			var contact_x := CastArt.walk_contact_center_x(frames, side)
			var contact := sprite.transform * (Vector2(contact_x, Geometry.RUNTIME_FOOT_PIVOT.y) - size * 0.5)
			_expect(absf(contact_x - Geometry.RUNTIME_FOOT_PIVOT.x) > 15.0
				and contact.is_equal_approx(Vector2(0.0, Geometry.AGENT_GROUND_SINK)),
				"Momonga side uses a fixed pivot at the mean of the grounded feet")
	actor.walk_toward_waypoint(start, start, 90.0, 90.0, 1.0 / 30.0)
	_expect(actor.position == start and is_zero_approx(sprite.speed_scale), "%s stops stepping without displacement" % id)
	var stopped_phase := _phase(sprite)
	await process_frame
	_expect(is_equal_approx(_phase(sprite), stopped_phase), "%s held pose does not advance" % id)
	var near_point := start + Vector2(0.2, 0.0)
	actor.walk_toward_waypoint(near_point, near_point, 90.0, 90.0, 1.0 / 30.0)
	_expect(actor.position.is_equal_approx(near_point) and is_equal_approx(sprite.speed_scale, 0.2 / 3.0),
		"%s cadence follows a shortened last step" % id)
	actor.play_action("rest", Vector2.LEFT)
	_expect(sprite.animation == &"idle_W" and is_equal_approx(sprite.speed_scale, 1.0)
		and is_zero_approx(sprite.transform.y.x), "%s returns to the ordinary idle" % id)
	for direction: String in SHALLOW_VIEWS.get(id, []):
		_check_turn_phases(actor, HEADINGS[direction])
	if id == "momonga":
		_check_turn_phases(actor, Vector2.RIGHT)
		_check_turn_phases(actor, Vector2.LEFT)


func _check_turn_phases(actor: Node2D, heading: Vector2) -> void:
	var sprite: AnimatedSprite2D = actor.sprite
	var approach := Vector2.DOWN if is_zero_approx(heading.y) else Vector2(signf(heading.x), 0.0)
	actor.play_action("walk", approach)
	var frame_count := sprite.sprite_frames.get_frame_count(sprite.animation)
	for index in frame_count:
		sprite.set_frame_and_progress(index, 0.35)
		var phase := _phase(sprite)
		actor.play_action("walk", heading)
		_expect(is_equal_approx(_phase(sprite), phase), "%s %v keeps phase on entry" % [actor.character_id, heading])
		actor.play_action("walk", approach)
		_expect(is_equal_approx(_phase(sprite), phase), "%s %v keeps phase on exit" % [actor.character_id, heading])


func _period(frames: SpriteFrames, animation: StringName) -> float:
	var total := 0.0
	for index in frames.get_frame_count(animation):
		total += frames.get_frame_duration(animation, index)
	return total / frames.get_animation_speed(animation)


func _phase(sprite: AnimatedSprite2D) -> float:
	return (sprite.frame + sprite.frame_progress) / sprite.sprite_frames.get_frame_count(sprite.animation)


func _solid_frame(color: Color) -> Texture2D:
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
