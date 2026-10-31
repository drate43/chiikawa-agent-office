extends SceneTree

var first_arrivals := {}
var worked := {}
var navigation_failures: Array[int] = []
var invalid_arrivals: Array[String] = []
var initial_points := {}
var reserved_ids: Array[String] = []
var trace := OS.get_environment("NAVIGATION_TRACE") == "1"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://task77_fixture_%d.cfg" % OS.get_process_id()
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
		initial_points[index] = world.controllers[index].action_point
		var point = initial_points[index]
		if point == null or point.reserved_by != index or reserved_ids.has(point.interaction_id):
			_fail("Agent %d did not reserve a unique initial slot" % index)
			return
		reserved_ids.append(point.interaction_id)
		world.agents[index].arrived.connect(func(state: String): _record_arrival(world, index, state))
		world.agents[index].navigation_failed.connect(func(): navigation_failures.append(index))
	world.camera.position = Vector2(330, 660)
	world.camera.zoom = Vector2.ONE * 1.0
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	var minimum_distance := INF
	var radius: float = world.agents[0].get_node("CollisionShape2D").shape.radius
	for _frame in range(1800):
		await physics_frame
		for index in range(10):
			var point = world.controllers[index].action_point
			if point != null and point == initial_points[index] and point.animation_state == "working" and point.reserved_by == index:
				worked[index] = true
		if trace and (_frame % 300 == 0 or _frame == 1799):
			_dump(world, _frame)
		if _frame in [90, 449, 1799] and DisplayServer.get_name() != "headless":
			if root.size != Vector2i(900, 600) or DisplayServer.window_get_size() != Vector2i(900, 600):
				_fail("GUI and viewport must both be 900x600")
				return
			RenderingServer.force_draw()
			if root.get_texture().get_image().save_png("res://../docs/images/captures/ui/navigation/task77-%s-%04d.png" % [OS.get_environment("TASK77_CAPTURE_LABEL"), _frame]) != OK:
				push_error("NAVIGATION CONTACTS FAIL: GUI capture failed")
				quit(1)
				return
		for left in range(10):
			for right in range(left + 1, 10):
				minimum_distance = minf(minimum_distance, world.agents[left].global_position.distance_to(world.agents[right].global_position))
	for index in range(10):
		var actor = world.agents[index]
		var controller = world.controllers[index]
		# Living weeds deplete and regrow; arrival is an event, not the state at frame 1800.
		if not first_arrivals.has(index) or not worked.has(index) or actor.task_state != "coding" or controller.agent_activity != "coding":
			push_error("NAVIGATION CONTACTS FAIL: Agent %d missed its reserved work slot" % index)
			quit(1)
			return
	if not navigation_failures.is_empty() or not invalid_arrivals.is_empty():
		_fail("navigation failures=%s invalid arrivals=%s" % [navigation_failures, invalid_arrivals])
		return
	if minimum_distance < radius * 2.0 - 2.0:
		push_error("NAVIGATION CONTACTS FAIL: minimum center distance %s is below collision diameter %s" % [minimum_distance, radius * 2.0])
		quit(1)
		return
	print("NAVIGATION CONTACTS PASS: ten initial reserved slots reached and worked; minimum center distance=", minimum_distance, "; first arrivals=", first_arrivals)
	quit(0)


func _dump(world, frame: int) -> void:
	print("TRACE frame=", frame, " map=", world.expanded_map, " residents=", world.resident_manager.orca_residents.keys(), " scenario_remaining=", world.mock_demo.scenario_remaining)
	for index in range(10):
		var actor = world.agents[index]
		var c = world.controllers[index]
		print("TRACE actor=", index, " pos=", actor.position, " route=", actor.route, " ri=", actor.route_index, " yield=", actor.yield_target, " repath=", actor.repath_attempts, " task=", actor.task_state, " behavior=", c.behavior_state, " activity=", c.agent_activity, " waiting=", c.waiting_for_resource, " point=", c.action_point.interaction_id if c.action_point != null else "none", " events=", c.event_log)
	for point in world.interactions.meadow:
		print("TRACE slot=", point.interaction_id, " at=", point.action_position, " owner=", point.reserved_by, " state=", point.reservation_state, " animation=", point.animation_state, " regrow=", point.regrow_remaining, " cycles=", point.cycle_sequence)


func _record_arrival(world, index: int, state: String) -> void:
	var actor = world.agents[index]
	var point = world.controllers[index].action_point
	if point == null or point.reserved_by != index or actor.position.distance_to(point.action_position) > 12.0 or state != "coding":
		invalid_arrivals.append("agent=%d frame=%d" % [index, Engine.get_physics_frames()])
		return
	if not first_arrivals.has(index):
		if point != initial_points[index]:
			invalid_arrivals.append("agent=%d skipped initial slot" % index)
		first_arrivals[index] = {"frame": Engine.get_physics_frames(), "slot": point.interaction_id, "position": actor.position, "distance": actor.position.distance_to(point.action_position)}
	if trace:
		print("TRACE arrival frame=", Engine.get_physics_frames(), " agent=", index, " slot=", point.interaction_id, " owner=", point.reserved_by, " position=", actor.position)


func _fail(message: String) -> void:
	push_error("NAVIGATION CONTACTS FAIL: " + message)
	quit(1)
