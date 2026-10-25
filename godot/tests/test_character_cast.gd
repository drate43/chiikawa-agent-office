extends SceneTree

const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const RUNTIME_DIR := "res://assets/candidates/chiikawa_walk_v2_runtime/"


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
		visible_widths.append(float(visible_rect.size.x) * sprite.scale.x)
		visible_heights[character_id] = float(visible_rect.size.y) * sprite.scale.y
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
	var failure := _check_contract_walk(world.CHARACTER_CAST[0].walk)
	if failure.is_empty():
		failure = _check_pivot_contract(world)
	if not failure.is_empty():
		_fail(failure)
		return
	# Sizes are matched by body height (agreed 2026-10-25), not width: Chiikawa is rounder by design.
	# Usagi is excluded because its long ears dominate the visible height.
	if absf(visible_heights.chiikawa - visible_heights.hachiware) / visible_heights.hachiware > 0.05:
		_fail("Visible front body heights drifted: " + str(visible_heights))
		return
	for index in range(world.CHARACTER_CAST.size()):
		var agent = world.agents[index]
		var entry: Dictionary = world.CHARACTER_CAST[index]
		var expected_scale: float = float(entry.display_scale) if entry.has("display_scale") else FrameGeometry.fit_scale(entry.walk)
		if not is_equal_approx(agent.display_scale, expected_scale) or not agent.sprite.scale.is_equal_approx(Vector2.ONE * agent.display_scale):
			_fail("Display scale is neither the cast override nor the auto fit: " + str(agent.behavior_profile.character_id))
			return
		if not entry.has("display_scale") and absf(visible_heights[String(agent.behavior_profile.character_id)] - FrameGeometry.TARGET_BODY_HEIGHT) > 1.0:
			_fail("Auto-fitted character is not shown at the target body height: " + str(visible_heights))
			return
	if foot_positions.max() - foot_positions.min() > 2.0:
		_fail("Front foot pivots drifted: " + str(foot_positions))
		return
	print("CHARACTER CAST PASS: distinct IDs, manifests, eight-direction frames, widths ", visible_widths, ", foot pivots ", foot_positions)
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


func _fail(message: String) -> void:
	push_error("CHARACTER CAST FAIL: " + message)
	quit(1)
