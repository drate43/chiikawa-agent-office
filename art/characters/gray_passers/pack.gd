extends "../turns/pack_toon.gd"

# The shared stroke, alpha filtering and foot alignment match the residents.
# At a four-unit camera width, 356 pixels per render give 89 pixels per unit.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var stage := args[0]
	var output := stage.path_join("sheets")
	var kinds := args.slice(1) if args.size() > 1 else PackedStringArray(["round", "point", "long"])
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(1)
		return
	size = 356
	for kind in kinds:
		raw = stage.path_join("raw").path_join(kind)
		for action in ["idle", "walk"]:
			var count := 8 if action == "walk" else 1
			var sheet := Image.create(256 * count, 256 * DIRECTIONS.size(), false, Image.FORMAT_RGBA8)
			var low := 256
			var high := 0
			for row in DIRECTIONS.size():
				var clip := "%s_%s" % [action, DIRECTIONS[row]]
				for column in count:
					var tile := compose(clip, column, 2)
					var bounds := tile.get_used_rect()
					if bad or not bounds.has_area() or bounds.end.y != 228 or bounds.size.y > 206:
						push_error("Invalid %s/%s frame %d: %s" % [kind, clip, column, bounds])
						quit(1)
						return
					low = mini(low, bounds.size.y)
					high = maxi(high, bounds.size.y)
					sheet.blit_rect(tile, Rect2i(0,0,256,256), Vector2i(column, row) * 256)
			var filename := kind + ("_idle.png" if action == "idle" else ".png")
			if sheet.save_png(output.path_join(filename)) != OK:
				quit(1)
				return
			print(filename, " ", sheet.get_size(), " height ", low, "..", high)
	quit(0)
