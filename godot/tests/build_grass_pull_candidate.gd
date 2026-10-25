extends SceneTree

const ASSET_DIR := "res://assets/candidates/chiikawa_grass_pull_v1/"
const RAW_NAMES := ["ready", "grip", "tug", "ready"]
const SOURCE_CROP := Rect2i(286, 263, 682, 787)
const TARGET_SIZE := Vector2i(76, 83)
const TARGET_POSITION := Vector2i(26, 31)


func _initialize() -> void:
	var frames := SpriteFrames.new()
	frames.add_animation("grass_pull_N")
	frames.set_animation_loop("grass_pull_N", true)
	for index in range(RAW_NAMES.size()):
		var source_path := ProjectSettings.globalize_path(ASSET_DIR + "raw/" + RAW_NAMES[index] + ".png")
		var image := Image.load_from_file(source_path)
		if image == null or image.is_empty() or image.get_width() < SOURCE_CROP.end.x or image.get_height() < SOURCE_CROP.end.y:
			_fail("Invalid source: " + source_path)
			return
		image.convert(Image.FORMAT_RGBA8)
		var crop := image.get_region(SOURCE_CROP)
		crop.resize(TARGET_SIZE.x, TARGET_SIZE.y, Image.INTERPOLATE_LANCZOS)
		var frame := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		frame.fill(Color.TRANSPARENT)
		frame.blit_rect(crop, Rect2i(Vector2i.ZERO, TARGET_SIZE), TARGET_POSITION)
		for y in range(128):
			for x in range(128):
				var color := frame.get_pixel(x, y)
				if color.a < 0.04:
					frame.set_pixel(x, y, Color.TRANSPARENT)
		var output_path := ProjectSettings.globalize_path(ASSET_DIR + "frame_%d.png" % index)
		if frame.save_png(output_path) != OK:
			_fail("Could not save: " + output_path)
			return
		frames.add_frame("grass_pull_N", ImageTexture.create_from_image(frame))
	if ResourceSaver.save(frames, ASSET_DIR + "grass_pull_N.res") != OK:
		_fail("Could not save SpriteFrames")
		return
	print("GRASS CANDIDATE BUILT: 4 frames, 128x128")
	quit(0)


func _fail(message: String) -> void:
	push_error("GRASS CANDIDATE FAIL: " + message)
	quit(1)
