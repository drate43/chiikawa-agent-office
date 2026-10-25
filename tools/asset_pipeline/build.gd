extends SceneTree

const CanonData = preload("res://addons/character_canon_inspector/canon_data.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("사용법: godot --headless --path ./godot --script ../tools/asset_pipeline/build.gd -- <source.json>")
		quit(2)
		return
	var source_path: String = args[0]
	if not source_path.is_absolute_path() and not source_path.begins_with("res://") and not FileAccess.file_exists(source_path):
		source_path = ProjectSettings.globalize_path("res://project.godot").get_base_dir().get_base_dir().path_join(source_path)
	var result := build(source_path)
	if result.ok:
		print("PASS: candidate sheet, SpriteFrames, preview, animation manifest: " + result.candidate_path)
		print("Release ready: " + str(result.release_ready))
		if result.has("review_error"):
			print("Review: " + result.review_error)
		quit(0)
		return
	for error in result.errors:
		printerr("FAIL: " + error)
	quit(1)


static func build(source_path: String) -> Dictionary:
	var errors := PackedStringArray()
	if not FileAccess.file_exists(source_path):
		return {"ok": false, "errors": PackedStringArray(["source manifest가 없습니다."])}
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(source_path))
	if typeof(source) != TYPE_DICTIONARY:
		return {"ok": false, "errors": PackedStringArray(["source manifest JSON 객체가 아닙니다."])}
	var id: Variant = source.get("character_id")
	var id_pattern := RegEx.create_from_string("^[a-z0-9][a-z0-9_-]*$")
	if source.get("version") != 1 or typeof(id) != TYPE_STRING or id_pattern.search(id) == null:
		errors.append("source manifest version 또는 character_id가 올바르지 않습니다.")
	if typeof(source.get("display_name")) != TYPE_STRING or source.get("display_name", "") == "":
		errors.append("display_name이 없습니다.")
	if typeof(source.get("distribution_allowed")) != TYPE_BOOL:
		errors.append("distribution_allowed는 bool이어야 합니다.")
	if typeof(source.get("fps")) not in [TYPE_INT, TYPE_FLOAT] or float(source.get("fps", 0)) <= 0:
		errors.append("fps는 양수여야 합니다.")
	var pivot: Variant = source.get("foot_pivot")
	if typeof(pivot) != TYPE_ARRAY or pivot.size() != 2 or typeof(pivot[0]) not in [TYPE_INT, TYPE_FLOAT] or typeof(pivot[1]) not in [TYPE_INT, TYPE_FLOAT] or floor(pivot[0]) != pivot[0] or floor(pivot[1]) != pivot[1] or pivot[0] < 0 or pivot[0] > 127 or pivot[1] < 0 or pivot[1] > 127:
		errors.append("foot_pivot은 128px 프레임 안의 [x, y] 정수 좌표여야 합니다.")
	var poses: Variant = source.get("poses")
	var walks: Variant = source.get("walk_frames")
	if typeof(poses) != TYPE_DICTIONARY or typeof(walks) != TYPE_DICTIONARY:
		errors.append("poses와 walk_frames는 방향별 객체여야 합니다.")
	var mirrored: Variant = source.get("mirrored_from", {})
	if typeof(mirrored) != TYPE_DICTIONARY:
		errors.append("mirrored_from은 {대상: 원본} 방향 객체여야 합니다.")
	elif typeof(poses) == TYPE_DICTIONARY and typeof(walks) == TYPE_DICTIONARY:
		for target in mirrored.keys():
			var from: Variant = mirrored[target]
			if target not in CanonData.DIRECTIONS or typeof(from) != TYPE_STRING or from not in CanonData.DIRECTIONS or from == target or mirrored.has(from):
				errors.append("mirrored_from %s←%s: 두 방향 모두 8방향 중 하나이고, 원본은 반전 방향이 아니어야 합니다." % [target, from])
			elif poses.has(target) or walks.has(target):
				errors.append(target + "은 반전 방향인데 poses/walk_frames에도 있습니다.")
	if not errors.is_empty():
		return {"ok": false, "errors": errors}

	var character_id: String = id
	var base_dir := source_path.get_base_dir()
	var cells := {}
	for direction in CanonData.DIRECTIONS:
		if mirrored.has(direction):
			continue
		var pose: Variant = poses.get(direction)
		if typeof(pose) != TYPE_DICTIONARY or pose.get("approved") != true:
			errors.append(direction + " 기준 이미지 수동 승인이 없습니다.")
			continue
		var pose_path := _resolve(base_dir, pose.get("path", ""))
		var pose_png := _load_cell(pose_path, Vector2i(int(pivot[0]), int(pivot[1])))
		if not pose_png.ok or pose.get("sha256") != FileAccess.get_sha256(pose_path):
			errors.append(direction + " 기준 이미지 규격 또는 승인 해시가 올바르지 않습니다.")
		var frame_paths: Variant = walks.get(direction)
		if typeof(frame_paths) != TYPE_ARRAY or frame_paths.size() != 4:
			errors.append(direction + " 걷기 프레임은 4개여야 합니다.")
			continue
		for frame in range(4):
			var frame_path := _resolve(base_dir, frame_paths[frame])
			var frame_png := _load_cell(frame_path, Vector2i(int(pivot[0]), int(pivot[1])))
			if not frame_png.ok:
				errors.append("%s:%d %s" % [direction, frame, frame_png.error])
			else:
				cells["%s:%d" % [direction, frame]] = frame_png.image
	# 반전 방향은 원본 방향이 모든 검사를 통과한 뒤에만 만들고, 반전 결과에도 같은 셀 검사를 적용한다.
	if errors.is_empty():
		for target in mirrored.keys():
			for frame in range(4):
				var flipped: Image = cells["%s:%d" % [mirrored[target], frame]].duplicate()
				flipped.flip_x()
				var checked := _check_cell(flipped, Vector2i(int(pivot[0]), int(pivot[1])))
				if checked != "":
					errors.append("%s:%d (%s 반전) %s" % [target, frame, mirrored[target], checked])
				cells["%s:%d" % [target, frame]] = flipped
	if not errors.is_empty():
		return {"ok": false, "errors": errors}

	var sheet := Image.create(512, 1024, false, Image.FORMAT_RGBA8)
	sheet.fill(Color.TRANSPARENT)
	for row in range(8):
		for column in range(4):
			sheet.blit_rect(cells["%s:%d" % [CanonData.DIRECTIONS[row], column]], Rect2i(0, 0, 128, 128), Vector2i(column * 128, row * 128))
	var candidate_path := "res://assets/candidates/" + character_id
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(candidate_path)) != OK:
		return {"ok": false, "errors": PackedStringArray(["candidate 디렉터리를 만들 수 없습니다."])}
	var written := _write_outputs(candidate_path, source, sheet)
	if not written.ok:
		return written
	var review_path := _resolve(base_dir, source.get("review_path", ""))
	var result := {"ok": true, "candidate_path": candidate_path, "release_ready": false}
	if review_path == "":
		result.review_error = "Inspector 검수 JSON이 연결되지 않아 candidate만 생성했습니다."
		return result
	var validator_script: Script = load(ProjectSettings.globalize_path("res://project.godot").get_base_dir().get_base_dir().path_join("tools/asset_pipeline/asset_validator.gd"))
	var validated: Dictionary = validator_script.validate(written.character_path, written.animation_path, review_path)
	if not validated.ok:
		result.review_error = "; ".join(validated.errors)
		return result
	var generated_path := "res://assets/generated/" + character_id
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(generated_path)) != OK:
		return {"ok": false, "errors": PackedStringArray(["generated 디렉터리를 만들 수 없습니다."])}
	var released := _write_outputs(generated_path, source, sheet)
	if not released.ok:
		return released
	result.release_ready = true
	result.generated_path = generated_path
	return result


static func _load_cell(path: String, pivot: Vector2i) -> Dictionary:
	var png := CanonData.load_png(path, false)
	if not png.ok:
		return png
	var error := _check_cell(png.image, pivot)
	return png if error == "" else {"ok": false, "error": error}


static func _check_cell(image: Image, pivot: Vector2i) -> String:
	if image.get_size() != Vector2i(128, 128):
		return "프레임은 128×128px이어야 합니다."
	var bottom := -1
	var transparent := false
	for y in range(128):
		for x in range(128):
			if image.get_pixel(x, y).a > 0.05:
				bottom = y
			else:
				transparent = true
	if bottom < 0 or not transparent:
		return "투명 배경과 보이는 캐릭터가 모두 필요합니다."
	if abs(bottom - pivot.y) > 6:
		return "발 바닥 행 %d가 기준점 y=%d에서 6px 넘게 벗어났습니다." % [bottom, pivot.y]
	var x_sum := 0
	var count := 0
	for y in range(max(0, bottom - 2), bottom + 1):
		for x in range(128):
			if image.get_pixel(x, y).a > 0.05:
				x_sum += x
				count += 1
	if count > 0 and abs(float(x_sum) / count - pivot.x) > 24:
		return "발 바닥 중심이 기준점 x=%d에서 24px 넘게 벗어났습니다." % pivot.x
	return ""


static func _resolve(base_dir: String, path: Variant) -> String:
	if typeof(path) != TYPE_STRING or path == "":
		return ""
	if path.begins_with("res://"):
		return ProjectSettings.globalize_path(path)
	return path if path.is_absolute_path() else base_dir.path_join(path).simplify_path()


static func _write_outputs(folder: String, source: Dictionary, sheet: Image) -> Dictionary:
	var absolute := ProjectSettings.globalize_path(folder)
	var sheet_path := folder.path_join("walk.png")
	if sheet.save_png(ProjectSettings.globalize_path(sheet_path)) != OK:
		return {"ok": false, "errors": PackedStringArray(["시트 PNG를 저장할 수 없습니다."])}
	var hash := FileAccess.get_sha256(ProjectSettings.globalize_path(sheet_path))
	var character := {"version": 1, "character_id": source.character_id, "display_name": source.display_name, "distribution_allowed": source.distribution_allowed}
	var animation := {"version": 1, "character_id": source.character_id, "animation_id": "walk", "layout": "direction_rows_frame_columns", "directions": CanonData.DIRECTIONS, "frames_per_direction": 4, "frame_size": 128, "sheet_path": sheet_path, "sheet_sha256": hash, "fps": source.fps, "foot_pivot": source.foot_pivot}
	if not source.get("mirrored_from", {}).is_empty():
		animation["mirrored_from"] = source.mirrored_from
	var character_path := absolute.path_join("character.json")
	var animation_path := absolute.path_join("animation.json")
	for entry in [{"path": character_path, "data": character}, {"path": animation_path, "data": animation}]:
		var file := FileAccess.open(entry.path, FileAccess.WRITE)
		if file == null:
			return {"ok": false, "errors": PackedStringArray(["manifest를 저장할 수 없습니다."])}
		file.store_string(JSON.stringify(entry.data, "\t") + "\n")
		file.close()
	var texture := ImageTexture.create_from_image(sheet)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for row in range(8):
		var animation_name := StringName("walk_" + CanonData.DIRECTIONS[row])
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, float(source.fps))
		frames.set_animation_loop(animation_name, true)
		for column in range(4):
			var frame_texture := AtlasTexture.new()
			frame_texture.atlas = texture
			frame_texture.region = Rect2(column * 128, row * 128, 128, 128)
			frames.add_frame(animation_name, frame_texture)
	if ResourceSaver.save(frames, folder.path_join("walk.res")) != OK:
		return {"ok": false, "errors": PackedStringArray(["SpriteFrames를 저장할 수 없습니다."])}
	var root := Node2D.new()
	root.name = "WalkPreview"
	root.set_script(load("res://scripts/asset_preview.gd"))
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = load(folder.path_join("walk.res"))
	sprite.animation = &"walk_S"
	sprite.autoplay = &"walk_S"
	root.add_child(sprite)
	sprite.owner = root
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.zoom = Vector2(4, 4)
	root.add_child(camera)
	camera.owner = root
	var packed := PackedScene.new()
	if packed.pack(root) != OK or ResourceSaver.save(packed, folder.path_join("preview.tscn")) != OK:
		root.free()
		return {"ok": false, "errors": PackedStringArray(["미리보기 씬을 저장할 수 없습니다."])}
	root.free()
	return {"ok": true, "character_path": character_path, "animation_path": animation_path}
