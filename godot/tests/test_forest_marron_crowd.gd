extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://forest_crowd_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(5):
		await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	for index in range(world.agents.size()):
		world.controllers[index].clear_assignment()
		world.controllers[index].set_process(false)
		world.agents[index].set_physics_process(index < 6)
		if index >= 6:
			world.agents[index].global_position = Vector2(1000, 1100)
	for expanded in [false, true]:
		if expanded:
			world.map_switcher.apply_map_comparison(true, false)
			for _frame in range(5):
				await physics_frame
		var slots: Array = world.ZONE_INFO.forest_marron.interactionPositions
		var nav_map: RID = world.navigation_region.get_navigation_map()
		NavigationServer2D.map_force_update(nav_map)
		for index in range(6):
			var actor = world.agents[index]
			world.controllers[index].clear_assignment()
			actor.global_position = slots[5 - index]
			actor.velocity = Vector2.ZERO
		for _frame in range(2):
			await physics_frame
		var starts := []
		for index in range(6):
			starts.append(world.agents[index].global_position)
		var points := []
		var targets := []
		for index in range(6):
			world.cast.assign_agent_state(index, "researching")
			var point = world.controllers[index].action_point
			if point == null or point.reserved_by != index or points.has(point):
				_fail("map=%s reservation index=%d" % [expanded, index])
				return
			points.append(point)
			targets.append(point.action_position)
		# The procedural patch extends 34px horizontally and 15px upward from its origin.
		# Check its occupied rectangle against every other reserved actor's collision circle.
		for index in range(6):
			var prop_rect := Rect2(points[index].global_position + Vector2(-34, -15), Vector2(68, 24))
			for other in range(6):
				if other == index:
					continue
				var nearest: Vector2 = targets[other].clamp(prop_rect.position, prop_rect.end)
				if nearest.distance_to(targets[other]) < 24.0:
					_fail("map=%s patch=%d overlaps actor slot=%d" % [expanded, index, other])
					return
		var minimum := INF
		var still := [0, 0, 0, 0, 0, 0]
		var last := []
		for index in range(6):
			last.append(world.agents[index].global_position)
		var longest_still := 0
		var arrival_positions := {}
		var arrival_drift := 0.0
		for frame in range(1800):
			await physics_frame
			for index in range(6):
				var actor = world.agents[index]
				if actor.route.is_empty() and actor.global_position.distance_to(targets[index]) <= 20.0:
					if not arrival_positions.has(index):
						arrival_positions[index] = actor.global_position
					arrival_drift = maxf(arrival_drift, actor.global_position.distance_to(arrival_positions[index]))
				if not actor.route.is_empty() and actor.global_position.distance_to(last[index]) < 0.2:
					still[index] += 1
					longest_still = maxi(longest_still, still[index])
				else:
					still[index] = 0
				last[index] = actor.global_position
				for other in range(index + 1, 6):
					minimum = minf(minimum, actor.global_position.distance_to(world.agents[other].global_position))
		var unfinished := []
		for index in range(6):
			var actor = world.agents[index]
			if not actor.route.is_empty() or actor.global_position.distance_to(targets[index]) > 20.0:
				unfinished.append("%d pos=%s target=%s route=%d/%d" % [index, actor.global_position, targets[index], actor.route_index, actor.route.size()])
		var radius: float = world.agents[0].get_node("CollisionShape2D").shape.radius
		var metrics := "map=%s minimum=%.2f longest_still=%d drift=%.2f unfinished=%s" % [expanded, minimum, longest_still, arrival_drift, unfinished]
		if minimum < radius * 2.0 - 2.0 or not unfinished.is_empty() or longest_still >= 300 or arrival_drift > 2.0:
			_fail(metrics)
			return
		# Send all six back through the same area simultaneously.
		for index in range(6):
			world.controllers[index].clear_assignment()
			world.agents[index].assign_task("researching", PackedVector2Array([starts[index]]))
		var back_minimum := INF
		for frame in range(1800):
			await physics_frame
			for index in range(6):
				for other in range(index + 1, 6):
					back_minimum = minf(back_minimum, world.agents[index].global_position.distance_to(world.agents[other].global_position))
		var back_unfinished := []
		for index in range(6):
			var actor = world.agents[index]
			if not actor.route.is_empty() or actor.global_position.distance_to(starts[index]) > 20.0:
				back_unfinished.append(index)
		if back_minimum < radius * 2.0 - 2.0 or not back_unfinished.is_empty():
			_fail("map=%s return minimum=%.2f unfinished=%s" % [expanded, back_minimum, back_unfinished])
			return
		print("FOREST CROWD PASS: %s return_minimum=%.2f" % [metrics, back_minimum])
	quit(0)


func _fail(message: String) -> void:
	push_error("FOREST CROWD FAIL: " + message)
	quit(1)
