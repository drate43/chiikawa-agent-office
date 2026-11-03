extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(5): await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	for controller in world.controllers:
		controller.clear_assignment()
		controller.set_process(false)
	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded)
		var paths: Array = world.world_builder.visible_paths()
		for i in range(paths.size()):
			for j in range(i):
				for a in range(paths[i].size() - 1):
					for b in range(paths[j].size() - 1):
						var point = Geometry2D.segment_intersects_segment(paths[i][a], paths[i][a + 1], paths[j][b], paths[j][b + 1])
						if point == null: continue
						# Painted road points are graph points, so a crossing is a junction when both roads have a point there
						# (shared ends, or a fork that starts on another road's lane point).
						var shared: bool = Array(paths[i]).any(func(p: Vector2) -> bool: return p.distance_to(point) < 1.0) and Array(paths[j]).any(func(p: Vector2) -> bool: return p.distance_to(point) < 1.0)
						if not shared:
							return _fail("Painted crossing without a graph junction: " + str(point))
	world.map_switcher.apply_map_comparison(false)
	world.day_night.set_phase(world.day_night.NIGHT_PHASE)
	var scenery = world.get_node("DistrictScenery")
	var road = world.get_node("VillageArt")
	if scenery.self_modulate != road.self_modulate or scenery.booth_layer.self_modulate != road.self_modulate:
		return _fail("Night tint differs between the continuous ground, road and booths")
	world.day_night.set_phase(world.day_night.DAY_PHASE)
	var actor = world.agents[0]
	world.cast.stop_waiting_roam(0)
	actor.controlled = false
	actor.position = world.ZONE_INFO.meadow.roadEntry
	var failures: Array = []
	actor.navigation_failed.connect(func(): failures.append(true))
	var origin := "meadow"
	for destination in ["forest", "study", "central", "meadow", "central", "study", "forest", "meadow", "hamlet", "battle", "hamlet"]:
		var route: PackedVector2Array = world.path_graph.get_point_path(world.zone_ids[origin], world.zone_ids[destination])
		actor.assign_task("idle", route)
		for frame in range(2200):
			await physics_frame
			if actor.route.is_empty(): break
		if not failures.is_empty() or not actor.route.is_empty() or actor.position.distance_to(world.ZONE_INFO[destination].roadEntry) > 20.0:
			return _fail("Junction trip failed: " + origin + " -> " + destination)
		print("JUNCTION TRIP PASS: ", origin, " -> ", destination, " repaths=", actor.repath_attempts)
		origin = destination
	print("ROAD JUNCTION INTEGRITY PASS: no false crossings base/expanded, matched night tint, eleven actual trips without navigation failure")
	quit(0)

func _fail(message: String) -> void:
	push_error("ROAD JUNCTION INTEGRITY FAIL: " + message)
	quit(1)
