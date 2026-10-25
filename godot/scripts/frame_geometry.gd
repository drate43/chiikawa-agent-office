extends RefCounted
# Runtime copy of the sprite geometry contract (contracts/schemas/action.schema.json: frame_size, foot_pivot).
# test_character_cast.gd compares these values with the schema; change the contract and this file together.

const FRAME_SIZE := 128
const FOOT_PIVOT := Vector2(64, 114)
# A centered Sprite's position that puts the foot pivot on the node origin.
const SPRITE_OFFSET := Vector2(FRAME_SIZE / 2.0, FRAME_SIZE / 2.0) - FOOT_PIVOT
# Agents stand this many pixels lower than the pivot (unchanged runtime look).
const AGENT_GROUND_SINK := 2.0
