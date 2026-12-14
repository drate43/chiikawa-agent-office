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
	"sticker_work": "reviewing",
	"sleeping": "idle", "waking_up": "idle", "grass_pull_hard": "coding",
	"chiikawa_unique_01": "character_unique", "chiikawa_unique_02": "character_unique", "chiikawa_unique_03": "character_unique",
	"hachiware_unique_01": "character_unique", "hachiware_unique_02": "character_unique", "hachiware_unique_03": "character_unique",
	"usagi_unique_01": "character_unique", "usagi_unique_02": "character_unique", "usagi_unique_03": "character_unique",
}
# Runtime copy of the catalog's canon_status per behavior (debug overlay). test_action_clips.gd compares it too.
const BEHAVIOR_CANON := {
	"idle": "inspired", "grass_pull": "verified", "gathering": "verified", "studying": "verified",
	"qualification_exam": "verified", "hunting": "verified", "waiting": "inspired", "receive_reward": "verified",
	"eating": "verified", "resting": "inspired", "surprised": "inspired", "celebrating": "inspired", "disappointed": "inspired",
	"sticker_work": "invented",
	"sleeping": "invented", "waking_up": "invented", "grass_pull_hard": "invented",
	"chiikawa_unique_01": "invented", "chiikawa_unique_02": "invented", "chiikawa_unique_03": "invented",
	"hachiware_unique_01": "invented", "hachiware_unique_02": "invented", "hachiware_unique_03": "invented",
	"usagi_unique_01": "invented", "usagi_unique_02": "invented", "usagi_unique_03": "invented",
}
# BehaviorController's action types that differ from the catalog behavior id.
const ACTION_TYPE_BEHAVIOR := {"exam": "qualification_exam"}
# Actor reaction kinds that stand for a catalog activity.
const REACTION_ACTIVITY := {"approval_wait": "waiting_approval", "startled": "failed", "test_passed": "test_passed", "test_failed": "test_failed"}

var frames := SpriteFrames.new()
var character_id := ""
var by_behavior := {} # behavior -> {direction: animation}
var by_variant := {} # behavior -> ordered [{id, directions, required_props}]
var minimum_durations := {} # animation -> seconds
var interrupt_priorities := {} # animation -> priority
var body_heights := {} # animation -> source body height, excluding ears/props
var display_scales := {} # animation -> explicit uniform display scale for the whole clip
var furniture_animations := {} # animation -> work furniture already drawn in the clip
var weapon_animations := {} # animation -> weapon already drawn in the clip
var animation_ids := {} # avoid name collisions across behaviors
var animation_canons := {} # animation -> manifest canon_status
var animation_approvals := {} # animation -> release gate result


func _init(character_id: String, clip_ids: Array = [], selected_index: String = "") -> void:
	self.character_id = character_id
	frames.remove_animation(&"default")
	var indices := [selected_index] if not selected_index.is_empty() else roots.map(
		func(root): return String(root).path_join("%s_action_clips/index.json" % character_id))
	for index_path: String in indices:
		var index = _read_json(index_path)
		if index is Dictionary and index.get("clips") is Array:
			for entry in index.clips:
				if clip_ids.is_empty() or clip_ids.has(String(entry).get_base_dir()):
					_load_clip(index_path.get_base_dir(), String(entry))
			return


func is_empty() -> bool:
	return by_behavior.is_empty()


func has_animation(animation: String) -> bool:
	return frames.has_animation(animation)


func minimum_duration(animation: String) -> float:
	return float(minimum_durations.get(animation, 0.0))


func interrupt_priority(animation: String) -> int:
	return int(interrupt_priorities.get(animation, 0))


func clip_provenance(animation: String) -> Dictionary:
	return {"canon_status": animation_canons.get(animation, "미확인"),
		"approval_status": animation_approvals.get(animation, "미확인")}


# Clip for a BehaviorController action type; same-activity behaviors (resting/eating) stand in for each other.
func animation_for(action_type: String, direction: String, variant_id: String = "", props: Array = []) -> String:
	var behavior := String(ACTION_TYPE_BEHAVIOR.get(action_type, action_type))
	if not BEHAVIOR_ACTIVITY.has(behavior):
		return ""
	var candidates := [behavior]
	if BEHAVIOR_ACTIVITY[behavior] == "character_unique" or behavior in ["sleeping", "waking_up", "grass_pull_hard"]:
		return _pick(candidates, direction, variant_id, props)
	for other in BEHAVIOR_ACTIVITY:
		if BEHAVIOR_ACTIVITY[other] == BEHAVIOR_ACTIVITY[behavior] and other != behavior and other not in ["sleeping", "waking_up", "grass_pull_hard"] and BEHAVIOR_ACTIVITY[other] != "character_unique":
			candidates.append(other)
	return _pick(candidates, direction, variant_id, props)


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
func _pick(candidates: Array, direction: String, variant_id: String = "", props: Array = []) -> String:
	for behavior in candidates:
		var entries: Array = by_variant.get(behavior, [])
		if not variant_id.is_empty():
			for entry in entries:
				if entry.id == variant_id:
					var selected := _pick_variant(entry, direction, props)
					if not selected.is_empty():
						return selected
		for entry in entries:
			var selected := _pick_variant(entry, direction, props)
			if not selected.is_empty():
				return selected
	return ""


func _pick_variant(entry: Dictionary, direction: String, props: Array) -> String:
	for required in entry.required_props:
		if not props.has(String(required)):
			return ""
	var directions: Dictionary = entry.directions
	if directions.has(direction):
		return String(directions[direction])
	return String(directions.get("S", ""))


func merge_into(target: SpriteFrames) -> void:
	for animation in frames.get_animation_names():
		if target.has_animation(animation):
			continue
		target.add_animation(animation)
		target.set_animation_speed(animation, frames.get_animation_speed(animation))
		target.set_animation_loop(animation, frames.get_animation_loop(animation))
		for frame in range(frames.get_frame_count(animation)):
			target.add_frame(animation, frames.get_frame_texture(animation, frame), frames.get_frame_duration(animation, frame))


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
	var animation_id := String(manifest.get("animation_id", manifest.action_id))
	if animation_ids.has(animation_id):
		push_warning("Action clip skipped (%s): duplicate animation_id %s" % [manifest_path, animation_id])
		return
	animation_ids[animation_id] = true
	var mirrored: Dictionary = manifest.get("mirrored_from", {})
	var drawn: Array = manifest.directions.filter(func(direction): return not mirrored.has(direction))
	var count := int(manifest.frames_per_direction)
	var frame_times: Array = manifest.get("frame_durations_ms", [])
	var fps := float(manifest.fps)
	var size := FrameGeometry.FRAME_SIZE
	var directions := {}
	for direction in manifest.directions:
		var source: String = mirrored.get(direction, direction)
		var row := drawn.find(source)
		var animation := "clip_%s_%s" % [animation_id, direction]
		frames.add_animation(animation)
		frames.set_animation_speed(animation, fps)
		frames.set_animation_loop(animation, manifest.loop_policy == "loop")
		for column in range(count):
			var image := sheet.get_region(Rect2i(column * size, row * size, size, size))
			if mirrored.has(direction):
				image.flip_x()
			# Filter individual cells so adjacent poses never bleed into a reduced sprite.
			if "_toon_v2/" in manifest_path or "/hachiware_hunt_v2/" in manifest_path:
				image.generate_mipmaps()
			var duration := 1.0 if frame_times.is_empty() else float(frame_times[column]) * fps / 1000.0
			frames.add_frame(animation, ImageTexture.create_from_image(image), duration)
		directions[direction] = animation
		minimum_durations[animation] = float(manifest.get("minimum_duration", 0.0))
		interrupt_priorities[animation] = int(manifest.get("interrupt_priority", 0))
		if manifest.has("body_height"):
			body_heights[animation] = float(manifest.body_height)
		if manifest.has("display_scale"):
			display_scales[animation] = float(manifest.display_scale)
		weapon_animations[animation] = bool(manifest.get("weapon_in_art", false))
		furniture_animations[animation] = bool(manifest.get("furniture_in_art", false))
		animation_canons[animation] = String(manifest.get("canon_status", "미확인"))
		animation_approvals[animation] = "승인 결과" if manifest_path.begins_with("res://assets/generated/") else "미확인"
	if not by_behavior.has(behavior):
		by_behavior[behavior] = directions
	if not by_variant.has(behavior):
		by_variant[behavior] = []
	by_variant[behavior].append({"id": animation_id, "directions": directions, "required_props": manifest.get("required_props", [])})


func _validate(manifest) -> String:
	if not manifest is Dictionary:
		return "manifest could not load"
	for key in ["behavior", "directions", "frames_per_direction", "fps", "loop_policy", "sheet_path"]:
		if not manifest.has(key):
			return "missing " + key
	if int(manifest.get("frame_size", 0)) != FrameGeometry.FRAME_SIZE:
		return "frame_size differs from the contract"
	if String(manifest.get("character_id", "")) != character_id:
		return "character_id differs from the index"
	if String(manifest.get("action_id", "")).is_empty() or String(manifest.get("animation_id", manifest.get("action_id", ""))).is_empty():
		return "missing action_id or animation_id"
	if not manifest.get("required_props", []) is Array:
		return "required_props must be an array"
	if manifest.has("frame_durations_ms"):
		var times: Variant = manifest.frame_durations_ms
		if not times is Array or times.size() != int(manifest.frames_per_direction):
			return "frame_durations_ms must list one duration per frame"
		for duration: Variant in times:
			if not (duration is float or duration is int) or not is_finite(float(duration)) or float(duration) <= 0.0:
				return "frame_durations_ms values must be positive finite numbers"
	if manifest.has("display_scale"):
		var scale_value = manifest.display_scale
		if not (scale_value is float or scale_value is int) or not is_finite(float(scale_value)) or float(scale_value) <= 0.0:
			return "display_scale must be a positive finite number"
	if manifest.has("body_height"):
		var height = manifest.body_height
		if not (height is float or height is int) or float(height) <= 0.0 or float(height) > FrameGeometry.FRAME_SIZE:
			return "body_height must be between 0 and frame_size"
	if manifest.has("weapon_in_art") and not manifest.weapon_in_art is bool:
		return "weapon_in_art must be a boolean"
	if manifest.has("furniture_in_art") and not manifest.furniture_in_art is bool:
		return "furniture_in_art must be a boolean"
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
