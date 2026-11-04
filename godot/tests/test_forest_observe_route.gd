extends SceneTree

const ForestWorkRules := preload("res://scripts/rules/forest_work_rules.gd")


func _initialize() -> void:
	call_deferred("_run")


func _next_kind(controller, kind: String) -> void:
	while ForestWorkRules.kind(hash([controller._character_id(), controller.agent_index, controller.gathering_visits + 1, "forest"]) & 0x7fffffff) != kind:
		controller.gathering_visits += 1


func _arrive_at(world, actor, controller, kind: String) -> bool:
	_next_kind(controller, kind)
	world.cast.assign_agent_state(0, "researching")
	var zone := "forest_observe" if kind == "observe" else "forest"
	if controller.action_point == null or controller.zone_name != zone:
		return _fail("%s did not choose its own work zone" % kind)
	var point = controller.action_point
	var route: PackedVector2Array = actor.route.duplicate()
	if route.is_empty() or route[-1].distance_to(point.action_position) > 0.1:
		return _fail("%s route did not end at its reserved work point" % kind)
	for _frame in range(1200):
		await physics_frame
		if controller.behavior_state == "Working" and actor.global_position.distance_to(point.action_position) < 20.0:
			return true
	return _fail("%s did not reach its work point through the actual route" % kind)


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
	world.set_process(false)
	for index in range(1, world.agents.size()):
		world.controllers[index].clear_assignment()
		world.controllers[index].set_process(false)
		world.agents[index].set_physics_process(false)
		world.agents[index].global_position = Vector2(1000, 1100)
	var actor = world.agents[0]
	var controller = world.controllers[0]
	for expanded in [false, true]:
		if expanded:
			world.map_switcher.apply_map_comparison(true, false)
			for _frame in range(5):
				await physics_frame
		controller.clear_assignment()
		actor.global_position = world.ZONE_INFO.forest.roadEntry
		if not await _arrive_at(world, actor, controller, "observe"):
			return
		controller.clear_assignment()
		if not await _arrive_at(world, actor, controller, "gather"):
			return
	print("FOREST OBSERVE ROUTE PASS: base and expanded actors walked from forest to the separate clearing and back")
	quit(0)


func _fail(message: String) -> bool:
	push_error("FOREST OBSERVE ROUTE FAIL: " + message)
	quit(1)
	return false
