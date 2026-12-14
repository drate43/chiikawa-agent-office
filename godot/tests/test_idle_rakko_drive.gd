extends "res://tests/test_idle_resident_road_encounters.gd"


func _run() -> void:
	await _forest_trip()
	await _return_and_interrupt()
	_rejections()
	print("RAKKO DRIVE: %d/%d" % [checks - failures, checks])
	quit(1 if failures else 0)


func _road() -> Node:
	var world := _world(["rakko"], Vector2(1305, 298))
	world.set_map_mode("full")
	world.get_node("UI").hide()
	for other in world.background_mobs + world.neighborhood_passers + world.gray_passers:
		other.hide()
	return world


func _forest_trip() -> void:
	var world := _road()
	var index: int = world.resident_states.find_custom(func(row: Dictionary): return row.id == "rakko")
	var actor: Node2D = world.resident_nodes[index]
	var drive: RefCounted = world.rakko_drive
	world._schedule_next_action(index, "forest_observe")
	var state: Dictionary = world.resident_states[index]
	var target: Vector2 = state.goal
	var parked := false
	var captured := false
	var seated := 0
	var max_speed := 0.0
	var aligned := true
	var rolling := true
	var path_progress := 0.0
	for frame in 400:
		var from := actor.position
		world.tick_game(0.05)
		if state.phase != "travel":
			break
		if not is_instance_valid(drive.car):
			continue
		if not drive.car.occupied:
			parked = parked or (seated == 0 and drive.car.visible and actor.sprite.self_modulate.a > 0.0)
			continue
		seated += 1
		if seated > 1:
			max_speed = maxf(max_speed, actor.position.distance_to(from) / 0.05)
			rolling = rolling and is_equal_approx(drive.car.distance - path_progress, actor.position.distance_to(from))
		path_progress = drive.car.distance
		aligned = aligned and drive.car.position == actor.position and actor.sprite.self_modulate.a == 0.0 and not drive.car.west
		if actor.position.x >= 1290 and not captured and DisplayServer.get_name() != "headless":
			captured = true
			await _capture(world, "rakko-east")
	_check(parked and seated > 40, "parked before boarding the east road on a forest outing")
	_check(aligned and rolling, "rider appears once and wheels follow travelled distance")
	_check(max_speed > 75.0 and max_speed < 80.0, "slow drive along the open road")
	_check(state.action == "forest_observe" and state.phase != "travel" and actor.position.distance_to(target) <= 1.0,
		"same destination after leaving the car")
	_check(is_equal_approx(actor.sprite.self_modulate.a, 1.0) and is_instance_valid(drive.car) and not drive.car.visible, "normal appearance after arrival")
	_dispose(world)


func _return_and_interrupt() -> void:
	var world := _road()
	var graph: AStar2D = world.path_graph
	var drive: RefCounted = world.rakko_drive
	var path := graph.get_point_path(1002, 15)
	var index := _place(world, "rakko", graph.get_point_position(1003), path, "east_walk")
	var actor: Node2D = world.resident_nodes[index]
	for i in 100:
		world.tick_game(0.05)
		if is_instance_valid(drive.car) and drive.car.occupied and actor.position.x < 1330:
			break
	_check(is_instance_valid(drive.car) and drive.car.occupied and drive.car.west, "westbound car")
	if DisplayServer.get_name() != "headless":
		await _capture(world, "rakko-west")
	world.live_requests[index] = {"key": "drive"}
	drive.tick(world, 0.05)
	_check(is_equal_approx(actor.sprite.self_modulate.a, 1.0) and is_instance_valid(drive.car) and not drive.car.visible,
		"pending live session releases the driver")
	world.live_requests.clear()
	_dispose(world)


func _rejections() -> void:
	var world := _road()
	var graph: AStar2D = world.path_graph
	var path := graph.get_point_path(15, 1002)
	var drive: RefCounted = world.rakko_drive
	var index := _place(world, "rakko", graph.get_point_position(14), path, "work")
	drive.tick(world, 0.05)
	_check(not is_instance_valid(drive.car), "no work ride")
	var state: Dictionary = world.resident_states[index]
	state.action = "east_walk"
	state.land_shortcuts = [1]
	drive.tick(world, 0.05)
	_check(not is_instance_valid(drive.car), "no meadow shortcuts")
	state.land_shortcuts = []
	var peer: Node2D = world.resident_nodes.front()
	peer.position = graph.get_point_position(1001)
	peer.show()
	drive.tick(world, 0.05)
	_check(not is_instance_valid(drive.car), "no boarding on occupied road")
	peer.hide()
	_place(world, "rakko", graph.get_point_position(34), graph.get_point_path(33, 30), "east_walk")
	drive.tick(world, 0.05)
	_check(not is_instance_valid(drive.car), "no narrow passage")
	_dispose(world)
