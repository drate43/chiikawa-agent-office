extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://district_scenery_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(5):
		await physics_frame
	var scenery = world.get_node("DistrictScenery")
	for expanded in [false, true, false]:
		world.map_switcher.apply_map_comparison(expanded)
		if scenery.ground_texture == null or scenery.ground_bounds != Rect2(0, 0, world.EXPANDED_SIZE.x, world.EXPANDED_SIZE.y):
			return _fail("Missing continuous shared landscape canvas")
		if scenery.plates.is_empty() or scenery.booths.size() != 3:
			return _fail("Missing landscape or manager places")
		var expected_plates := 12 if expanded else 11
		if scenery.plates.size() != expected_plates or scenery.active_zones.size() != expected_plates:
			return _fail("Every district needs a visible painted ground: %d / %d" % [scenery.active_zones.size(), expected_plates])
		for plate in scenery.plates:
			if plate.draw and not scenery.active_zones.has(plate.zone):
				return _fail("Visible district plate is not marked active: " + plate.zone)
			if not plate.draw and scenery.active_zones.has(plate.zone):
				return _fail("Hidden district plate suppresses its district landmarks: " + plate.zone)
			if plate.get("cover", false) and not scenery.covered_rects.has(plate.rect):
				return _fail("Covered district does not suppress random decoration: " + plate.zone)
			if not Rect2(Vector2.ZERO, Vector2(world.world_size)).encloses(plate.rect):
				return _fail("District art extends past map bounds")
		for zone in world.interactions:
			var points: Array = world.interactions[zone]
			var info: Dictionary = world.ZONE_INFO[zone]
			if points.size() != int(info.interactionSlots):
				return _fail("Zone capacity changed: " + zone)
			for index in range(points.size()):
				if not info.bounds.has_point(points[index].action_position):
					return _fail("Action point outside its district: " + zone)
				if zone == "forest":
					# A hand-height fruit tree must fit beside each worker without merging with its neighbour.
					var tree_rect := Rect2(points[index].action_position + Vector2(-3, -86), Vector2(94, 78))
					if not info.bounds.encloses(tree_rect):
						return _fail("Fruit tree leaves its work clearing")
					for previous in range(index):
						var previous_rect := Rect2(points[previous].action_position + Vector2(-3, -86), Vector2(94, 78))
						if tree_rect.intersects(previous_rect):
							return _fail("Fruit trees overlap and hide picking spots")
				if zone == "meadow":
					var counter_rect := Rect2(world.ZONES.meadow + Vector2(3, -103), Vector2(104, 53))
					if counter_rect.grow(4.0).has_point(points[index].action_position):
						return _fail("Weed work position hides beneath the collection counter")
				for other in range(index):
					if points[index].action_position.distance_to(points[other].action_position) < 60.0:
						return _fail("Action positions overlap: " + zone)
		for booth in scenery.booths:
			if not Rect2(Vector2.ZERO, Vector2(world.world_size)).encloses(booth.rect):
				return _fail("Manager booth extends past map bounds")
			var figure = world.staff_npcs.figures[booth.staff].node
			if not booth.rect.has_point(figure.position):
				return _fail("Manager is detached from their booth")
			# The three armor managers read at one height (labor's native 128 px), larger than the 75-110 px cast.
			var drawn: Vector2 = figure.display_size if figure.display_size != Vector2.ZERO else figure.texture.get_size()
			if absf(drawn.y - 128.0) > 4.0:
				return _fail("Armor manager drawn at a different scale: %s %s" % [booth.staff, drawn])
			var painted := _painted_rect(booth.texture, booth.rect)
			var home: String = world.staff_npcs.figures[booth.staff].entry.zone
			for zone in world.ZONE_INFO:
				var info: Dictionary = world.ZONE_INFO[zone]
				if zone != home and info.bounds.intersects(painted):
					return _fail("Manager booth spills into another district: %s -> %s" % [booth.staff, zone])
				if info.has("mapSignPosition") and world.get_node("VillageArt/DistrictSigns").board_rect(info).intersects(painted):
					return _fail("Manager booth covers a district sign: %s / %s" % [booth.staff, zone])
		for bounds in scenery.solid_rects:
			for zone in world.interactions:
				for point in world.interactions[zone]:
					if bounds.grow(32).has_point(point.action_position):
						return _fail("A background building blocks a reserved action position")
		if scenery.get_child_count() != scenery.solid_rects.size() + 1:
			return _fail("Map switching leaked old scenery collision bodies")
	print("DISTRICT SCENERY PASS: landscape bounds, three manager places, full district capacity and clear action positions, base/expanded/restored")
	quit(0)

# Opaque part of a booth picture in world space (the PNGs carry wide transparent margins).
func _painted_rect(texture: Texture2D, rect: Rect2) -> Rect2:
	var image := texture.get_image()
	var found := Rect2i()
	for y in range(0, image.get_height(), 4):
		for x in range(0, image.get_width(), 4):
			if image.get_pixel(x, y).a >= 0.5:
				found = Rect2i(x, y, 1, 1) if found.size == Vector2i.ZERO else found.expand(Vector2i(x, y))
	var scale := rect.size / Vector2(image.get_size())
	return Rect2(rect.position + Vector2(found.position) * scale, Vector2(found.size) * scale)


func _fail(message: String) -> void:
	push_error("DISTRICT SCENERY FAIL: " + message)
	quit(1)
