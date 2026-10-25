extends RefCounted
# Runtime copy of the sprite geometry contract (contracts/schemas/action.schema.json: frame_size, foot_pivot).
# test_character_cast.gd compares these values with the schema; change the contract and this file together.

const FRAME_SIZE := 128
const FOOT_PIVOT := Vector2(64, 114)
# A centered Sprite's position that puts the foot pivot on the node origin.
const SPRITE_OFFSET := Vector2(FRAME_SIZE / 2.0, FRAME_SIZE / 2.0) - FOOT_PIVOT
# Agents stand this many pixels lower than the pivot (unchanged runtime look).
const AGENT_GROUND_SINK := 2.0
# Every character is shown at this front body height; art of any size is scaled to fit (agreed 2026-10-25).
const TARGET_BODY_HEIGHT := 85.0


# Display scale that fits a character's standing front to TARGET_BODY_HEIGHT.
static func fit_scale(frames: SpriteFrames) -> float:
	if frames == null or not frames.has_animation("idle_S") or frames.get_frame_count("idle_S") == 0:
		return 1.0
	var visible_height := frames.get_frame_texture("idle_S", 0).get_image().get_used_rect().size.y
	return TARGET_BODY_HEIGHT / float(visible_height) if visible_height > 0 else 1.0
