extends SceneTree
# Packages the existing v1 four-direction candidates for temporary eight-direction runtime playback.
# Diagonals copy the side used by v1 (agent-office-next/src/office-scene.ts:632); no view is redrawn.

const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const SOURCE_ROWS := {"S": 0, "E": 1, "N": 2, "W": 3}
const SOURCE_DIRECTION := {"N": "N", "NE": "E", "E": "E", "SE": "E", "S": "S", "SW": "W", "W": "W", "NW": "W"}
const CHARACTERS := ["momonga", "kurimanju", "rakko", "shisa", "kani"]
const FRAME_SIZE := 128


func _initialize() -> void:
	for character_id in CHARACTERS:
		var source_folder := "res://assets/candidates/%s_v1_walk_candidate" % character_id
		var source_manifest: Variant = _read(source_folder + "/candidate.json")
		var source_sheet := Image.load_from_file(ProjectSettings.globalize_path(source_folder + "/walk_4dir.png"))
		if not source_manifest is Dictionary or source_sheet == null or source_sheet.get_size() != Vector2i(512, 512):
			push_error("missing four-direction candidate for " + character_id)
			quit(1)
			return
		var sheet := Image.create(4 * FRAME_SIZE, 8 * FRAME_SIZE, false, Image.FORMAT_RGBA8)
		for row in range(DIRECTIONS.size()):
			var source_row: int = SOURCE_ROWS[SOURCE_DIRECTION[DIRECTIONS[row]]]
			for column in range(4):
				sheet.blit_rect(source_sheet, Rect2i(column * FRAME_SIZE, source_row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE), Vector2i(column * FRAME_SIZE, row * FRAME_SIZE))
		var folder := "res://assets/candidates/%s_v1_walk_runtime" % character_id
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		var png_path := ProjectSettings.globalize_path(folder + "/walk.png")
		if sheet.save_png(png_path) != OK:
			push_error("walk sheet could not save for " + character_id)
			quit(1)
			return
		var texture := ImageTexture.create_from_image(sheet)
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		for row in range(DIRECTIONS.size()):
			var direction: String = DIRECTIONS[row]
			var idle := StringName("idle_" + direction)
			var walk := StringName("walk_" + direction)
			frames.add_animation(idle)
			frames.add_animation(walk)
			frames.set_animation_speed(walk, 8.0)
			frames.set_animation_loop(walk, true)
			for column in range(4):
				var frame := AtlasTexture.new()
				frame.atlas = texture
				frame.region = Rect2(column * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
				frames.add_frame(walk, frame)
				if column == 0:
					frames.add_frame(idle, frame)
		if ResourceSaver.save(frames, folder + "/walk.res") != OK:
			push_error("walk resource could not save for " + character_id)
			quit(1)
			return
		var manifest := {
			"version": 1, "character_id": character_id, "animation_id": "walk",
			"layout": "direction_rows_frame_columns", "directions": DIRECTIONS,
			"frames_per_direction": 4, "frame_size": FRAME_SIZE, "foot_pivot": [64, 114], "fps": 8.0,
			"sheet_path": folder + "/walk.png", "sheet_sha256": FileAccess.get_sha256(png_path),
			"estimated_directions": ["NE", "SE", "SW", "NW"],
			"estimated_from": {"NE": "E", "SE": "E", "SW": "W", "NW": "W"},
			"source_candidate": source_folder + "/walk_4dir.png",
			"source_candidate_sha256": String(source_manifest.sheet_sha256),
			"source_sheet_path": String(source_manifest.source_sheet_path),
			"source_sheet_sha256": String(source_manifest.source_sheet_sha256),
			"manual_approved": false, "distribution_allowed": false,
			"note": "V1 has four cardinal views. Diagonal animation rows copy the v1 side frames. Temporary local runtime candidate only."
		}
		_write(folder + "/animation.json", manifest)
		print("%s temporary eight-direction walk resource built" % character_id)
	quit()


func _read(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	return null if file == null else JSON.parse_string(file.get_as_text())


func _write(path: String, data: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t") + "\n")
