extends SceneTree
# Import the five remaining v1 character action sheets as local-only candidate clips.
# godot --headless --path godot --script res://tests/build_v1_extra_cast_clips.gd -- <agent-office-next dir>

const FRAME_SIZE := 128
const FOOT := Vector2(64, 114)
const CAST := {
	"momonga": {"v1": "momonga", "behaviors": {
		"ramen": "eating", "cute-pose": "celebrating", "tail": "resting", "rice-ball": "resting",
		"field-work": "grass_pull", "look-around": "waiting", "ask-comfort": "disappointed",
		"job-ticket": "waiting", "grass-inspection": "receive_reward", "signature-reaction": "surprised"}},
	"kurimanju": {"v1": "kuri", "behaviors": {
		"ramen": "eating", "sip": "eating", "snack": "eating", "lesson": "studying",
		"field-work": "grass_pull", "look-around": "waiting", "job-ticket": "waiting",
		"grass-inspection": "receive_reward", "signature-reaction": "celebrating"}},
	"rakko": {"v1": "rakko", "behaviors": {
		"ramen": "eating", "mentor": "studying", "dessert": "eating", "read": "studying",
		"field-work": "grass_pull", "look-around": "waiting", "job-ticket": "waiting",
		"grass-inspection": "receive_reward", "signature-reaction": "celebrating"}},
	"shisa": {"v1": "shisa", "behaviors": {
		"ramen": "eating", "study": "studying", "serve": "receive_reward", "noodles": "eating",
		"field-work": "grass_pull", "look-around": "waiting", "job-ticket": "waiting",
		"grass-inspection": "receive_reward", "signature-reaction": "celebrating"}},
	"kani": {"v1": "kani", "behaviors": {
		"ramen": "eating", "book": "studying", "gift": "receive_reward", "rice-ball": "resting",
		"field-work": "grass_pull", "look-around": "waiting", "sort-books": "studying",
		"job-ticket": "waiting", "grass-inspection": "receive_reward", "signature-reaction": "celebrating"}},
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Pass the agent-office-next directory after --")
		quit(1)
		return
	var source: String = args[0]
	var actions = _read_json(source.path_join("src/character-actions.json"))
	var layouts = _read_json(source.path_join("public/assets/character-actions/frame-layout.json"))
	var walk_bounds = _read_json(source.path_join("public/assets/shisa/frame-bounds.json"))
	if not actions is Dictionary or not layouts is Dictionary or not walk_bounds is Dictionary:
		push_error("v1 action data could not load")
		quit(1)
		return
	for character_id in CAST:
		var spec: Dictionary = CAST[character_id]
		var entries: Array = []
		for clip in actions.clips[spec.v1]:
			var clip_id := String(clip.id)
			var behavior := String(spec.behaviors.get(clip_id, ""))
			if behavior.is_empty():
				push_error("unmapped v1 clip %s/%s" % [spec.v1, clip_id])
				quit(1)
				return
			var action_id := "%s_v1_%s" % [character_id, clip_id.replace("-", "_")]
			var sheet_file := source.path_join("public/assets/character-actions/%s.png" % clip.sheet)
			var sheet := Image.load_from_file(sheet_file)
			if sheet == null:
				push_error("missing v1 sheet " + sheet_file)
				quit(1)
				return
			var crops: Array = []
			var scale := INF
			for frame in clip.frames:
				var part: Dictionary = layouts[clip.sheet].frames[int(clip.row) * 4 + int(frame)]
				var rect := Rect2i(part.rect[0], part.rect[1], part.rect[2], part.rect[3])
				var anchor := Vector2(part.anchor[0], part.anchor[1]) - Vector2(rect.position)
				crops.append({"rect": rect, "anchor": anchor})
				# Fit the complete action around the shared foot pivot without clipping any frame.
				scale = minf(scale, 88.0 / float(rect.size.y))
				scale = minf(scale, 63.0 / maxf(anchor.x, 1.0))
				scale = minf(scale, 63.0 / maxf(rect.size.x - anchor.x, 1.0))
				scale = minf(scale, 113.0 / maxf(anchor.y, 1.0))
				scale = minf(scale, 13.0 / maxf(rect.size.y - anchor.y, 1.0))
			var image := Image.create(crops.size() * FRAME_SIZE, FRAME_SIZE, false, Image.FORMAT_RGBA8)
			for column in range(crops.size()):
				var crop: Dictionary = crops[column]
				var frame_image := sheet.get_region(crop.rect)
				frame_image.fix_alpha_edges()
				var size := Vector2i(maxi(1, roundi(crop.rect.size.x * scale)), maxi(1, roundi(crop.rect.size.y * scale)))
				frame_image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
				var at := Vector2i((FOOT - crop.anchor * scale).round()) + Vector2i(column * FRAME_SIZE, 0)
				image.blend_rect(frame_image, Rect2i(Vector2i.ZERO, size), at)
			var folder := "res://assets/candidates/%s_action_clips/%s" % [character_id, action_id]
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
			var png_path := ProjectSettings.globalize_path(folder + "/sheet.png")
			if image.save_png(png_path) != OK:
				push_error("could not write " + png_path)
				quit(1)
				return
			var total_ms := 0.0
			for duration in clip.durations:
				total_ms += float(duration)
			var manifest := {
				"version": 1, "character_id": character_id, "action_id": action_id,
				"animation_id": action_id, "behavior": behavior, "directions": ["S"],
				"frames_per_direction": crops.size(), "fps": snappedf(crops.size() * 1000.0 / total_ms, 0.001),
				"frame_size": FRAME_SIZE, "foot_pivot": [64, 114],
				"loop_policy": "once" if behavior in ["celebrating", "surprised", "disappointed", "receive_reward"] else "loop",
				"canon_status": "invented", "original_reference_url": "",
				"sheet_path": "sheet.png", "sheet_sha256": FileAccess.get_sha256(png_path),
				"source_sheet_path": "public/assets/character-actions/%s.png" % clip.sheet,
				"source_sheet_sha256": FileAccess.get_sha256(sheet_file),
				"temporary_source": "agent-office-next v1 clip %s/%s (%s row %d)" % [spec.v1, clip_id, clip.sheet, int(clip.row)],
				"v1_clip_id": clip_id, "frame_durations_ms": clip.durations,
				"distribution_allowed": false, "representative_picture": behavior != _literal_behavior(clip_id),
			}
			_write_json(ProjectSettings.globalize_path(folder + "/action.json"), manifest)
			entries.append(action_id + "/action.json")
		var index_path := ProjectSettings.globalize_path("res://assets/candidates/%s_action_clips/index.json" % character_id)
		_write_json(index_path, {"version": 1, "character_id": character_id, "clips": entries})
		_build_walk_and_idle(source, character_id, String(spec.v1), walk_bounds[spec.v1].walk)
		print("%s v1 candidate clips: %d" % [character_id, entries.size()])
	quit()


func _build_walk_and_idle(source: String, character_id: String, v1_id: String, bounds: Array) -> void:
	var source_folder := source.path_join("public/assets/shisa/%s" % v1_id)
	var walk_path := source_folder.path_join("walk.webp")
	var walk := Image.load_from_file(walk_path)
	var target := "res://assets/candidates/%s_v1_walk_candidate" % character_id
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target))
	if walk == null or bounds.size() != 16:
		push_error("missing four-direction walk source for " + character_id)
		quit(1)
		return
	var max_width := 0
	var max_height := 0
	for box in bounds:
		max_width = maxi(max_width, int(box[2]))
		max_height = maxi(max_height, int(box[3]))
	var factor := minf(124.0 / float(max_width), 88.0 / float(max_height))
	var sheet := Image.create(4 * FRAME_SIZE, 4 * FRAME_SIZE, false, Image.FORMAT_RGBA8)
	for index in range(bounds.size()):
		var box: Array = bounds[index]
		var frame := walk.get_region(Rect2i(int(box[0]), int(box[1]), int(box[2]), int(box[3])))
		frame.fix_alpha_edges()
		var size := Vector2i(maxi(1, roundi(frame.get_width() * factor)), maxi(1, roundi(frame.get_height() * factor)))
		frame.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		var at := Vector2i(index % 4 * FRAME_SIZE + (FRAME_SIZE - size.x) / 2, index / 4 * FRAME_SIZE + 114 - size.y)
		sheet.blend_rect(frame, Rect2i(Vector2i.ZERO, size), at)
	var output_walk := ProjectSettings.globalize_path(target + "/walk_4dir.png")
	sheet.save_png(output_walk)
	var manifest := {
		"character_id": character_id, "candidate_type": "v1_four_direction_walk", "distribution_allowed": false,
		"directions_by_row": ["S", "E", "N", "W"], "frames_per_direction": 4,
		"frame_size": FRAME_SIZE, "foot_pivot": [64, 114], "sheet_path": "walk_4dir.png",
		"sheet_sha256": FileAccess.get_sha256(output_walk),
		"source_sheet_path": "public/assets/shisa/%s/walk.webp" % v1_id,
		"source_sheet_sha256": FileAccess.get_sha256(walk_path),
		"source_bounds_path": "public/assets/shisa/frame-bounds.json",
		"source_bounds_sha256": FileAccess.get_sha256(source.path_join("public/assets/shisa/frame-bounds.json")),
		"source_direction_mapping": "agent-office-next/src/office-scene.ts:632",
		"note": "Only four cardinal directions exist in v1. Not a completed eight-direction animation manifest."
	}
	for state in ["open", "closed"]:
		var source_static := source_folder.path_join("eyes_%s.png" % state)
		var original := Image.load_from_file(source_static)
		if original == null:
			continue
		var used := original.get_used_rect()
		var figure := original.get_region(used)
		figure.fix_alpha_edges()
		var static_factor := minf(124.0 / float(figure.get_width()), 88.0 / float(figure.get_height()))
		var static_size := Vector2i(maxi(1, roundi(figure.get_width() * static_factor)), maxi(1, roundi(figure.get_height() * static_factor)))
		figure.resize(static_size.x, static_size.y, Image.INTERPOLATE_LANCZOS)
		var canvas := Image.create(FRAME_SIZE, FRAME_SIZE, false, Image.FORMAT_RGBA8)
		canvas.blend_rect(figure, Rect2i(Vector2i.ZERO, static_size), Vector2i((FRAME_SIZE - static_size.x) / 2, 114 - static_size.y))
		var output_static := ProjectSettings.globalize_path(target + "/idle_%s.png" % state)
		canvas.save_png(output_static)
		manifest["idle_%s" % state] = {"path": "idle_%s.png" % state,
			"sha256": FileAccess.get_sha256(output_static),
			"source_path": "public/assets/shisa/%s/eyes_%s.png" % [v1_id, state],
			"source_sha256": FileAccess.get_sha256(source_static)}
	_write_json(ProjectSettings.globalize_path(target + "/candidate.json"), manifest)


func _literal_behavior(clip_id: String) -> String:
	return {"ramen": "eating", "field-work": "grass_pull", "study": "studying", "read": "studying",
		"look-around": "waiting", "grass-inspection": "receive_reward", "rice-ball": "resting",
		"signature-reaction": "celebrating"}.get(clip_id, "")


func _read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	return null if file == null else JSON.parse_string(file.get_as_text())


func _write_json(path: String, data: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t") + "\n")
