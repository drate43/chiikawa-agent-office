extends SceneTree

# Every hamlet home spot walk_home can hand out (each door, beside it, above it: cast_director.HOME_OVERFLOW) is
# outside every booth + 20 px, on the navigation mesh and HOME_SPACING apart, on both maps, so all 8 resting
# characters can go inside their home (venue home_sleep). From inside the hamlet the walk home is a direct mesh
# route to the door (no detour to the road north of the houses).
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("HOME DOOR CLEARANCE FAIL: " + message)


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/home-door-clearance-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	for _frame in range(8):
		await physics_frame
	var cast = world.cast
	for expanded in [true, false]:
		world.map_switcher.apply_map_comparison(expanded, false)
		for _frame in range(10):
			await physics_frame
		var nav: RID = world.navigation_region.get_navigation_map()
		var spots: Array[Vector2] = []
		for home: Vector2 in world.ZONE_INFO.hamlet.interactionPositions:
			for offset: Vector2 in [Vector2.ZERO] + cast.HOME_OVERFLOW:
				spots.append(home + Vector2(0, -24) + offset)
		_check(spots.size() >= world.agents.size(), "fewer home spots (%d) than characters" % spots.size())
		for spot in spots:
			_check(not world.ambient_villagers.in_booth(spot, 20.0), "home spot %s inside a booth + 20 (expanded=%s)" % [spot, expanded])
			_check(NavigationServer2D.map_get_closest_point(nav, spot).distance_to(spot) <= 8.0, "home spot %s off the mesh (expanded=%s)" % [spot, expanded])
			for other in spots:
				_check(other == spot or other.distance_to(spot) >= cast.HOME_SPACING, "home spots %s and %s closer than HOME_SPACING" % [spot, other])
		var route: PackedVector2Array = cast._home_route(spots[0], spots[3])
		_check(route.size() == 1 and route[0] == spots[3], "door to door inside the hamlet detours: %s" % route)
		var from_road: PackedVector2Array = cast._home_route(world.ZONE_INFO.central.roadEntry, spots[0])
		_check(from_road.size() > 1 and from_road[-1] == spots[0], "walk home from the centre lost the road route: %s" % from_road)
	print("HOME DOOR CLEARANCE %s: failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)
