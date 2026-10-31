extends SceneTree
# Contract-driven walk build: drawn per-direction frames + mirrored directions -> 8-direction runtime SpriteFrames.
# godot --headless --path godot --script res://tests/build_walk_from_frames.gd -- res://assets/candidates/<runtime>/build_spec.json
# Spec keys: character_id, source_dir (walk_<DIR>_0..3.png), fallback_frames (SpriteFrames with walk_<DIR>), fps,
# optional idle_frame (default direction-wide passing frame) and idle_frames (per-direction override).
# Output goes next to the spec: walk.png, walk.res, animation.json. Unapproved candidates only.

const CATALOG := "../contracts/action_catalog.json" # relative to the project root (res://)
const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const FrameGeometry := preload("res://scripts/frame_geometry.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		_fail("Usage: -- <res://path/to/build_spec.json>")
		return
	var spec = _read_json(args[0])
	var catalog = _read_json(ProjectSettings.globalize_path("res://").path_join(CATALOG))
	if spec == null or catalog == null or not catalog.has("walk"):
		_fail("Spec or action catalog (walk) could not load")
		return
	var drawn: Array = catalog.walk.drawn_directions
	var mirrored: Dictionary = catalog.walk.mirrored_from
	var frame_count: int = int(catalog.walk.frames_per_direction)
	var size := FrameGeometry.FRAME_SIZE
	var fallback: SpriteFrames = load(spec.fallback_frames) if spec.has("fallback_frames") else null
	var images := {}
	var fallbacks := {}
	for direction in drawn:
		var frames: Array[Image] = []
		for index in range(frame_count):
			var path := ProjectSettings.globalize_path(String(spec.source_dir).path_join("walk_%s_%d.png" % [direction, index]))
			var image := Image.load_from_file(path) if FileAccess.file_exists(path) else null
			if image == null or image.get_size() != Vector2i(size, size):
				break
			image.convert(Image.FORMAT_RGBA8)
			frames.append(image)
		if frames.size() == frame_count:
			images[direction] = frames
			continue
		var animation: String = "walk_" + direction
		if fallback == null or not fallback.has_animation(animation) or fallback.get_frame_count(animation) == 0:
			_fail("%s is missing %d valid frames in %s and has no fallback" % [direction, frame_count, spec.source_dir])
			return
		var fallback_count := fallback.get_frame_count(animation)
		frames = []
		# Shorter placeholder cycles (e.g. 2-frame walks) repeat in order to fill the contract's frame count.
		for index in range(frame_count):
			var image := fallback.get_frame_texture(animation, index % fallback_count).get_image()
			image.convert(Image.FORMAT_RGBA8)
			frames.append(image)
		images[direction] = frames
		fallbacks[direction] = spec.fallback_frames
		print("WALK BUILD FALLBACK: %s not drawn in %s, using %s" % [direction, spec.source_dir, spec.fallback_frames])
	for target in mirrored:
		var flipped: Array[Image] = []
		for source in images[mirrored[target]]:
			var copy: Image = source.duplicate()
			copy.flip_x()
			flipped.append(copy)
		images[target] = flipped

	var sheet := Image.create_empty(size * frame_count, size * DIRECTIONS.size(), false, Image.FORMAT_RGBA8)
	for row in range(DIRECTIONS.size()):
		for column in range(frame_count):
			sheet.blit_rect(images[DIRECTIONS[row]][column], Rect2i(0, 0, size, size), Vector2i(column * size, row * size))
	var output := String(args[0]).get_base_dir()
	var sheet_path := ProjectSettings.globalize_path(output.path_join("walk.png"))
	if sheet.save_png(sheet_path) != OK:
		_fail("Sheet could not save")
		return
	var texture := ImageTexture.create_from_image(sheet)
	var sprite_frames := SpriteFrames.new()
	sprite_frames.remove_animation(&"default")
	for row in range(DIRECTIONS.size()):
		var animation := StringName("walk_" + DIRECTIONS[row])
		sprite_frames.add_animation(animation)
		sprite_frames.set_animation_speed(animation, float(spec.fps))
		sprite_frames.set_animation_loop(animation, true)
		for column in range(frame_count):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(column * size, row * size, size, size)
			sprite_frames.add_frame(animation, atlas)
		# Opt-in: a standing pose per direction from the same art (the passing frame), so idle never falls back to another character's sheet.
		if not spec.has("idle_frame"):
			continue
		var idle_columns: Dictionary = spec.get("idle_frames", {})
		var idle_column: int = clampi(int(idle_columns.get(DIRECTIONS[row], spec.idle_frame)), 0, frame_count - 1)
		var idle_animation := StringName("idle_" + DIRECTIONS[row])
		sprite_frames.add_animation(idle_animation)
		var idle_atlas := AtlasTexture.new()
		idle_atlas.atlas = texture
		idle_atlas.region = Rect2(idle_column * size, row * size, size, size)
		sprite_frames.add_frame(idle_animation, idle_atlas)
	if ResourceSaver.save(sprite_frames, output.path_join("walk.res")) != OK:
		_fail("SpriteFrames could not save")
		return
	var manifest := {
		"version": 1,
		"character_id": spec.character_id,
		"animation_id": "walk",
		"layout": "direction_rows_frame_columns",
		"directions": DIRECTIONS,
		"frames_per_direction": frame_count,
		"frame_size": size,
		"sheet_path": output.path_join("walk.png"),
		"sheet_sha256": FileAccess.get_sha256(sheet_path),
		"mirrored_from": mirrored,
		"fps": spec.fps,
		"foot_pivot": [int(FrameGeometry.FOOT_PIVOT.x), int(FrameGeometry.FOOT_PIVOT.y)],
		"source_dir": spec.source_dir,
		"fallback_directions": fallbacks,
		"manual_approved": false,
		"official_reference_exists": false,
		"distribution_allowed": false,
	}
	var file := FileAccess.open(ProjectSettings.globalize_path(output.path_join("animation.json")), FileAccess.WRITE)
	if file == null:
		_fail("Manifest could not save")
		return
	file.store_string(JSON.stringify(manifest, "  ") + "\n")
	file.close()
	print("WALK BUILD PASS: drawn ", drawn.size() - fallbacks.size(), ", fallback ", fallbacks.keys(), ", mirrored ", mirrored.keys())
	quit(0)


func _read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	return null if file == null else JSON.parse_string(file.get_as_text())


func _fail(message: String) -> void:
	push_error("WALK BUILD FAIL: " + message)
	quit(1)
