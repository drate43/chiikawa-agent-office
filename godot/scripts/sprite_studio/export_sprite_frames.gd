extends SceneTree
# godot --headless --path godot --script res://scripts/sprite_studio/export_sprite_frames.gd -- <absolute manifest.json> <res://.../sprite_frames.tres>

const DIRECTIONS := ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		_fail("Usage: -- <absolute manifest.json> <res://.../sprite_frames.tres>")
		return
	var output: String = args[1]
	if not output.begins_with("res://assets/candidates/") and not output.begins_with("res://assets/generated/"):
		_fail("Output must be under res://assets/candidates/ or res://assets/generated/")
		return
	if output.get_extension() != "tres" or output.contains("..") or FileAccess.file_exists(output):
		_fail("Output must be a new .tres file without parent traversal")
		return
	var file := FileAccess.open(args[0], FileAccess.READ)
	if file == null:
		_fail("Manifest could not load: " + args[0])
		return
	var manifest = JSON.parse_string(file.get_as_text())
	if not manifest is Dictionary or manifest.get("approval_status") != "approved":
		_fail("Manifest must be a batch-approved JSON object")
		return
	if output.begins_with("res://assets/generated/") and manifest.get("distribution_allowed") != true:
		_fail("Release export requires explicit distribution_allowed=true")
		return
	if not manifest.get("animations") is Array or manifest.animations.is_empty():
		_fail("Manifest has no animations")
		return
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for entry in manifest.animations:
		var problem := _add_animation(frames, entry)
		if not problem.is_empty():
			_fail(problem)
			return
	var output_dir := ProjectSettings.globalize_path(output).get_base_dir()
	if DirAccess.make_dir_recursive_absolute(output_dir) != OK:
		_fail("Output directory could not be created: " + output_dir)
		return
	if FileAccess.file_exists(output):
		_fail("Output appeared during export; refusing to replace: " + output)
		return
	if ResourceSaver.save(frames, output) != OK:
		_fail("SpriteFrames could not save: " + output)
		return
	var reloaded := ResourceLoader.load(output, "SpriteFrames", ResourceLoader.CACHE_MODE_IGNORE) as SpriteFrames
	if reloaded == null:
		_fail("Saved SpriteFrames could not reload: " + output)
		return
	for entry in manifest.animations:
		var animation := StringName("%s_%s" % [entry.action, entry.direction])
		if not reloaded.has_animation(animation) or reloaded.get_frame_count(animation) != entry.frames.size():
			_fail("Reloaded animation frame count differs: " + String(animation))
			return
		if not is_equal_approx(reloaded.get_animation_speed(animation), float(entry.fps)) or reloaded.get_animation_loop(animation) != bool(entry.loop):
			_fail("Reloaded animation playback settings differ: " + String(animation))
			return
		for index in range(entry.frames.size()):
			if reloaded.get_frame_texture(animation, index) == null or not is_equal_approx(reloaded.get_frame_duration(animation, index), float(entry.frames[index].duration)):
				_fail("Reloaded frame differs: %s #%d" % [animation, index])
				return
	print("SPRITE STUDIO EXPORT PASS: %s (%d animations)" % [output, manifest.animations.size()])
	quit(0)


func _add_animation(target: SpriteFrames, entry: Variant) -> String:
	if not entry is Dictionary:
		return "Animation entry must be an object"
	var action := String(entry.get("action", ""))
	var direction := String(entry.get("direction", ""))
	if action.is_empty() or "_" in direction or not direction in DIRECTIONS:
		return "Animation action or direction is invalid: %s %s" % [action, direction]
	var animation := StringName(action + "_" + direction)
	if target.has_animation(animation):
		return "Duplicate animation: " + String(animation)
	if not entry.get("frames") is Array or entry.frames.is_empty():
		return "Animation has no frames: " + String(animation)
	var fps := float(entry.get("fps", 0.0))
	if fps <= 0 or not entry.get("loop") is bool:
		return "Animation playback settings are invalid: " + String(animation)
	target.add_animation(animation)
	target.set_animation_speed(animation, fps)
	target.set_animation_loop(animation, bool(entry.loop))
	for frame in entry.frames:
		if not frame is Dictionary or not frame.get("path") is String:
			return "Invalid frame entry: " + String(animation)
		var path := String(frame.path)
		var duration := float(frame.get("duration", 0.0))
		if not path.is_absolute_path() or duration <= 0 or path.get_extension().to_lower() != "png":
			return "Invalid frame path or duration: " + path
		var image := Image.load_from_file(path)
		if image == null or image.is_empty():
			return "Frame could not load: " + path
		target.add_frame(animation, ImageTexture.create_from_image(image), duration)
	return ""


func _fail(message: String) -> void:
	push_error("SPRITE STUDIO EXPORT FAIL: " + message)
	quit(1)
