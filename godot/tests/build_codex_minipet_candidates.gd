extends SceneTree
# Deterministic geometry conversion of an existing Codex pet atlas for local candidate art.
# godot --headless --path godot --script res://tests/build_codex_minipet_candidates.gd -- /absolute/path/to/spritesheet.png

const SOURCE_CELL := Vector2i(192, 208)
const TARGET_CELL := Vector2i(128, 128)
const DRAW_SIZE := Vector2i(109, 118)
const DRAW_OFFSET := Vector2i(9, 0) # Source idle feet y=201 lands at the game pivot y=114.
const OUTPUT := "res://assets/candidates/codex_minipet_chiikawa"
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
		push_error("Pass the absolute path to the existing Codex pet spritesheet.png")
		quit(1)
		return
	var source := Image.load_from_file(args[0])
	if source == null or source.get_size() != Vector2i(1536, 2288):
		push_error("Expected the existing 1536x2288 v2 pet atlas")
		quit(1)
		return
	var output_path := ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(output_path)
	var rows: Array = []
	for name in ROWS:
		var spec: Dictionary = ROWS[name]
		var row := int(spec.row)
		var count := int(spec.frames)
		var sheet := Image.create(count * TARGET_CELL.x, TARGET_CELL.y, false, Image.FORMAT_RGBA8)
		for column in range(count):
			var cell := source.get_region(Rect2i(column * SOURCE_CELL.x, row * SOURCE_CELL.y, SOURCE_CELL.x, SOURCE_CELL.y))
			cell.resize(DRAW_SIZE.x, DRAW_SIZE.y, Image.INTERPOLATE_LANCZOS)
			sheet.blend_rect(cell, Rect2i(Vector2i.ZERO, DRAW_SIZE), Vector2i(column * TARGET_CELL.x, 0) + DRAW_OFFSET)
		var file_name := "%s.png" % name
		var file_path := output_path.path_join(file_name)
		if sheet.save_png(file_path) != OK:
			push_error("Could not write " + file_path)
			quit(1)
			return
		rows.append({"name": name, "source_row": row, "frames": count, "candidate": file_name, "sha256": FileAccess.get_sha256(file_path)})
	var manifest := {
		"source": "Codex local custom pet chiikawa spriteVersionNumber=2",
		"source_sha256": FileAccess.get_sha256(args[0]),
		"source_cell": [192, 208],
		"candidate_cell": [128, 128],
		"candidate_foot_pivot": [64, 114],
		"distribution_allowed": false,
		"canon_status": "invented",
		"rows": rows,
	}
	var file := FileAccess.open(output_path.path_join("manifest.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "\t") + "\n")
	print("CODEX MINIPET CANDIDATES PASS: %d rows" % rows.size())
	quit()
