extends SceneTree

const CAPTURE := "/private/tmp/hachiware-gemini-web-128-preview.png"
const TARGET := Vector2i(77, 85)
const PIVOT := Vector2i(64, 114)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../art/characters/hachiware/walk/gemini_web_pro_left_step_20261025.png").simplify_path()
	var source := Image.load_from_file(path)
	if source == null or source.is_empty():
		push_error("Missing Gemini web candidate: " + path)
		quit(1)
		return
	var bounds := _foreground_bounds(source)
	if bounds.size.x < 100 or bounds.size.y < 100:
		push_error("Candidate foreground missing")
		quit(1)
		return
	var crop := source.get_region(bounds)
	crop.resize(TARGET.x, TARGET.y, Image.INTERPOLATE_LANCZOS)
	var fitted := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	fitted.fill(Color.WHITE)
	fitted.blit_rect(crop, Rect2i(Vector2i.ZERO, TARGET), Vector2i((128 - TARGET.x) / 2, PIVOT.y - TARGET.y))
	var frames := load("res://assets/candidates/hachiware_actions_v2/walk_placeholder.res") as SpriteFrames
	var idle := frames.get_frame_texture("idle_S", 0).get_image()
	print("GEMINI PREVIEW source=%s SHA256=%s foreground=%s fitted=%s pivot=%s" % [source.get_size(), FileAccess.get_sha256(path), bounds, TARGET, PIVOT])
	root.size = Vector2i(760, 420)
	var panel := Control.new()
	root.add_child(panel)
	var bg := ColorRect.new()
	bg.color = Color("#273144")
	bg.size = Vector2(760, 420)
	panel.add_child(bg)
	_label(panel, Vector2(20, 12), "Hachiware S: current Idle vs Gemini web candidate / unapproved", 19)
	_show(panel, idle, Vector2(55, 95), "Current Idle S")
	_show(panel, fitted, Vector2(395, 95), "Gemini web / fitted")
	_label(panel, Vector2(20, 375), "Candidate white background is preserved; crop and fit are memory-only. No runtime asset change.", 14)
	if DisplayServer.get_name() == "headless":
		print("GEMINI PREVIEW HEADLESS PASS; GUI NOT_TESTED")
		quit(0)
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.get_size() != Vector2i(760, 420) or image.save_png(CAPTURE) != OK:
		push_error("Preview capture failed")
		quit(1)
		return
	print("GEMINI PREVIEW GUI PASS: " + CAPTURE)
	quit(0)


func _foreground_bounds(image: Image) -> Rect2i:
	var minimum := image.get_size()
	var maximum := Vector2i(-1, -1)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var color := image.get_pixel(x, y)
			if color.r > 0.93 and color.g > 0.93 and color.b > 0.93:
				continue
			minimum = Vector2i(mini(minimum.x, x), mini(minimum.y, y))
			maximum = Vector2i(maxi(maximum.x, x), maxi(maximum.y, y))
	return Rect2i(minimum, maximum - minimum + Vector2i.ONE) if maximum.x >= 0 else Rect2i()


func _show(parent: Control, image: Image, origin: Vector2, title: String) -> void:
	_label(parent, origin + Vector2(0, -30), title, 18)
	var rect := TextureRect.new()
	rect.texture = ImageTexture.create_from_image(image)
	rect.position = origin
	rect.size = Vector2(256, 256)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	parent.add_child(rect)
	var baseline := ColorRect.new()
	baseline.color = Color("#26aa77")
	baseline.position = origin + Vector2(0, PIVOT.y * 2)
	baseline.size = Vector2(256, 2)
	parent.add_child(baseline)


func _label(parent: Control, origin: Vector2, value: String, font_size: int) -> void:
	var label := Label.new()
	label.position = origin
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
