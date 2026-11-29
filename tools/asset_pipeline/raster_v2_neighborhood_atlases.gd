extends SceneTree

const ATLAS_SIZE := Vector2i(704, 440)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("Expected the SVG source folder and the PNG destination folder.")
		quit(1)
		return
	var sources := DirAccess.get_files_at(args[0])
	if sources.is_empty():
		push_error("No neighborhood atlas sources found in " + args[0])
		quit(1)
		return
	for file in sources:
		if file.get_extension() != "svg":
			continue
		var source := args[0].path_join(file)
		var image := Image.new()
		if image.load_svg_from_string(FileAccess.get_file_as_string(source), 3.0) != OK:
			push_error("Could not rasterize " + source)
			quit(1)
			return
		image.resize(ATLAS_SIZE.x, ATLAS_SIZE.y, Image.INTERPOLATE_LANCZOS)
		var output := args[1].path_join(file.get_basename() + ".png")
		if image.save_png(output) != OK:
			push_error("Could not write " + output)
			quit(1)
			return
	quit()
