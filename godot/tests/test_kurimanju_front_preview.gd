extends SceneTree

const CANDIDATE := "res://assets/candidates/kurimanju_front_poc/front_reference_S.png"
const CAPTURE := "res://../docs/images/captures/characters/kurimanju/kurimanju-front-compare.png"
const FOOT_Y := 114


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var image := Image.load_from_file(ProjectSettings.globalize_path(CANDIDATE))
	if image == null or image.get_size() != Vector2i(128, 128) or image.get_format() != Image.FORMAT_RGBA8:
		push_error("Kurimanju candidate must be 128x128 RGBA8")
		quit(1)
		return
	var bounds := _bounds(image)
	if bounds.end.y != FOOT_Y or bounds.size.y < 75 or bounds.size.y > 90 or image.get_pixel(0, 0).a > 0.01:
		push_error("Kurimanju candidate alpha or foot pivot is invalid: " + str(bounds))
		quit(1)
		return
	var cast := [
		["치이카와", "res://assets/candidates/chiikawa_agy_motion_poc/chiikawa_walk_8dir.res"],
		["하치와레", "res://assets/candidates/hachiware_actions_v2/walk_placeholder.res"],
		["우사기", "res://assets/candidates/usagi_actions_v3/walk_placeholder.res"],
	]
	var images := []
	for spec in cast:
		var frames := load(spec[1]) as SpriteFrames
		var animation := "idle_S" if frames.has_animation("idle_S") else "walk_S"
		images.append(frames.get_frame_texture(animation, 0).get_image())
	images.append(image)
	print("KURIMANJU CANDIDATE DATA PASS: SHA256=%s bounds=%s foot_y=%d" % [FileAccess.get_sha256(ProjectSettings.globalize_path(CANDIDATE)), bounds, FOOT_Y])
	if DisplayServer.get_name() == "headless":
		quit(0)
		return
	root.size = Vector2i(720, 275)
	var panel := Control.new()
	root.add_child(panel)
	var background := ColorRect.new()
	background.color = Color("#dfecc8")
	background.size = Vector2(720, 275)
	panel.add_child(background)
	_label(panel, Vector2(20, 10), "정면 1:1 비교 · 쿠리만쥬 로컬 후보 / 미승인", 19)
	for index in range(images.size()):
		var x := 20 + index * 175
		var name: String = cast[index][0] if index < cast.size() else "쿠리만쥬 후보"
		_label(panel, Vector2(x, 54), name, 17)
		var texture := TextureRect.new()
		texture.texture = ImageTexture.create_from_image(images[index])
		texture.position = Vector2(x, 78)
		texture.size = Vector2(128, 128)
		panel.add_child(texture)
		var baseline := ColorRect.new()
		baseline.color = Color("#30885a")
		baseline.position = Vector2(x, 78 + FOOT_Y)
		baseline.size = Vector2(128, 1)
		panel.add_child(baseline)
	_label(panel, Vector2(20, 237), "초록선: 발 기준 y114. 공식 정면 원본 추출이며 걷기·배포 승인은 아닙니다.", 14)
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(ProjectSettings.globalize_path(CAPTURE)) != OK:
		push_error("Kurimanju comparison capture failed")
		quit(1)
		return
	print("KURIMANJU CANDIDATE GUI PASS: " + ProjectSettings.globalize_path(CAPTURE))
	quit(0)


func _bounds(image: Image) -> Rect2i:
	var minimum := image.get_size()
	var maximum := Vector2i(-1, -1)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a < 0.08:
				continue
			minimum = Vector2i(mini(minimum.x, x), mini(minimum.y, y))
			maximum = Vector2i(maxi(maximum.x, x), maxi(maximum.y, y))
	return Rect2i(minimum, maximum - minimum + Vector2i.ONE) if maximum.x >= 0 else Rect2i()


func _label(parent: Control, position: Vector2, value: String, size: int) -> void:
	var label := Label.new()
	label.position = position
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("#253326"))
	parent.add_child(label)
