extends SceneTree

var arrived := {}
var navigation_failures: Array[int] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://task77_diagnostic_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.map_switcher.set_map_comparison("--expanded" in OS.get_cmdline_user_args())
	for _frame in range(5):
		await physics_frame
	for index in range(world.agents.size(), 10):
		world.cast.spawn_agent(index)
	for index in range(10):
		world.controllers[index].clear_assignment()
		world.agents[index].controlled = false
		world.agents[index].global_position = world.ZONES["central"] + Vector2(((index % 3) - 1) * 140, 36 + floori(float(index) / 3.0) * 96)
		world.agents[index].velocity = Vector2.ZERO
		world.cast.assign_agent_state(index, "coding")
	for index in range(10):
		world.agents[index].arrived.connect(func(_state: String): arrived[index] = true)
		world.agents[index].navigation_failed.connect(func(): navigation_failures.append(index))
	var start_positions: Array[Vector2] = []
	for actor in world.agents:
		start_positions.append(actor.global_position)
	var late_positions: Array[Vector2] = []
	for _frame in range(1800):
		await physics_frame
		if _frame == 1199:
			for actor in world.agents:
				late_positions.append(actor.global_position)
	var stuck := []
	var unfinished := []
	for index in range(10):
		var actor = world.agents[index]
		var controller = world.controllers[index]
		var waypoint: Vector2 = actor.route[actor.route_index] if actor.route_index < actor.route.size() else Vector2.INF
		var is_stuck: bool = controller.behavior_state == "Navigating" and not actor.route.is_empty() and actor.global_position.distance_to(late_positions[index]) < 3.0 and actor.global_position.distance_to(waypoint) > 12.0
		if not arrived.has(index) or actor.task_state != "coding" or is_stuck:
			var detail := "%d: start=%s position=%s last10s=%s state=%s task=%s route=%d/%d repaths=%d waypoint=%s point=%s" % [index, start_positions[index], actor.global_position, actor.global_position.distance_to(late_positions[index]), controller.behavior_state, actor.task_state, actor.route_index, actor.route.size(), actor.repath_attempts, waypoint, controller.action_point.interaction_id if controller.action_point != null else "none"]
			if not arrived.has(index) or actor.task_state != "coding":
				unfinished.append(detail)
			if is_stuck:
				stuck.append(detail)
	if not navigation_failures.is_empty():
		_fail("Navigation failed for agents: " + str(navigation_failures))
		return
	if stuck.size() >= 2:
		_fail("Navigation deadlock after 1800 physics frames: " + " | ".join(stuck))
		return
	if not unfinished.is_empty():
		_fail("Travel did not finish after 1800 physics frames: " + " | ".join(unfinished))
		return
	print("NAVIGATION DIAGNOSTIC PASS: ten agents arrived within 1800 physics frames; living-resource continuation allowed")
	quit(0)


func _fail(message: String) -> void:
	push_error("NAVIGATION DIAGNOSTIC FAIL: " + message)
	quit(1)
