extends SceneTree

const DIRECTIONS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const CARDINAL := ["S", "E", "N", "W"]
const DIAGONAL_FRAME_SELECTION := {"NW": [0, 1, 0, 1], "SW": [0, 1, 0, 1]}
const CARDINAL_SHEET := "res://assets/candidates/chiikawa_orca_4dir_poc/chiikawa_walk_8dir.png"
const DIAGONAL_SHEET := "res://assets/candidates/chiikawa_user_sheet_v2/chiikawa_walk_8dir.png"
const FRONT_WALK := "res://assets/candidates/chiikawa_agy_motion_poc/walk_S.png"
const RIGHT_WALK := "res://assets/candidates/chiikawa_agy_motion_poc/walk_E.png"
const OUTPUT := "res://assets/candidates/chiikawa_agy_motion_poc/"


func _initialize() -> void:
	var cardinal := Image.new()
	var diagonal := Image.new()
	var front := Image.new()
	var right := Image.new()
	if cardinal.load(ProjectSettings.globalize_path(CARDINAL_SHEET)) != OK:
		_fail("Cardinal sheet could not load")
		return
	if diagonal.load(ProjectSettings.globalize_path(DIAGONAL_SHEET)) != OK:
		_fail("Diagonal sheet could not load")
		return
	if front.load(ProjectSettings.globalize_path(FRONT_WALK)) != OK or right.load(ProjectSettings.globalize_path(RIGHT_WALK)) != OK:
		_fail("Antigravity walk strips could not load")
		return
	if cardinal.get_size() != Vector2i(512, 1024) or diagonal.get_size() != Vector2i(512, 1024):
		_fail("Source sheet dimensions must be 512x1024")
		return
	if front.get_size() != Vector2i(512, 128) or right.get_size() != Vector2i(512, 128):
		_fail("Antigravity walk strips must be 512x128")
		return

	var sheet := Image.create_empty(512, 1024, false, Image.FORMAT_RGBA8)
	for row in range(DIRECTIONS.size()):
		var direction: String = DIRECTIONS[row]
		var source: Image = front if direction == "S" else right if direction == "E" else cardinal if direction in CARDINAL else diagonal
		var source_row := 0 if direction == "S" or direction == "E" else row
		var frame_selection: Array = DIAGONAL_FRAME_SELECTION.get(DIRECTIONS[row], [0, 1, 2, 3])
		for column in range(4):
			sheet.blit_rect(source, Rect2i(frame_selection[column] * 128, source_row * 128, 128, 128), Vector2i(column * 128, row * 128))
	var output_dir := ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(output_dir)
	var sheet_path := output_dir.path_join("chiikawa_walk_8dir.png")
	if sheet.save_png(sheet_path) != OK:
		_fail("Combined sheet could not save")
		return

	var texture := ImageTexture.create_from_image(sheet)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for row in range(DIRECTIONS.size()):
		var name := StringName("walk_" + DIRECTIONS[row])
		frames.add_animation(name)
		frames.set_animation_speed(name, 8.0)
		frames.set_animation_loop(name, true)
		for column in range(4):
			var frame := AtlasTexture.new()
			frame.atlas = texture
			frame.region = Rect2(column * 128, row * 128, 128, 128)
			frames.add_frame(name, frame)
	if ResourceSaver.save(frames, OUTPUT + "chiikawa_walk_8dir.res") != OK:
		_fail("SpriteFrames could not save")
		return

	var manifest := {
		"version": 1,
		"character_id": "chiikawa_agy_motion_poc",
		"animation_id": "walk",
		"layout": "direction_rows_frame_columns",
		"directions": DIRECTIONS,
		"frames_per_direction": 4,
		"frame_size": 128,
		"sheet_path": OUTPUT + "chiikawa_walk_8dir.png",
		"sheet_sha256": FileAccess.get_sha256(sheet_path),
		"fps": 8,
		"foot_pivot": [64, 112],
		"manual_approved": false,
		"official_reference_exists": false,
		"distribution_allowed": false,
		"cardinal_source": CARDINAL_SHEET,
		"diagonal_source": DIAGONAL_SHEET,
		"front_motion_source": FRONT_WALK,
		"right_motion_source": RIGHT_WALK,
		"curated_diagonal_frames": DIAGONAL_FRAME_SELECTION,
		"note": "S and E use unapproved Antigravity motion candidates; N and W reuse existing cardinals; NW and SW retain two-pose loops; all art remains unapproved"
	}
	var file := FileAccess.open(output_dir.path_join("animation_manifest.json"), FileAccess.WRITE)
	if file == null:
		_fail("Manifest could not save")
		return
	file.store_string(JSON.stringify(manifest, "  ") + "\n")
	file.close()
	print("WORLD WALK BUILD PASS: 8 directions x 4 frames")
	quit(0)


func _fail(message: String) -> void:
	push_error("WORLD WALK BUILD FAIL: " + message)
	quit(1)
