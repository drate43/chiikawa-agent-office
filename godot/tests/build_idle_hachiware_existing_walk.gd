extends SceneTree
# Repack the existing four-frame Hachiware candidate for the independent idle village.
# godot --headless --path godot --script res://tests/build_idle_hachiware_existing_walk.gd

const BASE := "res://assets/candidates/hachiware_actions_v2/walk_placeholder.res"
const SOURCE := "res://assets/candidates/hachiware_walk_gpt_v3/"
const OUTPUT := "res://assets/candidates/hachiware_existing_walk_20261105/v3_walk.res"


func _initialize() -> void:
	var frames: SpriteFrames = load(BASE).duplicate(true)
	for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		var source_direction: String = {"SW": "SE", "W": "E", "NW": "NE"}.get(direction, direction)
		var animation: String = "walk_" + direction
		var target_height: int = frames.get_frame_texture(animation, 0).get_image().get_used_rect().size.y
		var images: Array[Image] = []
		var source_height := 0
		for index in range(4):
			var path := SOURCE + "walk_%s_%d.png" % [source_direction, index]
			var image := Image.load_from_file(ProjectSettings.globalize_path(path))
			if image == null or image.get_size() != Vector2i(128, 128):
				push_error("Missing or invalid walk frame: " + path)
				quit(1)
				return
			images.append(image)
			source_height = maxi(source_height, image.get_used_rect().size.y)
		var scale_factor := float(target_height) / float(source_height)
		frames.remove_animation(animation)
		frames.add_animation(animation)
		frames.set_animation_speed(animation, 8.0)
		frames.set_animation_loop(animation, true)
		for image in images:
			if direction in ["SW", "W", "NW"]:
				image.flip_x()
			image.resize(roundi(128.0 * scale_factor), roundi(128.0 * scale_factor), Image.INTERPOLATE_LANCZOS)
			var normalized := Image.create(128, 128, false, Image.FORMAT_RGBA8)
			var offset := Vector2i(roundi(64.0 - 64.0 * scale_factor), 114 - image.get_used_rect().end.y)
			normalized.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
			frames.add_frame(animation, ImageTexture.create_from_image(normalized))
	var error := ResourceSaver.save(frames, OUTPUT)
	print("IDLE HACHIWARE EXISTING WALK: ", "PASS" if error == OK else error)
	quit(0 if error == OK else 1)
