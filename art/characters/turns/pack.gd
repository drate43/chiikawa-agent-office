extends SceneTree

const DIRECTIONS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const Geometry := preload("res://scripts/frame_geometry.gd")


func _initialize() -> void:
	var raw := OS.get_cmdline_user_args()[0]
	var sheet := Image.create(160 * 8, 160 * 15, false, Image.FORMAT_RGBA8)
	var row := 0
	for id in ["chiikawa", "hachiware", "usagi"]:
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		for col in range(8):
			var direction: String = DIRECTIONS[col]
			for index in range(5):
				var path := "%s/%s/%s%d.png" % [raw, id, direction, index]
				var image := Image.load_from_file(path)
				if image == null or image.is_empty():
					push_error(path)
					quit(1)
					return
				var pose := compose(image, 148 if id == "usagi" else 134)
				sheet.blit_rect(pose, Rect2i(0, 0, 160, 160), Vector2i(col, row + index) * 160)
				var animation: String = ("idle_" if index == 0 else "walk_") + direction
				if not frames.has_animation(animation):
					frames.add_animation(animation)
					frames.set_animation_speed(animation, 8)
				frames.add_frame(animation, ImageTexture.create_from_image(pose))
		var folder := "res://assets/candidates/%s_solo_3d_v2" % id
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		if ResourceSaver.save(frames, folder + "/walk.res", ResourceSaver.FLAG_COMPRESS) != OK:
			quit(1)
			return
		row += 5
	quit(sheet.save_png(ProjectSettings.globalize_path("res://../art/characters/turns/poses.png")))


func compose(image: Image, size: int) -> Image:
	image.convert(Image.FORMAT_RGBA8)
	image.fix_alpha_edges()
	image.resize(size, size, Image.INTERPOLATE_LANCZOS)
	var pose := Image.create(160, 160, false, Image.FORMAT_RGBA8)
	var base := Vector2i(Geometry.RUNTIME_FOOT_PIVOT) - Vector2i(size / 2, image.get_used_rect().end.y)
	var ink := Color("#482f2c")
	for y in range(size):
		for x in range(size):
			if image.get_pixel(x, y).a >= 0.5:
				pose.fill_rect(Rect2i(base + Vector2i(x, y) - Vector2i.ONE, Vector2i(3, 3)), ink)
	pose.blend_rect(image, image.get_used_rect(), base + image.get_used_rect().position)
	pose.fix_alpha_edges()
	return pose
