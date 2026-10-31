extends SceneTree

const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const RUNTIME_DIR := "res://assets/candidates/chiikawa_walk_s_round_v3/"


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
	for index in range(3):
		if world.agents[index].task_state != "idle" or world.controllers[index].action_point != null:
			_fail("Live startup assigned an unobserved Mock task to a protagonist")
			return
	if not world.registry.records.is_empty() or world.actor_keys.count("") != world.agents.size():
		_fail("Live startup inserted simulated agent records")
		return
	for agent in world.agents:
		for animation in agent.sprite.sprite_frames.get_animation_names():
			for frame_index in range(agent.sprite.sprite_frames.get_frame_count(animation)):
				var frame: Texture2D = agent.sprite.sprite_frames.get_frame_texture(animation, frame_index)
				if frame.get_size() != Vector2(160, 160):
					_fail("Runtime sprite frame is not 160x160: " + String(agent.behavior_profile.character_id) + " " + animation)
					return
	var ids := {}
	var visible_heights := {}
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
		visible_heights[character_id] = _body_height(idle_front.get_image(), character_id, "S") * sprite.scale.y
		foot_positions.append(sprite.position.y + (float(visible_rect.end.y) - idle_front.get_height() / 2.0) * sprite.scale.y)
		for direction in DIRECTIONS:
			var walk_animation: String = "walk_" + direction
			if not sprite.sprite_frames.has_animation(walk_animation):
				_fail("Missing walk animation: " + character_id + " " + direction)
				return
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
	var failure := _check_contract_walk(world.CHARACTER_CAST[0].walk)
	if failure.is_empty():
		failure = _check_pivot_contract(world)
	if not failure.is_empty():
		_fail(failure)
		return
	# Directional head-size consistency is covered by test_all_cast_walk_scale_consistency.gd.
	for index in range(world.CHARACTER_CAST.size()):
		var agent = world.agents[index]
		var id := String(agent.behavior_profile.character_id)
		var expected_scale: float = FrameGeometry.TARGET_BODY_HEIGHT / 68.0 if id == "usagi" else float(world.cast.WALK_SCALE_PROFILES[id][1])
		var direction_factor := float(agent.direction_scale.get(String(agent.sprite.animation).get_slice("_", 1), 1.0)) # walk/idle only, data/walk_direction_scale.json
		if not is_equal_approx(agent.display_scale, expected_scale) or not agent.sprite.scale.is_equal_approx(Vector2.ONE * agent.display_scale * direction_factor):
			_fail("Wrong fixed display scale: " + id)
			return
	for agent_index in range(world.agents.size()):
		world.cast.apply_codex_pet_walk_art(agent_index)
		var agent = world.agents[agent_index]
		for animation in agent.sprite.sprite_frames.get_animation_names():
			for frame_index in range(agent.sprite.sprite_frames.get_frame_count(animation)):
				var frame: Texture2D = agent.sprite.sprite_frames.get_frame_texture(animation, frame_index)
				if frame.get_size() != Vector2(160, 160):
					_fail("Codex runtime sprite frame is not 160x160: " + String(agent.behavior_profile.character_id) + " " + animation)
					return
	if foot_positions.max() - foot_positions.min() > 2.0:
		_fail("Front foot pivots drifted: " + str(foot_positions))
		return
	print("CHARACTER CAST PASS: distinct IDs, manifests, eight-direction frames, fixed display scales, foot pivots ", foot_positions)
	quit(0)


func _read_json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


# The Chiikawa walk must be the contract build: 8 directions x 4 frames, mirrored ones are flipped copies.
func _check_contract_walk(frames: SpriteFrames) -> String:
	var manifest := _read_json(RUNTIME_DIR + "animation.json")
	var catalog := _read_json(ProjectSettings.globalize_path("res://").path_join("../contracts/action_catalog.json"))
	if manifest.get("mirrored_from") != catalog.walk.mirrored_from:
		return "Walk manifest mirrored_from differs from the action catalog"
	if FileAccess.get_sha256(ProjectSettings.globalize_path(manifest.sheet_path)) != manifest.sheet_sha256:
		return "Walk sheet hash differs from its manifest"
	for direction in DIRECTIONS:
		var animation: String = "walk_" + direction
		if not frames.has_animation(animation) or frames.get_frame_count(animation) != 4:
			return "Contract walk is missing 4 frames: " + animation
		for frame in range(4):
			if frames.get_frame_texture(animation, frame).get_size() != Vector2(128, 128):
				return "Contract walk frame is not 128x128: " + animation
	for target in catalog.walk.mirrored_from:
		var source: String = catalog.walk.mirrored_from[target]
		for frame in range(4):
			var flipped: Image = frames.get_frame_texture("walk_" + source, frame).get_image().duplicate()
			flipped.flip_x()
			if flipped.get_data() != frames.get_frame_texture("walk_" + target, frame).get_image().get_data():
				return "Mirrored walk is not a flipped copy: %s from %s frame %d" % [target, source, frame]
	return ""


# The runtime foot baseline must equal the schema's foot_pivot and drive every actor's sprite offset.
func _check_pivot_contract(world: Node) -> String:
	var schema := _read_json(ProjectSettings.globalize_path("res://").path_join("../contracts/schemas/action.schema.json"))
	var pivot: Array = schema.properties.foot_pivot.prefixItems
	if FrameGeometry.FOOT_PIVOT != Vector2(pivot[0].const, pivot[1].const) or FrameGeometry.FRAME_SIZE != int(schema.properties.frame_size.const):
		return "Runtime frame geometry differs from the action schema"
	for agent in world.agents:
		if agent.BASE_SPRITE_POSITION != FrameGeometry.SPRITE_OFFSET + Vector2(0, FrameGeometry.AGENT_GROUND_SINK):
			return "Agent sprite baseline is not derived from the contract pivot"
	return ""


func _body_height(image: Image, character_id: String, direction: String) -> float:
	if character_id == "usagi":
		# Compare the reviewed head band, not the tilted ears. Alpha width includes the ink outline.
		var widest := 0
		for y in range(64, 101):
			var width := 0
			for x in range(35, 125):
				if image.get_pixel(x, y).a > 0.5:
					width += 1
			widest = maxi(widest, width)
		# Convert the reviewed 59px outlined front head to its 68px standing-body reference for the shared cast comparison.
		return float(widest) * 68.0 / 59.0
	if character_id == "momonga" and direction in ["E", "NE", "SE", "W", "NW", "SW"]:
		# Reviewed ground-walk silhouette: tail/ear top occupies 22% above the head/body.
		# Generic row-width detection mistakes the large external tail for the body.
		var used := image.get_used_rect()
		return float(used.size.y) * 0.78
	return float(FrameGeometry.body_height(image))


func _fail(message: String) -> void:
	push_error("CHARACTER CAST FAIL: " + message)
	quit(1)
