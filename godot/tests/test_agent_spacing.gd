extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(4):
		await physics_frame
	var world: Node2D = main.get_node("World")
	for index in range(3):
		world.cast.assign_agent_state(index, "coding")
	var minimum_distance := INF
	# Living weeds deplete after one pull, so record the first arrival instead of the final snapshot.
	var reached_slots := {}
	# The rebuilt village (village_layout.tres) puts the meadow slots ~900px of road from the plaza.
	for _frame in range(900):
		await physics_frame
		for index in range(3):
			var point = world.controllers[index].action_point
			if not reached_slots.has(index) and world.controllers[index].behavior_state == "Working" and world.agents[index].route.is_empty() and point != null:
				reached_slots[index] = point
		for left in range(3):
			for right in range(left + 1, 3):
				minimum_distance = minf(minimum_distance, world.agents[left].global_position.distance_to(world.agents[right].global_position))
	var radius: float = world.agents[0].get_node("CollisionShape2D").shape.radius
	if minimum_distance < radius * 2.0 - 2.0:
		_fail("Agents overlapped while moving to the same work zone")
		return
	for index in range(3):
		var agent = world.agents[index]
		if not reached_slots.has(index) or agent.task_state != "coding":
			_fail("An agent was blocked before reaching its work slot: %s at %s route_index=%d route_size=%d state=%s target=%s" % [agent.name, agent.position, agent.route_index, agent.route.size(), agent.task_state, agent.navigation_agent.target_position])
			return
		if reached_slots.values().count(reached_slots[index]) != 1:
			_fail("Agents shared a work slot: " + reached_slots[index].interaction_id)
			return
	print("AGENT SPACING PASS: three agents reached separate work slots; minimum distance=", minimum_distance)
	quit(0)


func _fail(message: String) -> void:
	push_error("AGENT SPACING FAIL: " + message)
	quit(1)
