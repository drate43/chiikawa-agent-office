extends Node2D

# One encounter reservation and four separate actors. Coordinates match the
# foot anchors, row order and rendering scales in art/creatures/goblin_group.
const GROUP_PATH := "res://assets/candidates/v2_encounter_models/goblin_group.png"
const MEMBERS := preload("res://assets/candidates/v2_encounter_models/goblin_members.png")
const STEPS := preload("res://assets/candidates/v2_encounter_models/goblin_members_walk.png")
const FEET := [Vector2(90, 142), Vector2(241, 159), Vector2(76, 287), Vector2(226, 304)]
const PIVOT := Vector2(160, 304)
const CELL := Vector2(320, 320)
const IDLE_RATES := [0.84, 0.64, 0.95, 0.73]
const STEP_RATES := [1.08, 0.94, 0.85, 1.16]
# Along a horizontal crossing the pair at the leading edge moves first.
# Each interval is a fraction of approved travel, not a wall-clock timer.
const LEFT := [Vector2(0.12, 0.86), Vector2(0.34, 1.0), Vector2(0, 0.69), Vector2(0.23, 0.94)]
const RIGHT := [Vector2(0.32, 1.0), Vector2(0.08, 0.81), Vector2(0.19, 0.94), Vector2(0, 0.73)]

var members: Array[AnimatedSprite2D] = []
var _rest: Array[Vector2] = []
var _start := Vector2.ZERO
var _travel := Vector2.ZERO


func setup(factor: float, sink: float, preview := false) -> void:
	for row in FEET.size():
		var member := AnimatedSprite2D.new()
		member.name = "Goblin%d" % (row + 1)
		member.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		member.sprite_frames = SpriteFrames.new()
		_add_row(member.sprite_frames, &"default", MEMBERS, row)
		if not preview:
			_add_row(member.sprite_frames, &"walk", STEPS, row)
		member.scale = Vector2.ONE * (factor * 0.493 / 0.95)
		member.position = (FEET[row] - PIVOT) * factor + (CELL / 2.0 - PIVOT) * member.scale + Vector2(0, sink)
		_rest.append(member.position)
		members.append(member)
		add_child(member)
		member.speed_scale = IDLE_RATES[row]
		member.play(&"default")
		member.frame = [0, 3, 1, 5][row]


func _add_row(frames: SpriteFrames, key: StringName, atlas: Texture2D, row: int) -> void:
	if not frames.has_animation(key):
		frames.add_animation(key)
	frames.set_animation_speed(key, 6.0)
	for index in 8:
		var tile := AtlasTexture.new()
		tile.atlas = atlas
		tile.region = Rect2(CELL * Vector2(index, row), CELL)
		tile.filter_clip = true
		frames.add_frame(key, tile)


func begin_crossing(target: Vector2) -> void:
	_start = position
	_travel = target - position


func step_from(previous: Vector2, arrived: bool) -> void:
	# Only vary the formation within a validated straight crossing. A blocked
	# group or a Qwen pause never advances on its own.
	var progress := 1.0 if arrived else clampf((_travel.dot(position - _start)) / maxf(_travel.length_squared(), 0.001), 0.0, 1.0)
	var windows := LEFT if _travel.x < 0 else RIGHT
	for row in members.size():
		var member := members[row]
		var old := previous + member.position
		var window: Vector2 = windows[row]
		var individual := clampf(inverse_lerp(window.x, window.y, progress), 0.0, 1.0)
		member.position = _rest[row] + _travel * (individual - progress)
		var walking := individual < 1.0 and not old.is_equal_approx(position + member.position)
		var clip := &"walk" if walking else &"default"
		member.speed_scale = STEP_RATES[row] if walking else IDLE_RATES[row]
		if member.animation != clip:
			member.play(clip)
