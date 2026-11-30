extends Sprite2D

const ART_ROOT := "res://assets/candidates/blender_background_visitor/"
const WAITING_ART := preload(ART_ROOT + "front_arms/background_visitor_0001.png")
const WAITING_MANIFEST := preload(ART_ROOT + "front_arms/sprites.json")
const DISPLAY_SCALE := 0.27
const FRAME_RATE := 6.0
const FRAME_COUNT := 4
# The authored planted foot moves about 9.365 source pixels per frame.
const TURN_OFFSET := Vector2(9.365 * DISPLAY_SCALE * FRAME_COUNT, 0)
const WALK_TIME := FRAME_COUNT / FRAME_RATE
const PHASE_DURATIONS := [4.0, WALK_TIME, 3.0, WALK_TIME]

var _anchor: Vector2
var _clips := {}
var _phase := 0
var _elapsed := 0.0


func configure(anchor: Vector2) -> void:
	_anchor = anchor
	position = anchor
	centered = false
	scale = Vector2.ONE * DISPLAY_SCALE
	z_index = 2
	var pivot: Array = WAITING_MANIFEST.data.assets.background_visitor.frames[0].pivot
	texture = WAITING_ART
	offset = -Vector2(pivot[0], pivot[1])
	var idle := _load_clip("walk_cycle/idle", 1)
	var right := _load_clip("walk_cycle/right", FRAME_COUNT)
	var left := _load_clip("walk_cycle/left", FRAME_COUNT)
	if idle.is_empty() or right.is_empty() or left.is_empty():
		return
	_clips = {"idle": idle, "right": right, "left": left}
	tick(0.0)


func tick(delta: float) -> void:
	if _clips.is_empty():
		return
	_elapsed += delta
	while _elapsed >= PHASE_DURATIONS[_phase]:
		_elapsed -= PHASE_DURATIONS[_phase]
		_phase = (_phase + 1) % PHASE_DURATIONS.size()

	var frame: Dictionary = _clips.idle[0]
	position = _anchor + TURN_OFFSET if _phase == 2 else _anchor
	if _phase == 1 or _phase == 3:
		var progress := _elapsed / WALK_TIME
		var going_right := _phase == 1
		position = _anchor + TURN_OFFSET * (progress if going_right else 1.0 - progress)
		var frames: Array = _clips.right if going_right else _clips.left
		frame = frames[mini(int(_elapsed * FRAME_RATE), FRAME_COUNT - 1)]
	texture = frame.texture
	offset = -frame.pivot


func _load_clip(clip: String, frame_count: int) -> Array[Dictionary]:
	var directory := ART_ROOT + clip + "/"
	var manifest_path := directory + "sprites.json"
	if not ResourceLoader.exists(manifest_path, "JSON"):
		return []
	var manifest := load(manifest_path) as JSON
	var entries: Array = manifest.data.assets.background_visitor.frames
	if entries.size() != frame_count:
		return []
	var frames: Array[Dictionary] = []
	for entry in entries:
		var image_path := directory + String(entry.file)
		if not ResourceLoader.exists(image_path, "Texture2D"):
			return []
		frames.append({
			"texture": load(image_path) as Texture2D,
			"pivot": Vector2(entry.pivot[0], entry.pivot[1]),
		})
	return frames
