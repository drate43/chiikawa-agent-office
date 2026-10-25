extends SceneTree

const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	for _frame in range(5):
		await physics_frame
	if world.agents.size() != world.CHARACTER_CAST.size():
		_fail("Initial actor count does not match the registered cast")
		return
	var ids := {}
	var visible_widths: Array[float] = []
	var foot_positions: Array[float] = []
	for index in range(world.CHARACTER_CAST.size()):
		var character: Dictionary = world.CHARACTER_CAST[index]
		var profile = character.profile
		var manifest = character.manifest
		var frames: SpriteFrames = character.walk
		var character_id := String(profile.character_id)
		if character_id.is_empty() or ids.has(character_id) or manifest.character_id != character_id:
			_fail("Cast ID is missing, repeated, or mismatched: " + character_id)
			return
		ids[character_id] = true
		if world.agents[index].behavior_profile != profile or world.agents[index].action_manifest != manifest:
			_fail("Runtime actor differs from the cast entry: " + character_id)
			return
		var idle_front: Texture2D = world.agents[index].sprite.sprite_frames.get_frame_texture("idle_S", 0)
		var visible_rect := idle_front.get_image().get_used_rect()
		var sprite: AnimatedSprite2D = world.agents[index].sprite
		visible_widths.append(float(visible_rect.size.x) * sprite.scale.x)
		foot_positions.append(sprite.position.y + (float(visible_rect.end.y) - idle_front.get_height() / 2.0) * sprite.scale.y)
		for direction in DIRECTIONS:
			var animation: String = "idle_" + direction
			if not world.agents[index].sprite.sprite_frames.has_animation(animation):
				_fail("Missing walking fallback: " + character_id + " " + direction)
				return
			var source: Texture2D = null
			if frames.has_animation(animation) and frames.get_frame_count(animation) > 0:
				source = frames.get_frame_texture(animation, 0)
			elif character_id == "chiikawa":
				source = load(world.agents[index].IDLE_ASSET_DIR + animation + ".png")
			if source == null or source.get_size() != Vector2(128, 128):
				_fail("Wrong frame size: " + character_id + " " + direction)
				return
			if world.agents[index].sprite.sprite_frames.get_frame_texture(animation, 0).get_image().get_data() != source.get_image().get_data():
				_fail("Runtime pose differs from the registered frame: " + character_id + " " + direction)
				return
	if visible_widths.max() / visible_widths.min() > 1.12:
		_fail("Visible front widths drifted: " + str(visible_widths))
		return
	if foot_positions.max() - foot_positions.min() > 2.0:
		_fail("Front foot pivots drifted: " + str(foot_positions))
		return
	print("CHARACTER CAST PASS: distinct IDs, manifests, eight-direction frames, widths ", visible_widths, ", foot pivots ", foot_positions)
	quit(0)


func _fail(message: String) -> void:
	push_error("CHARACTER CAST FAIL: " + message)
	quit(1)
