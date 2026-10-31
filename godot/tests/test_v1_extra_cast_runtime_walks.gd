extends SceneTree

const CHARACTERS := ["momonga", "kurimanju", "rakko", "shisa", "kani"]
const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const ESTIMATED := {"NE": "E", "SE": "E", "SW": "W", "NW": "W"}


func _initialize() -> void:
	for character_id in CHARACTERS:
		var folder := "res://assets/candidates/%s_v1_walk_runtime" % character_id
		var manifest: Variant = _read(folder + "/animation.json")
		var frames: SpriteFrames = load(folder + "/walk.res")
		var png_path := ProjectSettings.globalize_path(folder + "/walk.png")
		var sheet := Image.load_from_file(png_path)
		if not manifest is Dictionary or frames == null or sheet == null:
			_fail("missing runtime walk for " + character_id)
			return
		if manifest.directions != DIRECTIONS or manifest.estimated_from != ESTIMATED or manifest.distribution_allowed != false:
			_fail("bad runtime walk provenance for " + character_id)
			return
		if sheet.get_size() != Vector2i(512, 1024) or FileAccess.get_sha256(png_path) != manifest.sheet_sha256:
			_fail("bad runtime walk image for " + character_id)
			return
		for direction in DIRECTIONS:
			var idle: String = "idle_" + direction
			var walk: String = "walk_" + direction
			if not frames.has_animation(idle) or not frames.has_animation(walk) or frames.get_frame_count(idle) != 1 or frames.get_frame_count(walk) != 4:
				_fail("missing frames for " + character_id + " " + direction)
				return
			for frame in range(4):
				var image := frames.get_frame_texture(walk, frame).get_image()
				if image == null or image.get_size() != Vector2i(128, 128) or image.get_used_rect().size.x == 0:
					_fail("empty frame for " + character_id + " " + direction)
					return
				if ESTIMATED.has(direction):
					var source_image := frames.get_frame_texture("walk_" + ESTIMATED[direction], frame).get_image()
					if image.get_data() != source_image.get_data():
						_fail("estimated frame is not a copy for " + character_id + " " + direction)
						return
	print("EXTRA CAST WALK RUNTIME PASS: five characters, eight directions, four frames")
	quit()


func _read(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	return null if file == null else JSON.parse_string(file.get_as_text())


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
