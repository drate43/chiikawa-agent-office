extends SceneTree

# Research visits choose a gathering bush or a separate observation clearing before walking there.
# Both use the existing work cycle; only gathering yields a berry.
const ForestWorkRules := preload("res://scripts/rules/forest_work_rules.gd")


func _initialize() -> void:
	call_deferred("_run")


# Set the visit counter so the next research assignment draws the wanted destination from the real seed.
func _next_visit_kind(controller, kind: String) -> void:
	var visits := 0
	while ForestWorkRules.kind(hash([controller._character_id(), controller.agent_index, visits + 1, "forest"]) & 0x7fffffff) != kind:
		visits += 1
	controller.gathering_visits = visits


func _visit(world, index: int, kind: String) -> bool:
	var controller = world.controllers[index]
	var actor = world.agents[index]
	controller.clear_assignment()
	controller.foraged_items = 0
	_next_visit_kind(controller, kind)
	world.cast.assign_agent_state(index, "researching")
	var point = controller.action_point
	var zone := "forest_observe" if kind == "observe" else "forest"
	var point_kind := "ObservationPlant" if kind == "observe" else "GatheringBush"
	if point == null or point.kind != point_kind or controller.zone_name != zone or point.reserved_by != index:
		return _fail("%s visit did not reserve its own work point (zone %s)" % [kind, controller.zone_name])
	if world.zone_ids.forest == world.zone_ids.forest_observe or world.path_graph.get_id_path(world.zone_ids.forest, world.zone_ids.forest_observe).size() < 2:
		return _fail("forest and observation clearing are not separate connected destinations")
	actor.global_position = point.action_position
	actor._arrive()
	controller._process(0.4)
	if controller.forest_work != kind or actor.forest_observing != (kind == "observe") or controller.behavior_state != "Working":
		return _fail("%s visit started as %s (observing %s, state %s)" % [kind, controller.forest_work, actor.forest_observing, controller.behavior_state])
	if kind == "observe" and not actor.gather_plan.is_empty():
		return _fail("observe visit also planned a gathering gesture")
	for _frame in range(30):
		actor._physics_process(1.0 / 60.0)
	if kind == "observe" and (actor.observe_pose.is_empty() or not actor.gathering_effect_pose().is_empty()):
		return _fail("observe visit did not show the observe pose without a berry")
	if kind == "gather" and not actor.observe_pose.is_empty():
		return _fail("gather visit showed the observe pose")
	var cycles: int = controller.completed_cycles
	world.cast.on_interaction_cycle(point.interaction_id)
	point.cycle_sequence += 1 # a real completed cycle, as the work point's own timer would emit it
	world.cast.on_interaction_cycle(point.interaction_id)
	if controller.completed_cycles <= cycles:
		return _fail("%s visit did not complete a cycle" % kind)
	var expected := 0 if kind == "observe" else 1
	if controller.foraged_items != expected:
		return _fail("%s visit yielded %d berries, expected %d" % [kind, controller.foraged_items, expected])
	# Unbinding (event, social scene, walk home) ends observing at once.
	controller.clear_assignment()
	actor._physics_process(1.0 / 60.0)
	if actor.forest_observing or not actor.observe_pose.is_empty():
		return _fail("%s visit kept observing after the bush was released" % kind)
	return true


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
	for index in range(3):
		world.controllers[index].clear_assignment()
		world.controllers[index].set_process(false)
		world.agents[index].set_physics_process(false)
		world.agents[index].controlled = false
	for index in range(3):
		for kind in ["observe", "gather"]:
			if not _visit(world, index, kind):
				return
	print("FOREST OBSERVE PASS: research visits reach distinct connected work zones; only gathering yields a berry")
	quit(0)


func _fail(message: String) -> bool:
	push_error("FOREST OBSERVE FAIL: " + message)
	quit(1)
	return false
