extends "pack_toon.gd"

# Pack only the staged ramen clips. Original walk resources and all other actions stay untouched.
func _initialize() -> void:
	var stage := OS.get_cmdline_user_args()[0]
	for id: String in ["kani", "kurimanju"]:
		raw = stage.path_join(id)
		var action := id + "_v1_ramen"
		var output := raw.path_join(action)
		if DirAccess.make_dir_recursive_absolute(output) != OK:
			quit(1)
			return
		for factor: int in [1, 4]:
			size = _render_size(id) * factor
			var cell := 128 * factor
			var sheet := Image.create(cell * 8, cell, false, Image.FORMAT_RGBA8)
			for i in 8:
				var tile := compose(action + "_S", i, factor)
				var bounds := tile.get_used_rect()
				if bad or not bounds.has_area() or bounds.end.y != int(Geometry.FOOT_PIVOT.y) * factor:
					push_error("Invalid contact: %s frame %d %s" % [action, i, bounds])
					quit(1)
					return
				sheet.blit_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), Vector2i(i * cell, 0))
			var png := output.path_join("sheet.png") if factor == 1 else raw.path_join("clip_" + action + "_S.png")
			if sheet.save_png(png) != OK:
				quit(1)
				return
			print(action, " ", sheet.get_size())
		write_json(output.path_join("action.json"), {
			"version": 1, "action_id": action, "animation_id": action, "character_id": id,
			"behavior": "eating", "directions": ["S"], "frames_per_direction": 8,
			"fps": 6, "frame_size": 128, "foot_pivot": [64, 114], "loop_policy": "loop",
			"canon_status": "invented", "distribution_allowed": false, "sheet_path": "sheet.png",
			"sheet_sha256": FileAccess.get_sha256(output.path_join("sheet.png"))
		})
	quit(0)
