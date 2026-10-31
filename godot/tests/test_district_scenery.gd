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
		for bounds in scenery.solid_rects:
			for zone in world.interactions:
				for point in world.interactions[zone]:
					if bounds.grow(32).has_point(point.action_position):
						return _fail("A background building blocks a reserved action position")
		if scenery.get_child_count() != scenery.solid_rects.size() + 1:
			return _fail("Map switching leaked old scenery collision bodies")
	print("DISTRICT SCENERY PASS: landscape bounds, three manager places, full district capacity and clear action positions, base/expanded/restored")
	quit(0)

func _fail(message: String) -> void:
	push_error("DISTRICT SCENERY FAIL: " + message)
	quit(1)
