extends SceneTree
# Converts the earlier v1 project's action clips into contract action clips (TEMPORARY art, local PoC only).
# godot --headless --path godot --script res://tests/build_v1_temp_clips.gd -- <agent-office-next dir> [preview dir] [clip|char] [missing]
# Output: res://assets/candidates/<character_id>_action_clips/{index.json, <behavior>/action.json + sheet.png}.
# Each frame is cropped with the v1 rect, scaled and placed so the v1 foot anchor lands on the contract pivot.
# Scale: scale_mode "char" = one factor per character (median of the clip factors), "clip" = one per clip.
# The mapping below is the only place that decides which v1 clip stands for which catalog behavior.

const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const CATALOG := "../contracts/action_catalog.json"
# The separated weeding sheet has no grass (v1 drew it as a separate layer); the combined sheet shares its layout.
const SHEET_FILE := {"chiikawa-weeding": "chiikawa-weeding-before-grass-separation"}
const ARMOR_HEIGHT := 104
# A value is a v1 clip id (honest match), or {"clip": id, "pick": [positions in the clip's frame list], "proxy": true}
# for a stand-in picture where no v1 clip has the same meaning (marked "representative" in v1_temp_clips_SOURCE.md).
# hunting is drawn facing E only (front picture) and W is its mirror.
const CAST := {
	"chiikawa": {"v1": "chiikawa", "walk": "res://assets/candidates/chiikawa_walk_v2_runtime/walk.res", "clips": {
		"grass_pull": "pull-grass", "gathering": "field-work", "studying": "study", "qualification_exam": "study-writing",
		"eating": "ramen", "receive_reward": "grass-inspection", "celebrating": "signature-reaction", "resting": "rice-ball",
		"idle": {"clip": "signature-reaction", "pick": [0], "proxy": true},
		"waiting": {"clip": "look-around", "proxy": true},
		"surprised": {"clip": "signature-reaction", "pick": [1, 2], "proxy": true},
		"disappointed": {"clip": "signature-reaction", "pick": [0, 1], "proxy": true},
		"hunting": {"clip": "look-around", "pick": [2, 3], "proxy": true},
		"chiikawa_unique_02": {"clip": "signature-reaction", "pick": [0, 1], "proxy": true},
		"chiikawa_unique_03": {"clip": "signature-reaction", "pick": [1, 2, 3], "proxy": true}}},
	"hachiware": {"v1": "hachi", "walk": "res://assets/candidates/hachiware_actions_v2/walk_placeholder.res", "clips": {
		"grass_pull": "field-work", "studying": "study", "eating": "ramen", "resting": "guitar", "receive_reward": "grass-inspection",
		"idle": {"clip": "signature-reaction", "pick": [0], "proxy": true},
		"gathering": {"clip": "look-around", "proxy": true},
		"qualification_exam": {"clip": "study", "pick": [1, 2], "proxy": true},
		"waiting": {"clip": "look-around", "pick": [0, 1], "proxy": true},
		"celebrating": {"clip": "signature-reaction", "pick": [1, 2, 3], "proxy": true},
		"surprised": {"clip": "signature-reaction", "pick": [1, 2], "proxy": true},
		"disappointed": {"clip": "signature-reaction", "pick": [0, 4], "proxy": true},
		"hunting": {"clip": "look-around", "pick": [2, 3], "proxy": true},
		"hachiware_unique_02": {"clip": "signature-reaction", "pick": [0, 1, 2], "proxy": true},
		"hachiware_unique_03": {"clip": "signature-reaction", "pick": [1, 2, 3], "proxy": true}}},
	"usagi": {"v1": "usagi", "walk": "res://assets/candidates/usagi_walk_runtime/walk.res", "clips": {
		"grass_pull": "field-work", "eating": "ramen", "receive_reward": "grass-inspection", "celebrating": "signature-reaction", "resting": "rice-ball",
		"hunting": {"clip": "pole", "pick": [1, 2], "proxy": true},
		"idle": {"clip": "signature-reaction", "pick": [0], "proxy": true},
		"gathering": {"clip": "field-work", "pick": [2, 3], "proxy": true},
		"studying": {"clip": "look-around", "pick": [0, 1], "proxy": true},
		"qualification_exam": {"clip": "look-around", "pick": [1, 2], "proxy": true},
		"waiting": {"clip": "look-around", "proxy": true},
		"surprised": {"clip": "signature-reaction", "pick": [1, 2], "proxy": true},
		"disappointed": {"clip": "signature-reaction", "pick": [0, 4], "proxy": true},
		"usagi_unique_01": {"clip": "dance", "scale": 0.98, "proxy": true},
		"usagi_unique_02": {"clip": "pole", "pick": [0, 1, 3], "proxy": true}}},
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var v1_root: String = args[0] if args.size() > 0 else ""
	var preview_dir: String = args[1] if args.size() > 1 else ""
	var scale_mode: String = args[2] if args.size() > 2 else "char"
	var only_missing: bool = args.size() > 3 and args[3] == "missing"
	var v1_clips = _read_json(v1_root.path_join("src/character-actions.json"))
	var layouts = _read_json(v1_root.path_join("public/assets/character-actions/frame-layout.json"))
	var catalog = _read_json(ProjectSettings.globalize_path("res://").path_join(CATALOG))
	if v1_clips == null or layouts == null or catalog == null:
		push_error("v1 sources or catalog could not load")
		quit(1)
		return
	var behaviors := {}
	for entry in catalog.behaviors:
		behaviors[entry.behavior] = entry
	var sheets := {}
	for character_id in CAST:
		var cast: Dictionary = CAST[character_id]
		var out_dir := "res://assets/candidates/%s_action_clips" % character_id
		var old_index = _read_json(ProjectSettings.globalize_path(out_dir + "/index.json")) if only_missing else null
		var index_entries: Array = old_index.clips.duplicate() if old_index is Dictionary else []
		var walk: SpriteFrames = load(cast.walk)
		var target := float(FrameGeometry.body_height(walk.get_frame_texture("idle_S", 0).get_image()))
		var by_id := {}
		for clip in v1_clips.clips[cast.v1]:
			by_id[clip.id] = clip
		# Pass 1: crops and the factor each clip would need on its own.
		var built := {}
		var factors: Array[float] = []
		for behavior in cast.clips:
			if only_missing and FileAccess.file_exists(ProjectSettings.globalize_path("%s/%s/action.json" % [out_dir, behavior])):
				continue
			var spec = cast.clips[behavior]
			var clip: Dictionary = by_id[spec if spec is String else spec.clip]
			var positions: Array = range(clip.frames.size()) if spec is String or not spec.has("pick") else spec.pick
			var sheet_path := v1_root.path_join("public/assets/character-actions/%s.png" % SHEET_FILE.get(clip.sheet, clip.sheet))
			if not sheets.has(sheet_path):
				sheets[sheet_path] = Image.load_from_file(sheet_path)
			var crops: Array = []
			var durations: Array = []
			for position in positions:
				var frame_number = clip.frames[position]
				durations.append(clip.durations[position])
				var rect_data: Dictionary = layouts[clip.sheet].frames[int(clip.row) * 4 + int(frame_number)]
				crops.append({"rect": Rect2i(rect_data.rect[0], rect_data.rect[1], rect_data.rect[2], rect_data.rect[3]), "anchor": Vector2(rect_data.anchor[0], rect_data.anchor[1])})
			var first: Rect2i = crops[0].rect
			var height := FrameGeometry.body_height(sheets[sheet_path].get_region(first))
			var factor := target / float(height)
			if spec is Dictionary:
				factor *= float(spec.get("scale", 1.0))
			factors.append(factor)
			built[behavior] = {"clip": clip, "durations": durations, "proxy": spec is Dictionary, "sheet": sheets[sheet_path], "crops": crops, "factor": factor}
		if factors.is_empty():
			continue
		factors.sort()
		var common := factors[factors.size() / 2]
		print("%s: target body %d, clip factors %s, common %.4f" % [character_id, int(target), str(factors), common])
		# Pass 2: compose.
		var preview_rows: Array = []
		for behavior in built:
			var item: Dictionary = built[behavior]
			var factor: float = common if scale_mode == "char" else item.factor
			var sheet_image := Image.create(item.crops.size() * FrameGeometry.FRAME_SIZE, FrameGeometry.FRAME_SIZE, false, Image.FORMAT_RGBA8)
			for column in range(item.crops.size()):
				var crop: Dictionary = item.crops[column]
				var image: Image = item.sheet.get_region(crop.rect)
				image.fix_alpha_edges()
				var size := Vector2i(roundi(crop.rect.size.x * factor), roundi(crop.rect.size.y * factor))
				image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
				var local: Vector2 = (crop.anchor - Vector2(crop.rect.position)) * factor
				var at := Vector2i((FrameGeometry.FOOT_PIVOT - local).round())
				if at.x < 0 or at.y < 0 or at.x + size.x > FrameGeometry.FRAME_SIZE or at.y + size.y > FrameGeometry.FRAME_SIZE:
					push_warning("%s/%s frame %d exceeds the 128 canvas (at %s size %s)" % [character_id, behavior, column, at, size])
				sheet_image.blend_rect(image, Rect2i(Vector2i.ZERO, size), at + Vector2i(column * FrameGeometry.FRAME_SIZE, 0))
			var folder := "%s/%s" % [out_dir, behavior]
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
			var png_path := ProjectSettings.globalize_path(folder + "/sheet.png")
			sheet_image.save_png(png_path)
			var total_ms := 0
			for duration in item.durations:
				total_ms += int(duration)
			var meta: Dictionary = behaviors[behavior]
			var manifest := {
				"version": 1, "character_id": character_id, "action_id": behavior, "behavior": behavior, "directions": ["S"],
				"representative_picture": item.proxy,
				"frames_per_direction": item.crops.size(), "fps": snappedf(item.crops.size() * 1000.0 / total_ms, 0.001),
				"frame_size": FrameGeometry.FRAME_SIZE, "foot_pivot": [64, 114], "loop_policy": meta.loop_policy,
				"canon_status": meta.canon_status, "original_reference_url": meta.original_reference_url,
				"sheet_path": "sheet.png", "sheet_sha256": FileAccess.get_sha256(png_path),
				"temporary_source": "agent-office-next v1 clip %s/%s (%s row %d)" % [cast.v1, item.clip.id, item.clip.sheet, int(item.clip.row)],
				"frame_durations_ms": item.durations, "distribution_allowed": false,
			}
			if meta.has("mirrored_from"):
				manifest.directions = meta.directions
				manifest.mirrored_from = meta.mirrored_from
			_write_json(ProjectSettings.globalize_path(folder + "/action.json"), manifest)
			if not index_entries.has(behavior + "/action.json"):
				index_entries.append(behavior + "/action.json")
			preview_rows.append(sheet_image)
		_write_json(ProjectSettings.globalize_path(out_dir + "/index.json"), {"version": 1, "character_id": character_id, "clips": index_entries})
		if not preview_dir.is_empty():
			_write_preview(preview_dir.path_join("%s_v1clips.png" % character_id), preview_rows)
	if not only_missing:
		_build_armor(v1_root)
	quit()


# The v1 labor armor (left figure of the transparent armor-staff-v2 sheet) as a standing staff texture, ARMOR_HEIGHT px tall.
func _build_armor(v1_root: String) -> void:
	var sheet := Image.load_from_file(v1_root.path_join("public/assets/world/armor-staff-v2.png"))
	var left := sheet.get_region(Rect2i(0, 0, sheet.get_width() / 2, sheet.get_height()))
	var figure := left.get_region(left.get_used_rect())
	figure.fix_alpha_edges()
	figure.resize(roundi(figure.get_width() * ARMOR_HEIGHT / float(figure.get_height())), ARMOR_HEIGHT, Image.INTERPOLATE_LANCZOS)
	var dir := ProjectSettings.globalize_path("res://assets/candidates/labor_armor_v1_temp")
	DirAccess.make_dir_recursive_absolute(dir)
	figure.save_png(dir.path_join("labor_armor.png"))


# One row per clip (in index order), grey background, pivot line, 2x.
func _write_preview(path: String, rows: Array) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var width := 0
	for row in rows:
		width = maxi(width, row.get_width())
	var canvas := Image.create(width, rows.size() * FrameGeometry.FRAME_SIZE, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0.62, 0.72, 0.58))
	for index in range(rows.size()):
		var y := index * FrameGeometry.FRAME_SIZE
		for x in range(width):
			canvas.set_pixel(x, y + 114, Color(1, 0, 0, 0.6))
		canvas.blend_rect(rows[index], Rect2i(Vector2i.ZERO, rows[index].get_size()), Vector2i(0, y))
	canvas.resize(width * 2, canvas.get_height() * 2, Image.INTERPOLATE_NEAREST)
	canvas.save_png(path)


func _read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	return null if file == null else JSON.parse_string(file.get_as_text())


func _write_json(path: String, data: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t") + "\n")
