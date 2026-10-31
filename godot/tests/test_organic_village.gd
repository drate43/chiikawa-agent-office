extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for frame in range(12):
		await physics_frame
	if world.agents.size() != world.CHARACTER_CAST.size() or world.ZONES.size() != world.LAYOUT.zones.size():
		_fail("Initial agents or stable zones missing")
		return
	for zone_id in world.ZONES:
		var details: Dictionary = world.ZONE_INFO[zone_id]
		if not details.has("entryPoints") or not details.has("supportedActivities") or not details.has("environmentProps"):
			_fail("Incomplete zone resource: " + zone_id)
			return
		if zone_id in ["east_trail", "riverside"]:
			if world.interactions.has(zone_id) or details["interactionSlots"] != 0 or not details["supportedActivities"].is_empty():
				_fail("Scenic trail acquired work interactions")
				return
			continue
		for slot in world.interactions[zone_id]:
			# Task82: the cooperative partner stands beside the existing first monster, not on the zone grid.
			if slot.interaction_id == "battle_partner":
				var monster = world.interactions["battle"][0]
				if slot.hunting_target != monster or not details.bounds.has_point(slot.action_position) or slot.action_position.distance_to(monster.action_position) < 100.0:
					_fail("Cooperative hunting partner is not attached to the first monster")
					return
				continue
			if not details["bounds"].has_point(slot.action_position):
				_fail("Work slot outside zone bounds: " + slot.interaction_id)
				return
	var map_id: RID = world.navigation_region.get_navigation_map()
	NavigationServer2D.map_force_update(map_id)
	for obstacle in world.blocking_props:
		if NavigationServer2D.map_get_closest_point(map_id, obstacle).distance_to(obstacle) < 48.0:
			_fail("Solid prop has no navigation clearance: %s" % obstacle)
			return
	var positions: Array = world.ZONES.values()
	for zone_id in world.interactions:
		for slot in world.interactions[zone_id]:
			var slot_path: PackedVector2Array = NavigationServer2D.map_get_path(map_id, world.ZONES["central"], slot.action_position, true)
			if slot_path.is_empty() or slot_path[-1].distance_to(slot.action_position) > 16.0:
				_fail("Unreachable interaction slot: " + slot.interaction_id)
				return
	for from in positions:
		for to in positions:
			if from == to:
				continue
			var path: PackedVector2Array = NavigationServer2D.map_get_path(map_id, from, to, true)
			if path.is_empty() or path[-1].distance_to(to) > 16.0:
				_fail("Disconnected navigation: %s -> %s" % [from, to])
				return
			for index in range(path.size() - 1):
				for obstacle in world.blocking_props:
					if _segment_distance(obstacle, path[index], path[index + 1]) < 59.0:
						_fail("Navigation crosses a solid prop at %s" % obstacle)
						return
	for index in range(3):
		world.cast.assign_agent_state(index, ["coding", "testing", "debugging"][index])
		if world.controllers[index].action_point == null:
			_fail("Missing activity point")
			return
		var target: Vector2 = world.controllers[index].action_point.action_position
		var path: PackedVector2Array = NavigationServer2D.map_get_path(map_id, world.agents[index].position, target, true)
		if path.is_empty() or path[-1].distance_to(target) > 16.0:
			_fail("Unreachable activity point: %s" % target)
			return
	var old_zoom: float = world.camera.zoom.x
	var zoom_event := InputEventMouseButton.new()
	zoom_event.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom_event.pressed = true
	world._unhandled_input(zoom_event)
	if world.camera.zoom.x <= old_zoom:
		_fail("Mouse zoom did not update")
		return
	var start: Vector2 = world.camera.position
	var drag_event := InputEventMouseButton.new()
	drag_event.button_index = MOUSE_BUTTON_MIDDLE
	drag_event.pressed = true
	world._unhandled_input(drag_event)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(50, 20)
	world._unhandled_input(motion)
	if world.camera.position.distance_to(start) < 10.0:
		_fail("Camera pan did not move")
		return
	world.controllers[0].dwell_remaining = 0.0
	world.cast.assign_agent_state(0, "completed")
	world.agents[0].move_speed = 0.0
	var recovery_timeout := create_timer(22.0)
	while recovery_timeout.time_left > 0.0 and (not world.agents[0].route.is_empty() or world.controllers[0].action_point != null):
		await physics_frame
	if not world.agents[0].route.is_empty() or world.controllers[0].action_point != null:
		_fail("Unmoving agent kept a route or work reservation forever")
		return
	print("ORGANIC VILLAGE PASS: all zone paths, obstacle clearance, activities, camera pan/zoom, stuck recovery")
	quit(0)


func _segment_distance(point: Vector2, start: Vector2, finish: Vector2) -> float:
	var direction := finish - start
	var fraction := clampf((point - start).dot(direction) / maxf(direction.length_squared(), 1.0), 0.0, 1.0)
	return point.distance_to(start + direction * fraction)


func _fail(message: String) -> void:
	push_error("ORGANIC VILLAGE FAIL: " + message)
	quit(1)
