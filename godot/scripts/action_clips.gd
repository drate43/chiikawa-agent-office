extends RefCounted
# Contract action clips (contracts/schemas/action.schema.json) of one character, found through a per-character index.
# Index: <root><character_id>_action_clips/index.json = {"version": 1, "clips": ["<manifest path relative to the index>", ...]}.
# Sheet layout: rows = drawn directions in `directions` order (mirrored_from targets get no row), columns = frames.
# Adding a clip = a manifest + sheet + one index entry; see docs/D6B_ACTION_CLIPS.md.

const FrameGeometry := preload("res://scripts/frame_geometry.gd")
# Searched in order; tests point this at a fixture folder.
static var roots: Array = ["res://assets/generated/", "res://assets/candidates/"]


static func set_roots(value: Array) -> void:
	roots = value

# Runtime copy of contracts/action_catalog.json (behavior -> activity). test_action_clips.gd compares it with the catalog.
const BEHAVIOR_ACTIVITY := {
	"idle": "neutral", "grass_pull": "coding", "gathering": "researching", "studying": "planning",
	"qualification_exam": "testing", "hunting": "debugging", "waiting": "waiting_approval",
	"receive_reward": "completed", "eating": "idle", "resting": "idle", "surprised": "failed",
	"celebrating": "test_passed", "disappointed": "test_failed",
}
# Runtime copy of the catalog's canon_status per behavior (debug overlay). test_action_clips.gd compares it too.
const BEHAVIOR_CANON := {
	"idle": "inspired", "grass_pull": "verified", "gathering": "inspired", "studying": "verified",
	"qualification_exam": "inspired", "hunting": "verified", "waiting": "inspired", "receive_reward": "verified",
	"eating": "verified", "resting": "inspired", "surprised": "inspired", "celebrating": "inspired", "disappointed": "inspired",
}
# BehaviorController's action types that differ from the catalog behavior id.
const ACTION_TYPE_BEHAVIOR := {"exam": "qualification_exam"}
# Actor reaction kinds that stand for a catalog activity.
const REACTION_ACTIVITY := {"approval_wait": "waiting_approval", "startled": "failed", "test_passed": "test_passed", "test_failed": "test_failed"}

var frames := SpriteFrames.new()
var by_behavior := {} # behavior -> {direction: animation}
var minimum_durations := {} # animation -> seconds


func _init(character_id: String) -> void:
	frames.remove_animation(&"default")
	for root in roots:
		var index_path := String(root).path_join("%s_action_clips/index.json" % character_id)
		var index = _read_json(index_path)
		if index is Dictionary and index.get("clips") is Array:
			for entry in index.clips:
				_load_clip(index_path.get_base_dir(), String(entry))
			return


func is_empty() -> bool:
	return by_behavior.is_empty()


func has_animation(animation: String) -> bool:
	return frames.has_animation(animation)


func minimum_duration(animation: String) -> float:
	return float(minimum_durations.get(animation, 0.0))


# Clip for a BehaviorController action type; same-activity behaviors (resting/eating) stand in for each other.
func animation_for(action_type: String, direction: String) -> String:
	var behavior := String(ACTION_TYPE_BEHAVIOR.get(action_type, action_type))
	if not BEHAVIOR_ACTIVITY.has(behavior):
		return ""
	var candidates := [behavior]
	for other in BEHAVIOR_ACTIVITY:
		if BEHAVIOR_ACTIVITY[other] == BEHAVIOR_ACTIVITY[behavior] and other != behavior:
			candidates.append(other)
	return _pick(candidates, direction)


# Clip for an actor reaction kind (startled, test_passed, test_failed); "" for other kinds.
func reaction_animation(kind: String, direction: String) -> String:
	if not REACTION_ACTIVITY.has(kind):
		return ""
	var candidates := []
	for behavior in BEHAVIOR_ACTIVITY:
		if BEHAVIOR_ACTIVITY[behavior] == REACTION_ACTIVITY[kind]:
			candidates.append(behavior)
	return _pick(candidates, direction)


# Exact direction, otherwise a front (S) clip; other directions are never guessed.
func _pick(candidates: Array, direction: String) -> String:
	for behavior in candidates:
		var directions: Dictionary = by_behavior.get(behavior, {})
		if directions.has(direction):
			return directions[direction]
		if directions.has("S"):
			return directions["S"]
	return ""


func merge_into(target: SpriteFrames) -> void:
	for animation in frames.get_animation_names():
		if target.has_animation(animation):
			continue
		target.add_animation(animation)
		target.set_animation_speed(animation, frames.get_animation_speed(animation))
		target.set_animation_loop(animation, frames.get_animation_loop(animation))
		for frame in range(frames.get_frame_count(animation)):
			target.add_frame(animation, frames.get_frame_texture(animation, frame))


func _load_clip(folder: String, entry: String) -> void:
	var manifest_path := entry if entry.begins_with("res://") else folder.path_join(entry)
	var manifest = _read_json(manifest_path)
	var problem := _validate(manifest)
	var sheet: Image = null
	if problem.is_empty():
		var sheet_path := String(manifest.sheet_path)
		sheet = _load_image(sheet_path if sheet_path.begins_with("res://") else manifest_path.get_base_dir().path_join(sheet_path))
		problem = "sheet could not load" if sheet == null else _sheet_problem(manifest, sheet)
	if not problem.is_empty():
		push_warning("Action clip skipped (%s): %s" % [manifest_path, problem])
		return
	var behavior := String(manifest.behavior)
	if by_behavior.has(behavior):
		return # several clips may share a behavior; the first indexed one plays
	var mirrored: Dictionary = manifest.get("mirrored_from", {})
	var drawn: Array = manifest.directions.filter(func(direction): return not mirrored.has(direction))
	var count := int(manifest.frames_per_direction)
	var size := FrameGeometry.FRAME_SIZE
	by_behavior[behavior] = {}
	for direction in manifest.directions:
		var source: String = mirrored.get(direction, direction)
		var row := drawn.find(source)
		var animation := "clip_%s_%s" % [behavior, direction]
		frames.add_animation(animation)
		frames.set_animation_speed(animation, float(manifest.fps))
		frames.set_animation_loop(animation, manifest.loop_policy == "loop")
		for column in range(count):
			var image := sheet.get_region(Rect2i(column * size, row * size, size, size))
			if mirrored.has(direction):
				image.flip_x()
			frames.add_frame(animation, ImageTexture.create_from_image(image))
		by_behavior[behavior][direction] = animation
		minimum_durations[animation] = float(manifest.get("minimum_duration", 0.0))


func _validate(manifest) -> String:
	if not manifest is Dictionary:
		return "manifest could not load"
	for key in ["behavior", "directions", "frames_per_direction", "fps", "loop_policy", "sheet_path"]:
		if not manifest.has(key):
			return "missing " + key
	if int(manifest.get("frame_size", 0)) != FrameGeometry.FRAME_SIZE:
		return "frame_size differs from the contract"
	var pivot = manifest.get("foot_pivot", [])
	if not pivot is Array or pivot.size() != 2 or Vector2(pivot[0], pivot[1]) != FrameGeometry.FOOT_PIVOT:
		return "foot_pivot differs from the contract"
	if not BEHAVIOR_ACTIVITY.has(String(manifest.behavior)):
		return "unknown behavior " + String(manifest.behavior)
	var mirrored: Dictionary = manifest.get("mirrored_from", {})
	for target in mirrored:
		if not manifest.directions.has(target) or not manifest.directions.has(mirrored[target]) or mirrored.has(mirrored[target]):
			return "invalid mirrored_from"
	return ""


func _sheet_problem(manifest: Dictionary, sheet: Image) -> String:
	var mirrored: Dictionary = manifest.get("mirrored_from", {})
	var rows: int = manifest.directions.size() - mirrored.size()
	var size := FrameGeometry.FRAME_SIZE
	if sheet.get_size() != Vector2i(int(manifest.frames_per_direction) * size, rows * size):
		return "sheet is %s, expected %dx%d" % [sheet.get_size(), int(manifest.frames_per_direction) * size, rows * size]
	return ""


# Imported resource when it exists (exported builds), raw file otherwise (fresh files, tests).
func _load_image(path: String) -> Image:
	var image: Image = null
	if ResourceLoader.exists(path):
		var texture = load(path)
		image = texture.get_image() if texture is Texture2D else null
	elif FileAccess.file_exists(path):
		image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if image != null:
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
	return image


func _read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	return null if file == null else JSON.parse_string(file.get_as_text())
