extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(5):
		await physics_frame
	for expanded in [false, true]:
		if expanded:
			world.map_switcher.set_map_comparison(true)
			for frame in range(5):
				await physics_frame
		for zone in world.zone_ids:
			var actual: Vector2 = world.path_graph.get_point_position(world.zone_ids[zone])
			if zone != "outer_living" and actual != world.ZONE_INFO[zone].roadEntry:
				push_error("Wrong graph road entry: " + zone)
				quit(1)
				return
		for index in range(world.LINKS.size()):
			var link: Array = world.LINKS[index]
			var path: PackedVector2Array = world.paths[index]
			if path[0] != world.path_graph.get_point_position(world.world_builder.link_point_id(link[0])) or path[-1] != world.path_graph.get_point_position(world.world_builder.link_point_id(link[1])):
				push_error("Painted path and graph disagree: %s" % [link])
				quit(1)
				return
			if not world.world_builder.VISIBLE_LINKS.has("%s>%s" % [link[0], link[1]]):
				continue
			for rect: Rect2 in world.get_node("DistrictScenery").solid_rects:
				var bounds := rect.grow(32.0)
				var corners := [bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)]
				for step in range(path.size() - 1):
					var a: Vector2 = path[step]
					var b: Vector2 = path[step + 1]
					var intersects := bounds.has_point(a) or bounds.has_point(b)
					for side in range(4):
						intersects = intersects or Geometry2D.segment_intersects_segment(a, b, corners[side], corners[(side + 1) % 4]) != null
					if intersects:
						push_error("Road crosses scenery obstacle: %s" % [link])
						quit(1)
						return
	print("ROAD DISTRICT ENTRIES PASS: graph and painted paths agree, base and expanded visible roads clear scenery solids")
	quit()
