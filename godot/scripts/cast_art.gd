extends RefCounted

# Cast walk/idle art: per-character body scale (WALK_SCALE_PROFILES), Codex mini-pet rows, dedicated
# direction sheets and the 160x160 runtime padding. Static helpers on SpriteFrames; no world state.
# Caller: cast_director.gd (spawn_agent, apply_codex_pet_walk_art). Tests: tests/test_all_cast_walk_scale_consistency.gd.
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const CODEX_PET_PACK := "res://assets/candidates/codex_minipet_pack"
const USAGI_SIDE_SCALE_PACK := "res://assets/candidates/usagi_codex_side_scale_v1"
const MOMONGA_GROUND_WALK_PACK := "res://assets/candidates/momonga_ground_walk_context_v1"
const MOMONGA_VERTICAL_WALK_SCALE := 77.0 / 65.45
const WALK_ANIMATIONS := ["walk_N", "walk_NE", "walk_E", "walk_SE", "walk_S", "walk_SW", "walk_W", "walk_NW"]
const IDLE_ANIMATIONS := ["idle_N", "idle_NE", "idle_E", "idle_SE", "idle_S", "idle_SW", "idle_W", "idle_NW"]
const WALK_SCALE_PROFILES := {
	"chiikawa": [74.0, 77.0 / 98.0], "hachiware": [77.0, 1.0],
	"momonga": [59.7, 77.0 / 80.0], "kurimanju": [67.6, 77.0 / 82.0],
	"rakko": [66.5, 77.0 / 81.0], "shisa": [65.3, 77.0 / 92.0], "kani": [57.8, 77.0 / 84.0],
}
const VILLAGE_DIAGONAL_FALLBACK_CAST := ["shisa", "kani", "rakko", "kurimanju", "momonga"]
static var codex_pet_manifest := {}


# Momonga ground gait, head-based size, direction sheets and idle-from-walk on the given animations;
# returns the actor's display_scale. Same steps for the spawn walk and the Codex pet rows.
static func fit(sprite_frames: SpriteFrames, character_id: String, animations: Array = IDLE_ANIMATIONS + WALK_ANIMATIONS,
		match_vertical_stride := false) -> float:
	var idle_front: Texture2D = sprite_frames.get_frame_texture("idle_S", 0)
	if character_id == "momonga":
		_apply_momonga_ground_walk(sprite_frames, 77.0)
	_normalize_walk_sizes(sprite_frames, float(FrameGeometry.body_height(idle_front.get_image())), character_id == "usagi", character_id, animations)
	_apply_consistent_direction_art(sprite_frames, character_id, match_vertical_stride)
	_match_idle_to_walk(sprite_frames)
	return FrameGeometry.TARGET_BODY_HEIGHT / 68.0 if character_id == "usagi" else float(WALK_SCALE_PROFILES[character_id][1])


static func walk_head_width(image: Image, character_id: String) -> float:
	var padding := 16 if image.get_width() == 160 else 0
	var widest := 0
	var x_start := 5 if character_id in ["rakko", "shisa", "kani"] else 14
	var x_end := 123 if character_id in ["rakko", "shisa", "kani"] else 114
	var y_start := 20 if character_id in ["rakko", "shisa", "kani"] else 32
	var y_end := 75 if character_id == "rakko" else (85 if character_id in ["shisa", "kani"] else 89)
	for y in range(y_start + padding, y_end + padding):
		var left := image.get_width()
		var right := -1
		for x in range(x_start + padding, x_end + padding):
			var c := image.get_pixel(x, y)
			var valid := c.a > 0.5
			if character_id == "momonga":
				valid = valid and c.r8 > 225 and c.g8 > 225 and c.b8 > 225 and absi(c.r8 - c.b8) < 12
			elif character_id == "kurimanju":
				valid = valid and c.r8 > 185 and c.g8 > 125 and c.r8 > c.b8 + 15
			elif character_id in ["rakko", "shisa", "kani"]:
				valid = valid and c.r8 > 210 and c.g8 > 175 and c.b8 > 145 and maxi(c.r8, maxi(c.g8, c.b8)) - mini(c.r8, mini(c.g8, c.b8)) < 90
			if valid:
				left = mini(left, x); right = maxi(right, x)
		widest = maxi(widest, right - left + 1)
	return float(maxi(1, widest))

static func _normalize_walk_sizes(sprite_frames: SpriteFrames, target_body_height: float, usagi: bool = false, character_id: String = "", animations: Array = IDLE_ANIMATIONS + WALK_ANIMATIONS) -> void:
	for animation in animations:
		if not sprite_frames.has_animation(animation) or target_body_height <= 0.0:
			continue
		var head_widths: Array[float] = []
		if usagi or WALK_SCALE_PROFILES.has(character_id):
			for frame_index in range(sprite_frames.get_frame_count(animation)):
				var frame_image := sprite_frames.get_frame_texture(animation, frame_index).get_image()
				head_widths.append(usagi_head_width(frame_image) if usagi else walk_head_width(frame_image, character_id))
			head_widths.sort()
		for frame_index in range(sprite_frames.get_frame_count(animation)):
			var texture: Texture2D = sprite_frames.get_frame_texture(animation, frame_index)
			var source := texture.get_image()
			var source_size := source.get_width()
			var source_pivot := Vector2(FrameGeometry.FOOT_PIVOT) if source_size == FrameGeometry.FRAME_SIZE else FrameGeometry.RUNTIME_FOOT_PIVOT
			var character_height := float(FrameGeometry.body_height(source))
			if character_height <= 0.0:
				continue
			# Exclude ears, tails, manes and props; one head-based scale per animation avoids frame-to-frame pumping.
			var factor := target_body_height / character_height
			if usagi:
				factor = 55.0 / head_widths[head_widths.size() / 2]
			elif WALK_SCALE_PROFILES.has(character_id):
				var profile: Array = WALK_SCALE_PROFILES[character_id]
				factor = float(profile[0]) / float(profile[1]) / head_widths[head_widths.size() / 2]
			if usagi and absf(head_widths[head_widths.size() / 2] - 55.0) <= 1.0 and source_size == FrameGeometry.RUNTIME_FRAME_SIZE:
				continue
			if absf(factor - 1.0) <= 0.001 and source_size == FrameGeometry.RUNTIME_FRAME_SIZE:
				continue
			var image := source.duplicate()
			image.resize(roundi(source.get_width() * factor), roundi(source.get_height() * factor), Image.INTERPOLATE_LANCZOS)
			var normalized := Image.create(FrameGeometry.RUNTIME_FRAME_SIZE, FrameGeometry.RUNTIME_FRAME_SIZE, false, Image.FORMAT_RGBA8)
			var offset := Vector2i(roundi(FrameGeometry.RUNTIME_FOOT_PIVOT.x - source_pivot.x * factor), roundi(FrameGeometry.RUNTIME_FOOT_PIVOT.y - source_pivot.y * factor))
			if usagi:
				offset.y = roundi(FrameGeometry.RUNTIME_FOOT_PIVOT.y - source.get_used_rect().end.y * factor)
			normalized.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
			if normalized.get_used_rect().end.y != int(FrameGeometry.RUNTIME_FOOT_PIVOT.y):
				# Lanczos adds faint edge pixels beyond the mathematical resize bounds; anchor the actual rendered alpha baseline.
				var grounded := Image.create(FrameGeometry.RUNTIME_FRAME_SIZE, FrameGeometry.RUNTIME_FRAME_SIZE, false, Image.FORMAT_RGBA8)
				grounded.blit_rect(normalized, Rect2i(Vector2i.ZERO, normalized.get_size()), Vector2i(0, int(FrameGeometry.RUNTIME_FOOT_PIVOT.y) - normalized.get_used_rect().end.y))
				normalized = grounded
			sprite_frames.set_frame(animation, frame_index, ImageTexture.create_from_image(normalized))


static func usagi_head_width(image: Image) -> float:
	var padding := 16 if image.get_width() == 160 else 0
	var widest := 0
	for y in range(48 + padding, 85 + padding):
		var left := image.get_width()
		var right := -1
		for x in range(26 + padding, 103 + padding):
			var color := image.get_pixel(x, y)
			if color.a > 0.5 and color.r8 > 220 and color.g8 > 210 and color.b8 > 150 and color.b8 < 221:
				left = mini(left, x)
				right = maxi(right, x)
		widest = maxi(widest, right - left + 1)
	return float(maxi(1, widest))


static func pad_all_sprite_frames(sprite_frames: SpriteFrames) -> void:
	for animation in sprite_frames.get_animation_names():
		for frame_index in range(sprite_frames.get_frame_count(animation)):
			var texture: Texture2D = sprite_frames.get_frame_texture(animation, frame_index)
			if texture.get_size() == Vector2(FrameGeometry.RUNTIME_FRAME_SIZE, FrameGeometry.RUNTIME_FRAME_SIZE):
				continue
			if texture.get_size() != Vector2(FrameGeometry.FRAME_SIZE, FrameGeometry.FRAME_SIZE):
				continue
			var padded := Image.create(FrameGeometry.RUNTIME_FRAME_SIZE, FrameGeometry.RUNTIME_FRAME_SIZE, false, Image.FORMAT_RGBA8)
			padded.blit_rect(texture.get_image(), Rect2i(Vector2i.ZERO, Vector2i(FrameGeometry.FRAME_SIZE, FrameGeometry.FRAME_SIZE)), Vector2i(16, 16))
			sprite_frames.set_frame(animation, frame_index, ImageTexture.create_from_image(padded))


static func apply_codex_pet_walk_art(agent: CharacterBody2D) -> void:
	if codex_pet_manifest.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(CODEX_PET_PACK.path_join("manifest.json")))
		codex_pet_manifest = parsed.get("characters", {}) if parsed is Dictionary else {}
	var character_id := String(agent.behavior_profile.character_id)
	var character: Dictionary = codex_pet_manifest.get(character_id, {})
	var rows: Dictionary = character.get("rows", {})
	if rows.is_empty():
		return
	var usagi_side_manifest: Dictionary = {}
	if character_id == "usagi":
		var parsed_side = JSON.parse_string(FileAccess.get_file_as_string(USAGI_SIDE_SCALE_PACK.path_join("manifest.json")))
		usagi_side_manifest = parsed_side.get("rows", {}) if parsed_side is Dictionary else {}
	var strips := {}
	for row_name in ["idle", "running_right", "running_left"]:
		var row: Dictionary = rows.get(row_name, {})
		if row.is_empty():
			return
		var source_row: Dictionary = row
		var source_root := CODEX_PET_PACK
		if character_id == "usagi" and usagi_side_manifest.has(row_name):
			source_row = usagi_side_manifest[row_name]
			source_root = USAGI_SIDE_SCALE_PACK
		var frame_size := int(source_row.get("cell_size", 128))
		var path := source_root.path_join(String(source_row.get("file", "")))
		var sheet := Image.load_from_file(ProjectSettings.globalize_path(path))
		var frame_count := int(source_row.get("frames", 0))
		if sheet == null or frame_count <= 0 or sheet.get_size() != Vector2i(frame_count * frame_size, frame_size):
			return
		strips[row_name] = {"image": sheet, "frames": frame_count, "cell_size": frame_size}
	var sprite_frames: SpriteFrames = agent.sprite.sprite_frames.duplicate(true)
	agent.sprite.sprite_frames = sprite_frames
	_replace_animation_from_strip(sprite_frames, "idle_S", strips.idle, 6.0)
	for animation in ["walk_E", "walk_NE", "walk_SE"]:
		_replace_animation_from_strip(sprite_frames, animation, strips.running_right, 8.0)
	for animation in ["walk_W", "walk_NW", "walk_SW"]:
		_replace_animation_from_strip(sprite_frames, animation, strips.running_left, 8.0)
	for pair in [["idle_E", strips.running_right], ["idle_W", strips.running_left]]:
		var image: Image = pair[1].image
		if sprite_frames.has_animation(pair[0]) and sprite_frames.get_frame_count(pair[0]) > 0:
			var cell_size: int = int(pair[1].cell_size)
			sprite_frames.set_frame(pair[0], 0, ImageTexture.create_from_image(image.get_region(Rect2i(0, 0, cell_size, cell_size))))
	agent.display_scale = fit(sprite_frames, character_id, ["idle_S", "idle_E", "idle_W", "walk_E", "walk_NE", "walk_SE", "walk_W", "walk_NW", "walk_SW"])


static func _apply_consistent_direction_art(sprite_frames: SpriteFrames, character_id: String,
		match_vertical_stride: bool) -> void:
	var files := {}
	if character_id == "momonga":
		for direction in ["N", "S"]:
			var prefix := "back" if direction == "N" else "front"
			files[direction] = ["res://assets/candidates/momonga_front_back_walk_context_v1/%s_0.png" % prefix, "res://assets/candidates/momonga_front_back_walk_context_v1/%s_1.png" % prefix]
	elif character_id == "rakko":
		for direction in ["N", "S"]:
			files[direction] = ["res://assets/candidates/rakko_front_back_walk_context_v1/walk_%s_0.png" % direction, "res://assets/candidates/rakko_front_back_walk_context_v1/walk_%s_1.png" % direction]
	elif character_id == "shisa":
		var right: Array[String] = []
		for frame in range(4):
			right.append("res://assets/candidates/shisa_side_walk_context_v2/walk_E_%d.png" % frame)
		for direction in ["NE", "E", "SE", "SW", "W", "NW"]:
			files[direction] = right
	for direction in files:
		var sources: Array = files[direction]
		var sheet := Image.create(sources.size() * 160, 160, false, Image.FORMAT_RGBA8)
		for frame in range(sources.size()):
			var texture: Texture2D = load(sources[frame]) if ResourceLoader.exists(sources[frame]) else null
			var image: Image = texture.get_image() if texture != null else Image.load_from_file(ProjectSettings.globalize_path(sources[frame]))
			if image == null or image.get_size() != Vector2i(160, 160):
				return
			if character_id == "momonga" and match_vertical_stride:
				# Match the white body and ears to the grounded side gait, excluding the blue tail.
				# Scale uniformly around the foot; the near/far silhouettes stay distinct.
				var size := roundi(160 * MOMONGA_VERTICAL_WALK_SCALE)
				image.resize(size, size, Image.INTERPOLATE_LANCZOS)
				var fitted := Image.create(160, 160, false, Image.FORMAT_RGBA8)
				var pivot := FrameGeometry.RUNTIME_FOOT_PIVOT
				var offset := Vector2i(roundi(pivot.x * (1.0 - MOMONGA_VERTICAL_WALK_SCALE)),
					int(pivot.y) - image.get_used_rect().end.y)
				fitted.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
				image = fitted
			if character_id == "shisa" and direction in ["SW", "W", "NW"]:
				image.flip_x()
			sheet.blit_rect(image, Rect2i(0, 0, 160, 160), Vector2i(frame * 160, 0))
		# Two vertical poses can share the side loop's duration without inventing intermediate drawings.
		var fps := 3.0 if character_id == "momonga" and match_vertical_stride else 5.0
		_replace_animation_from_strip(sprite_frames, "walk_" + direction, {"image": sheet, "frames": sources.size(), "cell_size": 160}, fps)
	# These sheets already use the same whole-clip body scale and foot pivot.
	# In particular a real side face is narrower: do not widen it to a frontal face.


static func _match_idle_to_walk(sprite_frames: SpriteFrames) -> void:
	# Matching the actual pose also matches height and width without stretching either axis.
	for suffix in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		var idle: String = "idle_" + suffix
		var walk: String = "walk_" + suffix
		if not sprite_frames.has_animation(idle) or not sprite_frames.has_animation(walk) or sprite_frames.get_frame_count(walk) == 0:
			continue
		var neutral := sprite_frames.get_frame_texture(walk, 0)
		for frame in range(sprite_frames.get_frame_count(idle)):
			sprite_frames.set_frame(idle, frame, neutral)


static func apply_village_diagonal_fallbacks(frames: SpriteFrames, character_id: String) -> Dictionary[String, StringName]:
	var fallback_directions: Dictionary[String, StringName] = {}
	if character_id not in VILLAGE_DIAGONAL_FALLBACK_CAST:
		return fallback_directions
	for direction: String in ["NE", "NW", "SE", "SW"]:
		var name := StringName("walk_" + direction)
		var side := &"walk_E" if direction.ends_with("E") else &"walk_W"
		if not frames.has_animation(name) or not frames.has_animation(side):
			continue
		var count := frames.get_frame_count(name)
		if count == 0 or count != frames.get_frame_count(side):
			continue
		var shares_side_art := true
		var duration := 0.0
		for index in count:
			if frames.get_frame_texture(name, index).get_image().get_data() != frames.get_frame_texture(side, index).get_image().get_data():
				shares_side_art = false
				break
			duration += frames.get_frame_duration(name, index)
		if not shares_side_art:
			continue
		fallback_directions[direction] = name
		# This three-quarter pose already has a right-facing gaze and trailing scarf.
		if character_id == "rakko" and direction == "SE":
			continue
		var source := &"walk_N" if direction.begins_with("N") else &"walk_S"
		if not frames.has_animation(source) or frames.get_frame_count(source) == 0:
			continue
		var source_duration := 0.0
		for index in frames.get_frame_count(source):
			source_duration += frames.get_frame_duration(source, index)
		var speed := frames.get_animation_speed(name) * source_duration / duration
		var view := StringName("walk_%s_view" % direction)
		frames.add_animation(view)
		frames.set_animation_speed(view, speed)
		frames.set_animation_loop(view, frames.get_animation_loop(name))
		# Mirroring these gaits swaps the planted foot. Offset by half a gait
		# here so IdleResident can keep the same cycle phase through the turn.
		var source_count := frames.get_frame_count(source)
		var mirrored_step := character_id == "rakko" and direction == "NW" or character_id == "momonga" and direction == "SW"
		var phase_offset := source_count / 2 if mirrored_step else 0
		for index in source_count:
			var pose := (index + phase_offset) % source_count
			frames.add_frame(view, frames.get_frame_texture(source, pose), frames.get_frame_duration(source, pose))
		fallback_directions[direction] = view
	return fallback_directions


static func walk_contact_center_x(frames: SpriteFrames, animation: StringName) -> float:
	var centers: Array[float] = []
	for index in frames.get_frame_count(animation):
		var image := frames.get_frame_texture(animation, index).get_image()
		var bounds := image.get_used_rect()
		var total := 0.0
		var pixels := 0
		for y in range(maxi(bounds.position.y, bounds.end.y - 4), bounds.end.y):
			for x in range(bounds.position.x, bounds.end.x):
				if image.get_pixel(x, y).a >= 0.5:
					total += x + 0.5
					pixels += 1
		if pixels > 0:
			centers.append(total / pixels)
	if centers.is_empty():
		return FrameGeometry.RUNTIME_FOOT_PIVOT.x
	var center := 0.0
	for frame_center in centers:
		center += frame_center
	return center / centers.size()


static func _apply_momonga_ground_walk(sprite_frames: SpriteFrames, target_body_height: float) -> void:
	# The pet's running row is a flying pose. Keep the dedicated grounded side gait in both Live and Mock.
	var factor := target_body_height / 77.0
	for direction in ["right", "left"]:
		var path := MOMONGA_GROUND_WALK_PACK.path_join(direction + ".png")
		var texture := load(path) as Texture2D if ResourceLoader.exists(path) else null
		var sheet: Image
		if texture != null:
			sheet = texture.get_image()
		elif FileAccess.file_exists(path):
			sheet = Image.new()
			if sheet.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
				return
		if sheet == null or sheet.get_size() != Vector2i(640, 160):
			return
		var normalized := Image.create(640, 160, false, Image.FORMAT_RGBA8)
		for frame in range(4):
			var image := sheet.get_region(Rect2i(frame * 160, 0, 160, 160))
			image.resize(roundi(160 * factor), roundi(160 * factor), Image.INTERPOLATE_LANCZOS)
			var offset := Vector2i(roundi(80 - 80 * factor), roundi(130 - 130 * factor))
			var cell := Image.create(160, 160, false, Image.FORMAT_RGBA8)
			cell.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
			normalized.blit_rect(cell, Rect2i(0, 0, 160, 160), Vector2i(frame * 160, 0))
		var strip := {"image": normalized, "frames": 4, "cell_size": 160}
		for suffix in (["E", "NE", "SE"] if direction == "right" else ["W", "NW", "SW"]):
			_replace_animation_from_strip(sprite_frames, "walk_" + suffix, strip, 6.0)
		var idle := "idle_E" if direction == "right" else "idle_W"
		sprite_frames.set_frame(idle, 0, ImageTexture.create_from_image(normalized.get_region(Rect2i(0, 0, 160, 160))))


static func _replace_animation_from_strip(sprite_frames: SpriteFrames, animation: String, strip: Dictionary, fps: float) -> void:
	if sprite_frames.has_animation(animation):
		sprite_frames.remove_animation(animation)
	sprite_frames.add_animation(animation)
	sprite_frames.set_animation_speed(animation, fps)
	sprite_frames.set_animation_loop(animation, true)
	var image: Image = strip.image
	var cell_size: int = int(strip.cell_size)
	for frame in range(int(strip.frames)):
		var region := image.get_region(Rect2i(frame * cell_size, 0, cell_size, cell_size))
		sprite_frames.add_frame(animation, ImageTexture.create_from_image(region))
