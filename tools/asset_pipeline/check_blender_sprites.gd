extends SceneTree


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() != 1:
		push_error("Pass the absolute sprite manifest path after --")
		quit(1)
		return
	var path := arguments[0]
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not manifest is Dictionary or manifest.get("assets", {}).is_empty():
		push_error("Empty or invalid sprite manifest")
		quit(1)
		return
	var count := 0
	for asset: Dictionary in manifest.assets.values():
		var dimensions := Vector2i(int(asset.size[0]), int(asset.size[1]))
		for frame: Dictionary in asset.frames:
			var image_path := path.get_base_dir().path_join(String(frame.file))
			var image := Image.load_from_file(image_path)
			var pivot := Vector2i(int(frame.pivot[0]), int(frame.pivot[1]))
			if image == null or image.get_size() != dimensions or not Rect2i(Vector2i.ZERO, dimensions).has_point(pivot) \
					or image.detect_alpha() == Image.ALPHA_NONE or FileAccess.get_sha256(image_path) != frame.sha256:
				push_error("Invalid sprite frame: " + image_path)
				quit(1)
				return
			var sprite := Sprite2D.new()
			sprite.centered = false
			sprite.texture = ImageTexture.create_from_image(image)
			sprite.offset = -Vector2(pivot)
			root.add_child(sprite)
			count += 1
	print("GODOT BLENDER SPRITES: %d frames verified" % count)
	quit(0)
