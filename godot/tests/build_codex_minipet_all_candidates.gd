extends SceneTree
# Deterministically crop existing Codex pet atlases into local candidate frames.
# godot --headless --path godot --script res://tests/build_codex_minipet_all_candidates.gd -- /absolute/path/to/chiikawa-dots-pets-all

const SOURCE_CELL := Vector2i(192, 208)
const SOURCE_SIZE := Vector2i(1536, 2288)
const TARGET_CELL := Vector2i(128, 128)
const DRAW_SIZE := Vector2i(109, 118)
const DRAW_OFFSET := Vector2i(9, 0)
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const OUTPUT := "res://assets/candidates/codex_minipet_pack"
const CHARACTER_SOURCES := {
	"chiikawa": "chiikawa",
	"hachiware": "hachiware",
	"usagi": "usagi",
	"momonga": "momonga",
	"kurimanju": "kurimanju",
	"rakko": "rakko",
	"shisa": "shisa",
	"kani": "furuhonya",
	"anoko": "anoko",
	"dekatsuyo": "dekatsuyo",
	"siren": "siren",
}
const ROWS := {
	"idle": {"row": 0, "frames": 6},
	"running_right": {"row": 1, "frames": 8},
	"running_left": {"row": 2, "frames": 8},
	"waving": {"row": 3, "frames": 4},
	"jumping": {"row": 4, "frames": 5},
	"failed": {"row": 5, "frames": 8},
	"waiting": {"row": 6, "frames": 6},
	"working": {"row": 7, "frames": 6},
	"review": {"row": 8, "frames": 6},
	"look_first_half": {"row": 9, "frames": 8},
	"look_second_half": {"row": 10, "frames": 8},
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Pass the directory containing all pet character folders")
		quit(1)
		return
	var source_root := args[0]
	var output_root := ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(output_root)
	var character_rows := {}
	var character_sources := {}
	for target_id in CHARACTER_SOURCES:
		var source_id: String = CHARACTER_SOURCES[target_id]
		var source_dir := source_root.path_join(source_id)
		var source_sheet_path := source_dir.path_join("spritesheet.png")
		var source_pet_path := source_dir.path_join("pet.json")
		var source := Image.load_from_file(source_sheet_path)
		var pet = JSON.parse_string(FileAccess.get_file_as_string(source_pet_path))
		if source == null or source.get_size() != SOURCE_SIZE or not pet is Dictionary or String(pet.get("id", "")) != source_id or int(pet.get("spriteVersionNumber", 0)) != 2:
			push_error("Unexpected pet atlas or metadata: " + source_id)
			quit(1)
			return
		var relative_dir := String(target_id)
		var target_dir := output_root.path_join(relative_dir)
		DirAccess.make_dir_recursive_absolute(target_dir)
		var saved := DirAccess.copy_absolute(source_sheet_path, target_dir.path_join("source_spritesheet.png"))
		if saved != OK:
			push_error("Could not preserve source atlas: " + source_id)
			quit(1)
			return
		saved = DirAccess.copy_absolute(source_pet_path, target_dir.path_join("source_pet.json"))
		if saved != OK:
			push_error("Could not preserve pet metadata: " + source_id)
			quit(1)
			return
		var rows := {}
		for row_name in ROWS:
			var spec: Dictionary = ROWS[row_name]
			var source_row := int(spec.row)
			var count := int(spec.frames)
			var sheet := Image.create(count * TARGET_CELL.x, TARGET_CELL.y, false, Image.FORMAT_RGBA8)
			for column in range(count):
				var cell := source.get_region(Rect2i(column * SOURCE_CELL.x, source_row * SOURCE_CELL.y, SOURCE_CELL.x, SOURCE_CELL.y))
				cell.resize(DRAW_SIZE.x, DRAW_SIZE.y, Image.INTERPOLATE_LANCZOS)
				sheet.blend_rect(cell, Rect2i(Vector2i.ZERO, DRAW_SIZE), Vector2i(column * TARGET_CELL.x, 0) + DRAW_OFFSET)
			rows[row_name] = sheet
		character_rows[target_id] = rows
		character_sources[target_id] = {
			"source_character_id": source_id,
			"source_path": source_dir,
			"source_pet_sha256": FileAccess.get_sha256(source_pet_path),
			"source_spritesheet_sha256": FileAccess.get_sha256(source_sheet_path),
			"source_spritesheet": relative_dir.path_join("source_spritesheet.png"),
			"source_pet": relative_dir.path_join("source_pet.json"),
			"runtime_cast": target_id in ["chiikawa", "hachiware", "usagi", "momonga", "kurimanju", "rakko", "shisa", "kani"],
		}
		print("PACKED CODEX MINIPET: %s <- %s" % [target_id, source_id])
	var reference_height := _median_run_height(character_rows.chiikawa)
	var character_manifest := {}
	for target_id in character_rows:
		var rows: Dictionary = character_rows[target_id]
		var scale_factor := reference_height / _median_run_height(rows)
		var relative_dir := String(target_id)
		var row_manifest := {}
		for row_name in ROWS:
			var spec: Dictionary = ROWS[row_name]
			var count := int(spec.frames)
			var sheet: Image = _scale_strip(rows[row_name], count, scale_factor)
			var file_name := "%s.png" % row_name
			var file_path := output_root.path_join(relative_dir).path_join(file_name)
			if sheet.save_png(file_path) != OK:
				push_error("Could not write normalized candidate row: " + file_path)
				quit(1)
				return
			row_manifest[row_name] = {"file": relative_dir.path_join(file_name), "source_row": int(spec.row), "frames": count, "sha256": FileAccess.get_sha256(file_path)}
		var source_info: Dictionary = character_sources[target_id]
		source_info["visual_scale"] = scale_factor
		source_info["reference_run_body_height"] = reference_height
		source_info["rows"] = row_manifest
		character_manifest[target_id] = source_info
	var manifest := {
		"source_root": source_root,
		"source_cell": [SOURCE_CELL.x, SOURCE_CELL.y],
		"candidate_cell": [TARGET_CELL.x, TARGET_CELL.y],
		"draw_size": [DRAW_SIZE.x, DRAW_SIZE.y],
		"draw_offset": [DRAW_OFFSET.x, DRAW_OFFSET.y],
		"candidate_foot_pivot": [64, 114],
		"distribution_allowed": false,
		"canon_status": "invented",
		"characters": character_manifest,
	}
	var manifest_file := FileAccess.open(output_root.path_join("manifest.json"), FileAccess.WRITE)
	manifest_file.store_string(JSON.stringify(manifest, "\t") + "\n")
	print("CODEX MINIPET PACK COMPLETE: %d characters" % character_manifest.size())
	quit()


func _median_run_height(rows: Dictionary) -> float:
	var heights: Array[int] = []
	for row_name in ["running_right", "running_left"]:
		var strip: Image = rows[row_name]
		for frame in range(strip.get_width() / TARGET_CELL.x):
			var frame_image := strip.get_region(Rect2i(frame * TARGET_CELL.x, 0, TARGET_CELL.x, TARGET_CELL.y))
			var body_height: int = FrameGeometry.body_height(frame_image)
			if body_height > 0:
				heights.append(body_height)
	heights.sort()
	var middle := floori(float(heights.size()) / 2.0)
	return float(heights[middle]) if heights.size() % 2 == 1 else (float(heights[middle - 1]) + float(heights[middle])) / 2.0


func _scale_strip(strip: Image, frame_count: int, scale_factor: float) -> Image:
	var result := Image.create(frame_count * TARGET_CELL.x, TARGET_CELL.y, false, Image.FORMAT_RGBA8)
	var scaled_size := Vector2i(roundi(TARGET_CELL.x * scale_factor), roundi(TARGET_CELL.y * scale_factor))
	var offset := Vector2i(roundi(64.0 * (1.0 - scale_factor)), roundi(114.0 * (1.0 - scale_factor)))
	for frame in range(frame_count):
		var image := strip.get_region(Rect2i(frame * TARGET_CELL.x, 0, TARGET_CELL.x, TARGET_CELL.y))
		if absf(scale_factor - 1.0) > 0.001:
			image.resize(scaled_size.x, scaled_size.y, Image.INTERPOLATE_LANCZOS)
		result.blend_rect(image, Rect2i(Vector2i.ZERO, scaled_size), Vector2i(frame * TARGET_CELL.x, 0) + offset)
	return result
