extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE MAP WORLD FAIL: " + message)


func _village(path: String) -> Node:
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	return village


func _run() -> void:
	var path := "/private/tmp/idle-map-world-%d.json" % OS.get_process_id()
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	var village := _village(path)
	var materials_before: int = village.materials
	_check(village.set_map_mode("east"), "player opens the connected east map")
	_check(village.map_bounds.size.x == 1800 and village.path_graph.has_point(1003)
		and village.camera_controller.bounds.size.x == 1800, "map, route graph and camera expand together")
	_check(village._choose_goal_id(0, "east_walk") in [1003, 1005], "east destination uses the connected path")
	village.resident_nodes[0].position = Vector2(1600, 350)
	_check(not village.set_map_mode("base") and village.map_mode == "east",
		"base return waits for a resident to leave the extended region")
	village._schedule_next_action(0, "home")
	var base_bounds := Rect2(0, 0, 1440, 1120)
	var inbound := false
	for step in range(160):
		village._tick_resident(0, 0.25)
		var state: Dictionary = village.resident_states[0]
		var route: PackedVector2Array = state.route
		var cursor := int(state.route_index)
		if state.phase != "travel" or not base_bounds.has_point(village.resident_nodes[0].position):
			continue
		var came_from_east := false
		for point in route.slice(0, cursor):
			came_from_east = came_from_east or not base_bounds.has_point(point)
		var can_continue_in_base := true
		for point in route.slice(cursor):
			can_continue_in_base = can_continue_in_base and base_bounds.has_point(point)
		if came_from_east and can_continue_in_base:
			inbound = true
			break
	_check(inbound, "actual east-to-home walk has passed an outside point and has only local points left")
	village._schedule_next_action(1, "east_walk")
	_check(not village.set_map_mode("base") and village.map_mode == "east",
		"base return still waits for an upcoming route outside the reduced map")
	village._schedule_next_action(1, "home")
	_check(village.set_map_mode("base") and village.map_bounds.size.x == 1440,
		"the completed outside segment no longer prevents safe map return")
	_check(village.set_map_mode("east"), "east choice is repeatable")
	_check(village.materials == materials_before, "map choice does not change virtual resources")
	village.queue_free()
	await process_frame
	var restored := _village(path)
	_check(restored.map_mode == "east" and restored.path_graph.has_point(1003),
		"east map choice survives restart")
	restored.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE MAP WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
