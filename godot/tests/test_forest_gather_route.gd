extends SceneTree

const ForestWorkRules := preload("res://scripts/rules/forest_work_rules.gd")

# After a berry is picked the gatherer walks straight to its next bush; it must not go back out to the forest
# entrance graph node first (cast_director.start_walk_to_point, forest branch).


func _next_gather(controller) -> void:
	while ForestWorkRules.kind(hash([controller._character_id(), controller.agent_index, controller.gathering_visits + 1, "forest"]) & 0x7fffffff) != "gather":
		controller.gathering_visits += 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(5):
		await physics_frame
	var controller = world.controllers[0]
	var actor = world.agents[0]
	controller.clear_assignment()
	_next_gather(controller)
	world.cast.assign_agent_state(0, "researching")
	actor.global_position = controller.action_point.action_position
	actor._arrive()
	controller._process(0.4)
	_next_gather(controller)
	await create_timer(1.1).timeout
	world.cast.on_interaction_cycle(controller.action_point.interaction_id)
	for _frame in range(20):
		await physics_frame
	var bounds: Rect2 = world.ZONE_INFO["forest"]["bounds"]
	var failures: Array[String] = []
	if controller.action_point == null or controller.behavior_state != "Navigating":
		failures.append("no next bush was chosen (state %s)" % controller.behavior_state)
	elif actor.route.size() != 1 or not bounds.has_point(actor.route[0]):
		failures.append("route to the next bush leaves the forest: %s" % [actor.route])
	if failures.is_empty():
		print("FOREST GATHER ROUTE PASS")
		quit(0)
	else:
		push_error("FOREST GATHER ROUTE FAIL: " + "; ".join(failures))
		quit(1)
