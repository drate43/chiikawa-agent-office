extends "res://tests/test_idle_armor_requests_world.gd"

const Field := preload("res://scripts/idle_game/idle_field_breeze.gd")


func _run() -> void:
	var world := _spawn()
	var layers := world.get_children().filter(func(child: Node) -> bool: return child is Field)
	_check(layers.size() == 1, "exactly one scenery layer")
	if not layers.is_empty():
		var field: Field = layers.front()
		_check(world.resident_nodes.all(func(actor): return actor.is_greater_than(field)), "walkers should draw over scenery")
		_check(field.is_visible_in_tree() and field.is_processing(), "field animation enabled")
		for foot: Vector2 in Field.ROOTS:
			var clearance := _clearance(world.path_graph, foot)
			print("Field at ", foot, " nearest road ", clearance)
			_check(clearance > 48, "keep the full silhouette clear of walking routes")
		_check(not field.has_method("label_obstacles") and field.get_child_count() == 0,
			"grass has no wandering actors and cannot displace a name")
		_check(Field.ROOTS.size() == Field.Ground.GRASSES.size(), "one tuft for each anchor")
		world.environment_elapsed_offset = 425.0 - world.game_seconds
		for mode in ["base", "east"]:
			_check(world.set_map_mode(mode), "open the " + mode + " map")
			_check(not field._at_dusk(), "no ripple on the " + mode + " map")
		_check(world.set_map_mode("full"), "open the river map")
		_check(field._at_dusk(), "water glints in the evening")
		var water := preload("res://scripts/idle_game/idle_open_ground.gd").water
		_check(water.has(Field.CREEK), "the ripple sits in the creek")
		_check(_clearance(world.path_graph, Field.CREEK) > 60, "keep river routes clear")
		field.set_process(false)
		for t in [0.0, 0.9, 1.8, 2.7, 3.6, 7.2]:
			field.elapsed = t
			field.queue_redraw()
			await process_frame
		for seconds in [70, 280, 650]:
			world.environment_elapsed_offset = seconds - world.game_seconds
			_check(not field._at_dusk(), "the ripple fades outside evening")
	_dispose(world)
	print("FIELD CREATURES ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)


func _clearance(graph: AStar2D, foot: Vector2) -> float:
	var distance := INF
	for start in graph.get_point_ids():
		for end in graph.get_point_connections(start):
			var nearest := Geometry2D.get_closest_point_to_segment(foot,
				graph.get_point_position(start), graph.get_point_position(end))
			distance = minf(distance, foot.distance_to(nearest))
	return distance
