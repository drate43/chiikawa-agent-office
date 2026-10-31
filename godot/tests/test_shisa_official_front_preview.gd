extends SceneTree

const CANDIDATE := "res://assets/candidates/shisa_front_poc/official_front_S.png"
const SOURCE := "res://../references/local/chiikawa/source_charapage.png"
const CROP := "res://assets/candidates/shisa_front_poc/official_front_source_rgba.png"
const CAPTURE := "res://../docs/images/captures/characters/shisa/task62-shisa-official-compare.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var image := Image.load_from_file(ProjectSettings.globalize_path(CANDIDATE))
	var source := Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
	var crop := Image.load_from_file(ProjectSettings.globalize_path(CROP))
	source.convert(Image.FORMAT_RGBA8)
	assert(crop.get_data() == source.get_region(Rect2i(2636, 0, 398, 355)).get_data(), "Native RGBA crop differs")
	assert(image.get_size() == Vector2i(128, 128) and image.get_format() == Image.FORMAT_RGBA8)
	assert(image.get_used_rect() == Rect2i(16, 28, 96, 86))
	for y in range(128):
		for x in range(128):
			if x < 16 or x >= 112 or y < 28 or y >= 114:
				assert(image.get_pixel(x, y).a == 0.0, "Padding must stay transparent")
	print("SHISA DATA PASS: exact native RGBA crop; 128x128 RGBA8; bounds=(16,28,96,86); foot=(64,114)")
	if DisplayServer.get_name() == "headless":
		print("SHISA GUI NOT_TESTED: headless mode")
		quit(0)
		return
	root.size = Vector2i(900, 600)
	root.content_scale_size = Vector2i(900, 600)
	var panel := Control.new()
	root.add_child(panel)
	_rect(panel, Vector2.ZERO, Vector2(900, 600), Color("dfecc8"))
	_label(panel, Vector2(24, 18), "Task62 · Official Shisa front / UNAPPROVED local candidate", 23)
	_label(panel, Vector2(24, 55), "900 x 600 Godot · actual game sprite scales · shared ground line", 18)
	_rect(panel, Vector2(24, 302), Vector2(852, 1), Color("40865b"))
	var specs := [
		["Chiikawa", "chiikawa_agy_motion_poc/chiikawa_walk_8dir.res", 1.0, 0.0],
		["Hachiware", "hachiware_actions_v2/walk_placeholder.res", 1.0, 0.0],
		["Usagi", "usagi_actions_v3/walk_placeholder.res", 1.1, -5.0],
	]
	for index in range(specs.size()):
		var spec: Array = specs[index]
		var frames := load("res://assets/candidates/" + spec[1]) as SpriteFrames
		var texture: Texture2D = frames.get_frame_texture("idle_S", 0) if frames.has_animation("idle_S") else load("res://assets/candidates/chiikawa_user_sheet/idle_S.png")
		var bounds := texture.get_image().get_used_rect()
		var at := Vector2(135 + index * 210, 252 + float(spec[3]))
		_sprite(panel, texture, at, float(spec[2]))
		var size := Vector2(bounds.size) * float(spec[2])
		_label(panel, Vector2(at.x - 74, 325), "%s  x%.1f" % [spec[0], spec[2]], 18)
		_label(panel, Vector2(at.x - 74, 353), "visible %.1f x %.1f" % [size.x, size.y], 15)
		print("SHISA COMPARE %s: bounds=%s scale=%s foot_y=%s" % [spec[0], bounds, spec[2], at.y + (bounds.end.y - 64) * spec[2]])
	_sprite(panel, ImageTexture.create_from_image(image), Vector2(765, 252), 1.0)
	_label(panel, Vector2(690, 325), "Shisa  x1.0", 18)
	_label(panel, Vector2(690, 353), "visible 96 x 86", 15)
	_label(panel, Vector2(24, 414), "Shisa: source RGBA crop -> nearest-neighbor 96 x 86 -> 128 x 128", 18)
	_label(panel, Vector2(24, 449), "Two arms / two feet / ears / mane / torso retained. Pivot: (64,114).", 17)
	_label(panel, Vector2(24, 484), "Caution: official atlas already touches ear tips at source y=0.", 17)
	_label(panel, Vector2(24, 519), "Existing trio: inspired / unapproved. Shisa: official-derived / unapproved.", 17)
	_label(panel, Vector2(24, 553), "Comparison only: no world registration, generated assets, or release approval.", 16)
	await process_frame
	await RenderingServer.frame_post_draw
	var capture := root.get_texture().get_image()
	assert(capture.get_size() == Vector2i(900, 600))
	assert(capture.save_png(ProjectSettings.globalize_path(CAPTURE)) == OK)
	print("SHISA GUI PASS: " + CAPTURE)
	quit(0)


func _sprite(parent: Node, texture: Texture2D, at: Vector2, factor: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = at
	sprite.scale = Vector2.ONE * factor
	parent.add_child(sprite)


func _rect(parent: Node, at: Vector2, size: Vector2, color: Color) -> void:
	var rect := ColorRect.new()
	rect.position = at
	rect.size = size
	rect.color = color
	parent.add_child(rect)


func _label(parent: Node, at: Vector2, value: String, size: int) -> void:
	var label := Label.new()
	label.position = at
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("253326"))
	parent.add_child(label)
