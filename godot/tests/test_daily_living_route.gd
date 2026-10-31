extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(8):
		await physics_frame
	if not _check_routes(world):
		return
	var actor = world.agents[0]
	world.controllers[0].clear_assignment()
	world.controllers[0].set_process(false)
	actor.global_position = world.ZONES.hamlet
	var route: PackedVector2Array = world.path_graph.get_point_path(world.zone_ids.hamlet, world.zone_ids.rest)
	route.append(world.ZONES.rest)
	actor.assign_task("idle", route)
	for _frame in range(1100):
		var previous: Vector2 = actor.global_position
		await physics_frame
		if actor.global_position.distance_to(previous) > actor.move_speed / 60.0 + 2.0:
			_fail("Character teleported on the home-to-rest lane")
			return
		if actor.route.is_empty():
			break
	if not actor.route.is_empty() or actor.global_position.distance_to(world.ZONES.rest) > 18.0:
		_fail("Character did not reach the rest area")
		return
	world.map_switcher.set_map_comparison(true)
	for _frame in range(8):
		await physics_frame
	if not world.expanded_map or not _check_routes(world):
		return
	print("DAILY LIVING ROUTE PASS: base and expanded home-to-rest/meadow routes avoid the battle clearing; visible road clears blocking props; actor walked without teleport")
	quit(0)


func _check_routes(world) -> bool:
	var road := PackedVector2Array()
	for index in range(world.LINKS.size()):
		if world.LINKS[index][0] == "hamlet" and world.LINKS[index][1] == "rest":
			road = world.paths[index]
			break
	if road.is_empty():
		_fail("Home-to-rest link is missing")
		return false
	if road[0] != world.ZONE_INFO.hamlet.roadEntry or road[-1] != world.ZONE_INFO.rest.roadEntry:
		_fail("Home-to-rest road is missing")
		return false
	for index in range(road.size() - 1):
		for obstacle in world.blocking_props:
			if Geometry2D.get_closest_point_to_segment(obstacle, road[index], road[index + 1]).distance_to(obstacle) < 64.0:
				_fail("Blocking prop overlaps the living road")
				return false
	for origin in (["hamlet", "outer_living"] if world.expanded_map else ["hamlet"]):
		for destination in ["rest", "meadow"]:
			var route: PackedVector2Array = world.path_graph.get_point_path(world.zone_ids[origin], world.zone_ids[destination])
			if route.is_empty() or route[-1] != world.ZONE_INFO[destination].roadEntry or route.has(world.ZONE_INFO.battle.roadEntry):
				_fail("Daily route crosses the battle center: " + origin + " to " + destination)
				return false
			for point in route:
				if world.ZONE_INFO.battle.bounds.has_point(point):
					_fail("Daily route crosses the battle clearing: " + origin + " to " + destination)
					return false
	var hunting: PackedVector2Array = world.path_graph.get_point_path(world.zone_ids.hamlet, world.zone_ids.battle)
	if hunting.is_empty() or hunting[-1] != world.ZONE_INFO.battle.roadEntry:
		_fail("Hunting destination became unreachable")
		return false
	var painted: Array[PackedVector2Array] = world.world_builder.visible_paths()
	for pair in [["hamlet", "battle"], ["study", "exam"], ["forest", "study"]]:
		var trip: PackedVector2Array = world.path_graph.get_point_path(world.zone_ids[pair[0]], world.zone_ids[pair[1]])
		for waypoint in trip:
			var on_road := false
			for path in painted:
				if path.has(waypoint):
					on_road = true
					break
			if not on_road:
				_fail("A regular trip used an unpainted shortcut: %s to %s" % pair)
				return false
	return true


func _fail(message: String) -> void:
	push_error("DAILY LIVING ROUTE FAIL: " + message)
	quit(1)
