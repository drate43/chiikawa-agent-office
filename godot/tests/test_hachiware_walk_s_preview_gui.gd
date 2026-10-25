extends SceneTree

# Run: godot --path godot --script res://tests/test_hachiware_walk_s_preview_gui.gd
# Captures only the GUI to /private/tmp; candidate and runtime assets stay untouched.
const CANDIDATE := "res://assets/candidates/hachiware_walk_s_test_20261025/hachiware_walk_s.png"
const CAPTURE := "/private/tmp/hachiware_walk_s_preview_900x600.png"
const TARGET_SIZE := Vector2i(77, 85)
const FOOT_PIVOT := Vector2i(64, 114)
const ALPHA_THRESHOLD := 0.08


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	root.title = "Hachiware Walk S candidate comparison (unapproved)"
	var source := Image.load_from_file(ProjectSettings.globalize_path(CANDIDATE))
	if source == null or source.is_empty():
		push_error("Missing candidate: " + CANDIDATE)
		quit(1)
		return
	var before := _alpha_rect(source)
	if before.size == Vector2i.ZERO:
		push_error("Candidate has no visible pixels")
		quit(1)
		return
	var raw_preview: Image = source.duplicate()
	raw_preview.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	var crop := source.get_region(before)
	crop.resize(TARGET_SIZE.x, TARGET_SIZE.y, Image.INTERPOLATE_LANCZOS)
	var aligned := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	var destination := Vector2i((128 - TARGET_SIZE.x) / 2, FOOT_PIVOT.y - TARGET_SIZE.y)
	aligned.blit_rect(crop, Rect2i(Vector2i.ZERO, TARGET_SIZE), destination)
	var after := _alpha_rect(aligned)
	print("Candidate source: %s SHA256=%s" % [CANDIDATE, FileAccess.get_sha256(ProjectSettings.globalize_path(CANDIDATE))])
	print("Alpha bounds use a >= %.2f; pivot is horizontal center / bottom-exclusive y" % ALPHA_THRESHOLD)
	print("BEFORE canvas=%s bounds=%s inferred foot=(%.1f,%d)" % [source.get_size(), before, before.get_center().x, before.end.y])
	print("RAW 128 bounds=%s inferred foot=(%.1f,%d)" % [_alpha_rect(raw_preview), _alpha_rect(raw_preview).get_center().x, _alpha_rect(raw_preview).end.y])
	print("AFTER canvas=%s bounds=%s target=%s pivot=%s (last occupied row=%d)" % [aligned.get_size(), after, TARGET_SIZE, FOOT_PIVOT, after.end.y - 1])
	if after.size != TARGET_SIZE or after.end.y != FOOT_PIVOT.y:
		push_error("Aligned candidate does not match 77x85 / foot y114")
		quit(1)
		return
	var panel := Control.new()
	root.add_child(panel)
	var background := ColorRect.new()
	background.color = Color("202a38")
	background.size = Vector2(900, 600)
	panel.add_child(background)
	_label(panel, Vector2(24, 18), "HACHIWARE / FRONT WALK S / UNAPPROVED CANDIDATE", 22)
	_label(panel, Vector2(24, 53), "Memory-only fit: alpha 77x85, foot pivot (64,114). No asset writes.", 17)
	_label(panel, Vector2(24, 85), "Top: original full canvas reduced to 128. Bottom: shared foot baseline, 1:1 pixels.", 16)
	_preview(panel, raw_preview, Vector2(56, 142), "Candidate / raw 128")
	_label(panel, Vector2(240, 147), "Source canvas: %s\nSource alpha bounds: %s\nRaw 128 alpha bounds: %s\nAligned alpha bounds: %s\nFoot pivot: (64,114), bottom-exclusive\nFit scales X/Y independently to 77x85." % [source.get_size(), before, _alpha_rect(raw_preview), after], 17)
	_preview(panel, aligned, Vector2(56, 365), "Candidate / aligned")
	var reference_specs := [
		["Hachiware / Idle S", "res://assets/candidates/hachiware_actions_v2/walk_placeholder.res", "idle_S"],
		["Chiikawa / Walk S F0", "res://assets/candidates/chiikawa_agy_motion_poc/chiikawa_walk_8dir.res", "walk_S"],
		["Usagi / Walk S F0", "res://assets/candidates/usagi_actions_v3/walk_placeholder.res", "walk_S"],
	]
	for index in range(reference_specs.size()):
		var spec: Array = reference_specs[index]
		var frames := load(String(spec[1])) as SpriteFrames
		if frames == null or not frames.has_animation(spec[2]) or frames.get_frame_count(spec[2]) == 0:
			push_error("Missing comparison animation: %s / %s" % [spec[1], spec[2]])
			quit(1)
			return
		var image := frames.get_frame_texture(spec[2], 0).get_image()
		print("REFERENCE %s bounds=%s (native resource pixels, no actor scale)" % [spec[0], _alpha_rect(image)])
		_preview(panel, image, Vector2(266 + index * 210, 365), spec[0])
	_label(panel, Vector2(24, 539), "Green: foot y114. Orange: alpha bounds (a >= 0.08). References use native resource pixels.", 16)
	_label(panel, Vector2(24, 568), "Capture: " + CAPTURE, 14)
	if DisplayServer.get_name() == "headless":
		print("HEADLESS DATA PASS: GUI render/capture NOT executed")
		quit(0)
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var capture := root.get_texture().get_image()
	if capture.get_size() != Vector2i(900, 600) or capture.save_png(CAPTURE) != OK:
		push_error("Failed to save 900x600 GUI capture")
		quit(1)
		return
	print("GUI RENDER PASS: 900x600 capture saved to " + CAPTURE)
	await create_timer(2.0).timeout
	quit(0)


func _alpha_rect(image: Image) -> Rect2i:
	var minimum := image.get_size()
	var maximum := Vector2i(-1, -1)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a < ALPHA_THRESHOLD:
				continue
			minimum = Vector2i(mini(minimum.x, x), mini(minimum.y, y))
			maximum = Vector2i(maxi(maximum.x, x), maxi(maximum.y, y))
	return Rect2i(minimum, maximum - minimum + Vector2i.ONE) if maximum.x >= 0 else Rect2i()


func _preview(parent: Control, image: Image, origin: Vector2, title: String) -> void:
	_label(parent, origin - Vector2(24, 32), title, 16)
	var backing := ColorRect.new()
	backing.position = origin
	backing.size = Vector2(128, 128)
	backing.color = Color("465265")
	parent.add_child(backing)
	var texture := TextureRect.new()
	texture.texture = ImageTexture.create_from_image(image)
	texture.position = origin
	texture.size = Vector2(128, 128)
	parent.add_child(texture)
	var outline := ReferenceRect.new()
	var bounds := _alpha_rect(image)
	outline.position = origin + Vector2(bounds.position)
	outline.size = Vector2(bounds.size)
	outline.border_color = Color("f5b65d")
	outline.editor_only = false
	parent.add_child(outline)
	var baseline := ColorRect.new()
	baseline.position = origin + Vector2(0, FOOT_PIVOT.y)
	baseline.size = Vector2(128, 1)
	baseline.color = Color("65e6ab")
	parent.add_child(baseline)
	_label(parent, origin + Vector2(-24, 136), "%s\nfoot bottom y%d" % [bounds.size, bounds.end.y], 15)


func _label(parent: Control, position: Vector2, text: String, font_size: int) -> void:
	var label := Label.new()
	label.position = position
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
