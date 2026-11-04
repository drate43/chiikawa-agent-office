extends SceneTree

# Snapshot of the rebuilt layout; coordinates originate in world/village_layout.tres (docs/PAINTED_DISTRICTS_2026-10-29.md).
const ORIGINAL_ZONES := {"central": Vector2(883, 627), "meadow": Vector2(272, 632), "forest": Vector2(272, 185), "study": Vector2(786, 218), "exam": Vector2(1300, 180), "battle": Vector2(1557, 831), "rest": Vector2(340, 1002), "hamlet": Vector2(1038, 1007)}
const ORIGINAL_STATES := {"coding": "meadow", "researching": "forest_marron", "planning": "study", "testing": "exam", "debugging": "battle", "reviewing": "review", "waiting_approval": "central", "unknown": "rest", "idle": "rest", "completed": "central"}
var world


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(12):
		await physics_frame
	if world.WORLD_SIZE != Vector2i(2048, 1152) or world.WORLD_SIZE.x % world.TILE_SIZE != 0 or world.ground.get_used_cells().size() != 2304:
		_fail("World size or tile coverage changed")
		return
	if world.STATE_ZONES != ORIGINAL_STATES or world.ZONES.size() != 12 or world.LINKS.size() != 15 or world.interactions.size() != 10:
		_fail("Existing activities or work zones changed")
		return
	for zone in ORIGINAL_ZONES:
		if world.ZONES[zone] != ORIGINAL_ZONES[zone]:
			_fail("Original zone moved: " + zone)
			return
	var trail: Vector2 = world.ZONES["east_trail"]
	var bounds := Rect2(Vector2.ZERO, Vector2(world.WORLD_SIZE))
	var details: Dictionary = world.ZONE_INFO["east_trail"]
	if not bounds.encloses(details.bounds) or not details.bounds.has_point(trail) or details.interactionSlots != 0 or not details.supportedActivities.is_empty() or world.interactions.has("east_trail") or world.ZONE_OBJECTS.has("east_trail"):
		_fail("Scenic zone bounds or non-work contract is invalid")
		return
	# Every rebuilt district is entered where its road meets the edge (entryPoints == roadEntry, outside bounds).
	for point in details.entryPoints:
		if point != details.roadEntry:
			_fail("Trail entry is outside zone bounds")
			return
	if world.camera.limit_right != world.WORLD_SIZE.x or world.camera.limit_bottom != world.WORLD_SIZE.y or not world.minimap.map_rect().has_point(world.minimap.world_to_map(trail)):
		_fail("Camera or minimap excludes eastern trail")
		return
	var road_index := -1
	for index in range(world.LINKS.size()):
		if world.LINKS[index][0] in ["hamlet", "east_trail"] and world.LINKS[index][1] in ["hamlet", "east_trail"]:
			road_index = index
			break
	if road_index == -1:
		_fail("Visible organic hamlet connection is missing")
		return
	var road: PackedVector2Array = world.paths[road_index]
	if world.LINKS[road_index][0] == "east_trail":
		road.reverse() # The rebuilt layout lists this lane east_trail -> hamlet.
	if road[0] != world.ZONE_INFO.hamlet.roadEntry or road[-1] != world.ZONE_INFO.east_trail.roadEntry or road.size() < 3:
		_fail("Visible organic hamlet connection is missing")
		return
	var map_id: RID = world.navigation_region.get_navigation_map()
	NavigationServer2D.map_force_update(map_id)
	for destination in [trail, details.entryPoints[0], world.ZONES["hamlet"]]:
		var origin: Vector2 = trail if destination == world.ZONES["hamlet"] else world.ZONES["hamlet"]
		var route := NavigationServer2D.map_get_path(map_id, origin, destination, true)
		if route.is_empty() or route[-1].distance_to(destination) > 2.0:
			_fail("Navigation does not reach trail/entry/home")
			return
	for index in range(road.size() - 1):
		for obstacle in world.blocking_props:
			if Geometry2D.get_closest_point_to_segment(obstacle, road[index], road[index + 1]).distance_to(obstacle) < 64.0:
				_fail("Blocking prop overlaps scenic road")
				return
	for obstacle in world.blocking_props:
		if obstacle.distance_to(trail) < 140.0:
			_fail("Blocking prop overlaps scenic clearing")
			return
	var actor = world.agents[0]
	world.controllers[0].clear_assignment()
	world.controllers[0].set_physics_process(false)
	# One initial fixture placement; both trips below use real physics movement.
	actor.global_position = world.ZONES["hamlet"]
	actor.controlled = true
	for point in road:
		if not await _walk_to(actor, point):
			return
	for direction in actor.DIRECTIONS:
		var angle: float = actor.DIRECTIONS.find(direction) * PI / 4.0
		var input := Vector2(cos(angle), sin(angle)).snapped(Vector2(0.001, 0.001))
		_set_input(input)
		for _frame in range(8):
			await physics_frame
		if actor.facing != direction or actor.velocity.length() > actor.move_speed + 1.0 or actor.sprite.animation != StringName("walk_" + direction):
			_fail("Eight-direction facing, animation or normalized speed changed: " + direction)
			return
	_set_input(Vector2.ZERO)
	await physics_frame
	world.camera.position = trail
	world.camera.zoom = Vector2.ONE
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	var trail_view := InputEventKey.new()
	trail_view.keycode = KEY_H
	trail_view.pressed = true
	world._unhandled_input(trail_view)
	await process_frame
	if not _capture("trail"):
		return
	world._unhandled_input(trail_view)
	actor.controlled = false
	var return_route: PackedVector2Array = world.path_graph.get_point_path(world.zone_ids["east_trail"], world.zone_ids["hamlet"])
	return_route.append(world.ZONES.hamlet)
	actor.assign_task("idle", return_route)
	for _frame in range(1200):
		var previous: Vector2 = actor.global_position
		await physics_frame
		if actor.global_position.distance_to(previous) > actor.move_speed / 60.0 + 2.0:
			_fail("Navigation return teleported")
			return
		if actor.route.is_empty():
			break
	if actor.global_position.distance_to(world.ZONES["hamlet"]) > 18.0 or not actor.route.is_empty():
		_fail("Navigation actor did not walk home")
		return
	var key := InputEventKey.new()
	key.keycode = KEY_H
	key.pressed = true
	world._unhandled_input(key)
	if not world.village_view_mode or world.monitor_panel.visible:
		_fail("H village overview did not hide panels")
		return
	var drag := InputEventMouseButton.new()
	drag.button_index = MOUSE_BUTTON_MIDDLE
	drag.pressed = true
	world._unhandled_input(drag)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(-600, 0)
	var before: Vector2 = world.camera.position
	world._unhandled_input(motion)
	if world.camera.position.x <= before.x:
		_fail("Camera drag cannot pan east in village view")
		return
	drag.pressed = false
	world._unhandled_input(drag)
	world.camera.zoom = Vector2.ONE * 0.48
	world.camera.position = Vector2(world.WORLD_SIZE) * 0.5
	world.camera.reset_smoothing()
	await process_frame
	if not _capture("overview"):
		return
	print("EAST TRAIL PASS: 2048x1152, village zones/activity mapping, scenic bounds/entry/zero work, road clearance, keyboard outward/navigation return without teleport, eight directions, camera/H/minimap")
	quit(0)


func _walk_to(actor, target: Vector2) -> bool:
	for _frame in range(240):
		var offset: Vector2 = target - actor.global_position
		if offset.length() < 5.0:
			_set_input(Vector2.ZERO)
			return true
		_set_input(offset.normalized())
		var previous: Vector2 = actor.global_position
		await physics_frame
		if not Rect2(Vector2.ZERO, Vector2(world.WORLD_SIZE)).has_point(actor.global_position) or actor.global_position.distance_to(previous) > actor.move_speed / 60.0 + 2.0:
			_fail("Manual traversal left bounds or teleported")
			return false
	_fail("Keyboard actor could not reach road point: " + str(target))
	return false


func _set_input(direction: Vector2) -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	if direction.x < -0.001:
		Input.action_press("move_left", -direction.x)
	elif direction.x > 0.001:
		Input.action_press("move_right", direction.x)
	if direction.y < -0.001:
		Input.action_press("move_up", -direction.y)
	elif direction.y > 0.001:
		Input.action_press("move_down", direction.y)


func _capture(label: String) -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	RenderingServer.force_draw()
	var path := "/private/tmp/chiikawa-east-trail-" + label + "-1280x720.png"
	if root.get_texture().get_image().save_png(path) != OK:
		_fail("GUI screenshot failed: " + path)
		return false
	print("EAST TRAIL screenshot: " + path)
	return true


func _fail(message: String) -> void:
	_set_input(Vector2.ZERO)
	push_error("EAST TRAIL FAIL: " + message)
	quit(1)
