extends "res://pack_toon.gd"
# This file runs only inside the isolated build project created by pack.py.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var output := args[0].path_join("hachiware_hunt_v2")
	var template := args[1]
	raw = args[0].path_join("raw/hachiware")
	size = _render_size("hachiware")
	var folder := output.path_join("hunting")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Cannot create " + folder)
		quit(1)
		return
	var original: SpriteFrames = load(template.path_join("walk.res"))
	var frames := original.duplicate() as SpriteFrames
	var checked := 0
	for direction in DIRECTIONS:
		for behavior in ["idle", "walk"]:
			var animation: String = behavior + "_" + direction
			var count := 4 if behavior == "idle" else 8
			if frames.get_frame_count(animation) != count:
				push_error("Unexpected source count " + animation)
				bad = true
				continue
			for i in count:
				var img := compose(animation,i)
				var before := original.get_frame_texture(animation,i).get_image()
				if not _aligned(img,before):
					push_error("Geometry changed " + animation + " " + str(i))
					bad = true
				frames.set_frame(animation,i,ImageTexture.create_from_image(img),
					original.get_frame_duration(animation,i))
				checked += 1
	if Geometry.body_height(frames.get_frame_texture("idle_S",0).get_image()) != Geometry.body_height(original.get_frame_texture("idle_S",0).get_image()):
		push_error("Standing body height changed")
		bad = true
	var path := template.path_join("hunting/action.json")
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var sheet := Image.create(1024,256,false,Image.FORMAT_RGBA8)
	var previous := Image.load_from_file(template.path_join("hunting/sheet.png"))
	for row in meta.directions.size():
		for i in meta.frames_per_direction:
			var img := compose("hunting_" + meta.directions[row],i)
			var at := Vector2i(i,row)*128
			var before := previous.get_region(Rect2i(at,Vector2i(128,128)))
			if not _aligned(img,before):
				push_error("Geometry changed in hunt " + str(row) + " " + str(i))
				bad = true
			sheet.blit_rect(img,Rect2i(0,0,128,128),at)
			checked += 1
	if checked != 112 or bad:
		quit(1)
		return
	var png := folder.path_join("sheet.png")
	if ResourceSaver.save(frames,output.path_join("walk.res"),ResourceSaver.FLAG_COMPRESS) != OK or sheet.save_png(png) != OK:
		push_error("Could not write cape assets")
		quit(1)
		return
	meta.sheet_sha256 = FileAccess.get_sha256(png)
	write_json(folder.path_join("action.json"),meta)
	write_json(output.path_join("index.json"),{"version":1, "character_id":"hachiware", "clips":["hunting/action.json"]})
	print("Verified ",checked," frames. Idle fit ", Geometry.fit_scale(frames))
	quit(0)


func _aligned(image: Image, original: Image) -> bool:
	var now := image.get_used_rect()
	var before := original.get_used_rect()
	return image.get_size() == original.get_size() and now.end.y == before.end.y \
		and now.position.y == before.position.y and now.position.x > 1 and now.end.x < 127
