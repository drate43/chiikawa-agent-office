extends SceneTree

const CanonData = preload("res://addons/character_canon_inspector/canon_data.gd")

var failures := 0


func _initialize() -> void:
	var builder: Script = load(get_script().resource_path.get_base_dir().path_join("build.gd"))
	var temp := "/private/tmp/chiikawa_build_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(temp)
	var sample_path := ProjectSettings.globalize_path("res://assets/samples/sample_walk_8dir.png")
	var sample := CanonData.load_png(sample_path, true)
	_check(sample.ok, "synthetic sample loads")
	if not sample.ok:
		quit(1)
		return
	var source := {"version": 1, "character_id": "synthetic_build_%d" % OS.get_process_id(), "display_name": "Synthetic build fixture", "distribution_allowed": false, "fps": 6, "foot_pivot": [64, 112], "review_path": "", "poses": {}, "walk_frames": {}}
	for row in range(8):
		var direction: String = CanonData.DIRECTIONS[row]
		var frame_paths := []
		for column in range(4):
			var path := temp.path_join("%s_%d.png" % [direction, column])
			CanonData.frame_image(sample.image, row, column).save_png(path)
			frame_paths.append(path)
		source.walk_frames[direction] = frame_paths
		var pose_path := temp.path_join(direction + "_pose.png")
		CanonData.frame_image(sample.image, row, 0).save_png(pose_path)
		source.poses[direction] = {"path": pose_path, "sha256": FileAccess.get_sha256(pose_path), "approved": true}
	var source_path := temp.path_join("source.json")
	_write(source_path, source)
	var built: Dictionary = builder.build(source_path)
	if not built.ok:
		printerr("Build errors: ", built.errors)
	_check(built.ok, "32 valid PNGs build")
	if built.ok:
		_check(not built.release_ready, "synthetic sample remains candidate")
		var folder: String = built.candidate_path
		var sheet := CanonData.load_png(ProjectSettings.globalize_path(folder.path_join("walk.png")), true)
		_check(sheet.ok, "512x1024 RGBA sheet loads")
		if sheet.ok:
			for row in range(8):
				for column in range(4):
					var original: Image = CanonData.frame_image(sample.image, row, column)
					var packed: Image = CanonData.frame_image(sheet.image, row, column)
					_check(original.get_data() == packed.get_data(), "%s:%d pixel match" % [CanonData.DIRECTIONS[row], column])
		var frames: SpriteFrames = load(folder.path_join("walk.res"))
		_check(frames != null, "SpriteFrames loads")
		if frames != null:
			for row in range(8):
				var direction: String = CanonData.DIRECTIONS[row]
				_check(frames.get_frame_count("walk_" + direction) == 4, direction + " animation has 4 frames")
				for column in range(4):
					var atlas: AtlasTexture = frames.get_frame_texture("walk_" + direction, column)
					_check(atlas.region == Rect2(column * 128, row * 128, 128, 128), "%s:%d atlas region" % [direction, column])
		var preview: PackedScene = load(folder.path_join("preview.tscn"))
		var preview_root: Node = preview.instantiate() if preview != null else null
		_check(preview_root != null, "animated preview scene loads")
		if preview_root != null:
			var sprite: AnimatedSprite2D = preview_root.get_node("Sprite")
			_check(sprite.animation == &"walk_S" and sprite.sprite_frames.get_frame_count(&"walk_S") == 4, "preview uses walk animation")
			preview_root.free()
		var preview_output := []
		var preview_exit := OS.execute(OS.get_executable_path(), PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--scene", folder.path_join("preview.tscn"), "--quit-after", "10"]), preview_output, true)
		_check(preview_exit == 0, "preview scene runs for 10 frames")
		var animation: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path(folder.path_join("animation.json"))))
		_check(animation.sheet_sha256 == sheet.hash and animation.directions == CanonData.DIRECTIONS, "animation manifest matches sheet")
		_check(not FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/generated/" + source.character_id + "/walk.png")), "unreviewed candidate not released")
		var cli_output := []
		var exit_code := OS.execute(OS.get_executable_path(), PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", get_script().resource_path.get_base_dir().path_join("build.gd"), "--", source_path]), cli_output, true)
		_check(exit_code == 0 and not cli_output.is_empty() and cli_output[0].contains("Release ready: false"), "build CLI creates candidate")
		var review_path := temp.path_join("review.json")
		var review := CanonData.new_record()
		review.reference_path = ProjectSettings.globalize_path("res://assets/samples/sample_reference.png")
		review.reference_hash = FileAccess.get_sha256(review.reference_path)
		review.sheet_path = ProjectSettings.globalize_path(folder.path_join("walk.png"))
		review.sheet_hash = sheet.hash
		review.manual_approved = true
		CanonData.save_record(review_path, review)
		source.review_path = review_path
		_write(source_path, source)
		var gated: Dictionary = builder.build(source_path)
		_check(gated.ok and not gated.release_ready and gated.review_error.contains("공식 자료"), "Inspector review without official reference cannot release")
		review.sheet_hash = "0".repeat(64)
		CanonData.save_record(review_path, review)
		gated = builder.build(source_path)
		_check(gated.ok and not gated.release_ready and gated.review_error.contains("stale"), "changed sheet invalidates Inspector approval")
		DirAccess.remove_absolute(review_path)
	source.poses.N.approved = false
	_write(source_path, source)
	_check(not builder.build(source_path).ok, "unapproved pose rejected")
	source.poses.N.approved = true
	source.poses.N.sha256 = "0".repeat(64)
	_write(source_path, source)
	_check(not builder.build(source_path).ok, "changed pose hash rejected")
	source.poses.N.sha256 = FileAccess.get_sha256(source.poses.N.path)
	source.walk_frames.N.pop_back()
	_write(source_path, source)
	_check(not builder.build(source_path).ok, "missing walk frame rejected")
	source.walk_frames.N.append(temp.path_join("N_3.png"))
	var invalid := Image.create(128, 128, false, Image.FORMAT_RGB8)
	invalid.fill(Color.WHITE)
	var invalid_path := temp.path_join("invalid.png")
	invalid.save_png(invalid_path)
	source.walk_frames.N[0] = invalid_path
	_write(source_path, source)
	_check(not builder.build(source_path).ok, "RGB frame rejected")
	var misplaced := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	misplaced.fill(Color.TRANSPARENT)
	misplaced.set_pixel(64, 30, Color.WHITE)
	misplaced.save_png(invalid_path)
	_check(not builder.build(source_path).ok, "misplaced foot baseline rejected")
	if built.ok:
		var candidate_absolute := ProjectSettings.globalize_path(built.candidate_path)
		for name in ["walk.png", "walk.res", "preview.tscn", "animation.json", "character.json"]:
			DirAccess.remove_absolute(candidate_absolute.path_join(name))
		DirAccess.remove_absolute(candidate_absolute)
	for direction in CanonData.DIRECTIONS:
		DirAccess.remove_absolute(temp.path_join(direction + "_pose.png"))
		for frame in range(4):
			DirAccess.remove_absolute(temp.path_join("%s_%d.png" % [direction, frame]))
	DirAccess.remove_absolute(invalid_path)
	DirAccess.remove_absolute(source_path)
	DirAccess.remove_absolute(temp)
	print("Asset build tests: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)


func _write(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(value))
	file.close()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: " + label)
	else:
		failures += 1
		push_error("FAIL: " + label)
