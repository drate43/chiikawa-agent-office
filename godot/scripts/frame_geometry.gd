extends RefCounted
# Runtime copy of the sprite geometry contract (contracts/schemas/action.schema.json: frame_size, foot_pivot).
# test_character_cast.gd compares these values with the schema; change the contract and this file together.

const FRAME_SIZE := 128
const FOOT_PIVOT := Vector2(64, 114)
# Runtime sprites use a padded 160px canvas so normalized poses do not clip. The source contract stays 128px.
const RUNTIME_FRAME_SIZE := 160
const RUNTIME_FOOT_PIVOT := Vector2(80, 130)
# A centered Sprite's position that puts the runtime foot pivot on the node origin.
const SPRITE_OFFSET := Vector2(RUNTIME_FRAME_SIZE / 2.0, RUNTIME_FRAME_SIZE / 2.0) - RUNTIME_FOOT_PIVOT
# Agents stand this many pixels lower than the pivot (unchanged runtime look).
const AGENT_GROUND_SINK := 2.0
# Reference height for fallback fitting; cast profiles and explicit clip scales preserve each character's proportions.
const TARGET_BODY_HEIGHT := 77.0


# Front body height without ears: the body starts at the first row whose opaque width reaches half the widest row
# (ears and other thin tops never do).
static func body_height(image: Image) -> int:
	var used := image.get_used_rect()
	var widths: Array[int] = []
	var widest := 0
	for y in range(used.position.y, used.end.y):
		var width := 0
		for x in range(used.position.x, used.end.x):
			if image.get_pixel(x, y).a > 0.5:
				width += 1
		widths.append(width)
		widest = maxi(widest, width)
	for row in range(widths.size()):
		if widths[row] * 2 >= widest:
			return used.size.y - row
	return used.size.y


# Display scale that fits a character's standing front body height to TARGET_BODY_HEIGHT.
static func fit_scale(frames: SpriteFrames) -> float:
	if frames == null or not frames.has_animation("idle_S") or frames.get_frame_count("idle_S") == 0:
		return 1.0
	var height := body_height(frames.get_frame_texture("idle_S", 0).get_image())
	return TARGET_BODY_HEIGHT / float(height) if height > 0 else 1.0
