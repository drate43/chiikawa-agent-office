extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://district_signs_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for expanded in [false, true, false]:
		world.map_switcher.apply_map_comparison(expanded)
		await process_frame
		var art = world.get_node("VillageArt")
		var signs = art.get_node("DistrictSigns")
		if signs.zone_info.size() != world.ZONE_INFO.size() or signs.zone_info.size() < 11:
			return _fail("Map switching lost district signs")
		if signs.z_as_relative or signs.z_index != -1:
			return _fail("Signs must stay above ground and below characters")
		for zone in world.ZONE_INFO:
			var info: Dictionary = signs.zone_info[zone]
			var bounds: Rect2 = signs.board_rect(info)
			if not Rect2(Vector2.ZERO, Vector2(world.world_size)).encloses(bounds):
				return _fail("Sign is outside map: " + zone)
			var lines := [String(info.mapTitle), String(info.mapPurpose), "AI 작업 · " + String(info.mapSessionWork)]
			for index in range(lines.size()):
				if ThemeDB.fallback_font.get_string_size(lines[index], HORIZONTAL_ALIGNMENT_LEFT, -1, signs.FONT_SIZES[index]).x > 260:
					return _fail("Sign wording is clipped: " + zone)
			for point in info.get("interactionPositions", []):
				if bounds.grow(25).has_point(point):
					return _fail("Sign covers a work position: " + zone)
			for road_index in range(art.paths.size()):
				var road: PackedVector2Array = art.paths[road_index]
				var clearance := 24.0 if road_index < art.path_roles.size() and art.path_roles[road_index] == "main" else 16.0
				for index in range(1, road.size()):
					var steps := ceili(road[index - 1].distance_to(road[index]) / 4.0)
					for step in range(steps + 1):
						if bounds.grow(clearance).has_point(road[index - 1].lerp(road[index], float(step) / maxi(steps, 1))):
							return _fail("Sign covers a road: %s at %s (road %s)" % [zone, road[index - 1].lerp(road[index], float(step) / maxi(steps, 1)), road_index])
	print("DISTRICT SIGNS PASS: base 11 / expanded 12 districts, three readable lines, clear roads and work positions, base/expanded/restored")
	quit(0)


func _fail(message: String) -> void:
	push_error("DISTRICT SIGNS FAIL: " + message)
	quit(1)
