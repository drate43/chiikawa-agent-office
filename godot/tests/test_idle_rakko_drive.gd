extends "res://tests/test_idle_resident_road_encounters.gd"


class Choices extends "res://scripts/idle_game/idle_local_qwen.gd":
	var question := ""

	func enabled_by_launcher() -> bool:
		return true

	func submit(id: String, context: Array, actions: Array[String], partner: String, prompt: String) -> void:
		submitted += 1
		question = prompt
		_inflight = {"id": id, "seq": submitted, "context": context, "actions": actions,
			"partner": partner, "sent": Time.get_ticks_msec()}
		_offers[id] = submitted

	func choose(mode: String) -> void:
		_receive({"seq": submitted, "index": _inflight.get("actions", []).find(mode)})


func _run() -> void:
	OS.set_environment("CHIIKAWA_RESIDENT_QWEN", "0")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	await _forest_trip()
	await _return_and_interrupt()
	_rejections()
	_qwen_trips()
	_qwen_rejections()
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


func _qwen_trips() -> void:
	var world := _road()
	var graph: AStar2D = world.path_graph
	var drive: RefCounted = world.rakko_drive
	var ai := Choices.new()
	world.resident_qwen = ai
	world.settings.resident_qwen = true
	ai.ready = true
	ai.skip("rakko")
	var from := graph.get_point_position(14)
	var path := graph.get_point_path(15, 1003)
	var index := _place(world, "rakko", from, path, "east_walk")
	var actor: Node2D = world.resident_nodes[index]
	var state: Dictionary = world.resident_states[index]
	state.session = "PRIVATE_INPUT"
	state.recent = ["work", "PRIVATE_ACTION"]
	ai._inflight = {"id": "pass/kani"}
	drive.tick(world, DT)
	_check(ai.submitted == 0 and ai._inflight.get("id") == "pass/kani" and not is_instance_valid(drive.car),
		"another resident's request stays in flight without automatic parking")
	ai._inflight.clear()
	drive.tick(world, DT)
	for frame in 4:
		_tick(world, index, DT)
		drive.tick(world, DT)
	_check(ai._inflight.get("id") == "drive/rakko" and ai._inflight.get("actions") == ["drive", "walk"]
		and ai.submitted == 1 and ai._offers.has("rakko"), "one independent question on a safe approach")
	_check(ai.question.contains(drive.Rakko.DRIVE_STYLE) and ai.question.contains("walk east")
		and ai.question.contains("clear") and ai.question.contains("Hunger") and ai.question.contains("Fatigue")
		and ai.question.contains("Nearby residents: 0") and ai.question.contains("take a job")
		and ai.question.contains("px remaining") and not ai.question.contains("PRIVATE"),
		"only game facts and Rakko's guidance enter the driving prompt")
	_check(actor.position != from and not is_instance_valid(drive.car), "walk toward the pickup while the model thinks")
	ai.choose("walk")
	for frame in 200:
		_tick(world, index, 0.05)
		drive.tick(world, 0.05)
		if state.phase != "travel":
			break
	_check(not is_instance_valid(drive.car) and ai.submitted == 1 and ai.drive_accepted == 1 and ai.accepted == 1
		and actor.position.distance_to(path[-1]) <= 1.0, "walk reaches the original destination without another offer")
	state.visits += 1
	_place(world, "rakko", from, path, "east_walk")
	drive.tick(world, DT)
	_check(ai.question.contains("Last travel choice: walk"), "next trip remembers walking")
	ai.choose("drive")
	drive.tick(world, DT)
	_check(is_instance_valid(drive.car) and not drive.car.occupied and ai.drive_accepted == 1,
		"drive parks a car and does not count an unoccupied seat")
	var ridden := false
	for frame in 200:
		_tick(world, index, 0.05)
		drive.tick(world, 0.05)
		ridden = ridden or (is_instance_valid(drive.car) and drive.car.occupied and actor.sprite.self_modulate.a == 0.0)
		if state.phase != "travel":
			break
	_check(ridden and ai.submitted == 2 and ai.drive_accepted == 2 and ai.accepted == 2
		and actor.position.distance_to(path[-1]) <= 1.0 and actor.sprite.self_modulate.a == 1.0,
		"one real ride, then walk to the same destination")
	_dispose(world)


func _qwen_rejections() -> void:
	var world := _road()
	var graph: AStar2D = world.path_graph
	var drive: RefCounted = world.rakko_drive
	var ai := Choices.new()
	world.resident_qwen = ai
	world.settings.resident_qwen = true
	var path := graph.get_point_path(15, 1003)
	var peer: Node2D = world.resident_nodes.front()
	for reason: String in ["blocked", "pickup", "reroute", "weather", "live", "expired", "missed", "unready"]:
		var index := _place(world, "rakko", graph.get_point_position(14), path, "east_walk")
		var state: Dictionary = world.resident_states[index]
		state.visits += 1
		ai.ready = reason != "unready"
		var before := ai.submitted
		drive.tick(world, DT)
		match reason:
			"blocked", "pickup":
				peer.position = graph.get_point_position(1001 if reason == "blocked" else 15)
				peer.show()
			"reroute":
				state.route = path.duplicate()
				state.route[-1] += Vector2(1, 0)
			"weather":
				OS.set_environment("CHIIKAWA_WEATHER", "rain")
			"live":
				world.live_requests[index] = {"key": "PRIVATE_SESSION"}
			"expired":
				ai._inflight.sent = Time.get_ticks_msec() - ai.RESPONSE_MS - 1
			"missed":
				for frame in 60:
					_tick(world, index, 0.05)
					drive.tick(world, 0.05)
					if state.route_index > 0:
						break
				_check(state.route_index > 0, "missed pickup never freezes walking")
		if ai.ready:
			ai.choose("drive")
		drive.tick(world, DT)
		peer.hide()
		world.live_requests.clear()
		OS.set_environment("CHIIKAWA_WEATHER", "clear")
		for frame in 120:
			_tick(world, index, 0.05)
			drive.tick(world, 0.05)
			if state.phase != "travel":
				break
		_check(not is_instance_valid(drive.car) and ai.drive_accepted == 0 and ai.submitted == before + int(ai.ready)
			and not ai._offers.has("drive/rakko") and state.route_index > 0, reason + " cannot force or repeat a ride")
	ai.ready = true
	var interrupted := _place(world, "rakko", graph.get_point_position(14), path, "east_walk")
	world.resident_states[interrupted].visits += 1
	drive.tick(world, DT)
	ai.choose("drive")
	drive.tick(world, DT)
	world.live_requests[interrupted] = {}
	drive.tick(world, DT)
	world.live_requests.clear()
	_check(is_instance_valid(drive.car) and not drive.car.visible and ai.drive_accepted == 0,
		"a live interruption after parking cancels the ride before it counts")
	drive.tick(world, 25.0)
	world.settings.resident_qwen = false
	var next := _place(world, "rakko", graph.get_point_position(14), path, "east_walk")
	world.resident_states[next].visits += 1
	drive.tick(world, DT)
	_check(is_instance_valid(drive.car) and drive.car.visible and not ai.has_reply("drive/rakko"),
		"disabled switch keeps rule-based parking")
	_dispose(world)
