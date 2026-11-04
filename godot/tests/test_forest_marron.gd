extends SceneTree

# Official episode 306 confirms gathering marron glace in a forest. The research mapping and work points are game design.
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
	if world.STATE_ZONES.researching != "forest_marron" or world.zone_ids.forest == world.zone_ids.forest_marron:
		_fail("Researching is not mapped to the separate forest branch")
		return
	for index in range(3):
		var controller = world.controllers[index]
		var actor = world.agents[index]
		controller.clear_assignment()
		controller.foraged_items = 0
		controller.set_process(false)
		actor.set_physics_process(false)
		world.cast.assign_agent_state(index, "researching")
		var point = controller.action_point
		if point == null or controller.zone_name != "forest_marron" or point.kind != "MarronPatch" or point.reserved_by != index:
			_fail("Researching did not reserve a marron gathering point")
			return
		actor.global_position = point.action_position
		actor._arrive()
		controller._process(0.4)
		if controller.behavior_state != "Working" or controller.forest_work != "marron" or not actor.gather_plan.is_empty():
			_fail("The marron visit did not start cleanly")
			return
		var previous: int = controller.completed_cycles
		point.cycle_sequence += 1
		world.cast.on_interaction_cycle(point.interaction_id)
		if controller.completed_cycles != previous + 1 or controller.foraged_items != 1:
			_fail("A marron cycle did not grant one carried food item")
			return
		controller.clear_assignment()
	print("FOREST MARRON PASS: three research visits use the separate branch and each carry one marron item")
	quit(0)


func _fail(message: String) -> void:
	push_error("FOREST MARRON FAIL: " + message)
	quit(1)
