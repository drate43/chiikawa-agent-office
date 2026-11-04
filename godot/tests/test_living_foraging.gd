extends SceneTree

const ForestWorkRules := preload("res://scripts/rules/forest_work_rules.gd")


func _next_gather(controller) -> void:
	while ForestWorkRules.kind(hash([controller._character_id(), controller.agent_index, controller.gathering_visits + 1, "forest"]) & 0x7fffffff) != "gather":
		controller.gathering_visits += 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	var world = main.get_node("World")
	for _frame in range(5):
		await physics_frame
	var actor = world.agents[0]
	var controller = world.controllers[0]
	controller.clear_assignment()
	var bush = world.interactions["forest"][0]
	if bush.position.y >= bush.action_position.y or bush.position.distance_to(bush.action_position) > 60.0:
		_fail("The low fruit tree is not placed beside its reachable forest stand")
		return
	if bush.regrow_seconds != bush.FORAGING_REGROW_SECONDS or bush.reservation_state != "available":
		_fail("First forest bush is not an available living resource")
		return
	_next_gather(controller)
	world.cast.assign_agent_state(0, "researching")
	if controller.action_point != bush or bush.reservation_state != "occupied" or bush.reserved_by != 0:
		_fail("Researching did not reserve the living bush")
		return
	if bush.reserve(1, "researching"):
		_fail("A second agent reserved the occupied bush")
		return
	if not actor.route.is_empty():
		actor.route_index = actor.route.size() - 1
	actor.global_position = bush.action_position
	await physics_frame
	await create_timer(0.35).timeout
	if controller.behavior_state != "Working" or bush.animation_state != "working":
		_fail("The living bush did not begin a work cycle")
		return
	_next_gather(controller)
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(900, 600)
		world.camera.global_position = bush.action_position + Vector2(38, -28)
		world.camera.zoom = Vector2.ONE * 3.0
		world.control_panel.controls_panel.hide()
		world.monitor_panel.hide()
		for _frame in range(3):
			await process_frame
		RenderingServer.force_draw()
		if root.get_texture().get_image().save_png("/private/tmp/chiikawa-low-berry-tree-work.png") != OK:
			_fail("Could not capture the actor and low fruit tree together")
			return
	await create_timer(1.2).timeout
	if bush.reservation_state not in ["depleted", "regrowing"] or bush.reserved_by != -1 or bush.work_tween != null:
		_fail("A completed cycle did not deplete and release the bush")
		return
	if controller.action_point == null or controller.action_point == bush or controller.action_point.kind != "GatheringBush":
		_fail("Researching did not continue at another bush")
		return
	if controller.agent_activity != "researching" or actor.task_state != "researching":
		_fail("Foraging changed the observed activity")
		return
	if bush.reserve(1, "researching"):
		_fail("A depleted bush was reserved")
		return
	controller.clear_assignment()
	if controller.action_point != null or world.interactions["forest"][1].reserved_by != -1:
		_fail("Worker ending did not release its next bush")
		return
	bush._process(0.01)
	if bush.reservation_state != "regrowing" or bush.reserve(1, "researching"):
		_fail("Regrowing bush accepted a reservation")
		return
	bush._process(25.0)
	if bush.reservation_state != "available" or not bush.reserve(0, "researching"):
		_fail("The bush did not regrow for reuse")
		return
	bush.release(0)
	_next_gather(controller)
	world.cast.assign_agent_state(0, "researching")
	if controller.action_point != bush:
		_fail("Researching did not reuse the regrown bush")
		return
	if not actor.route.is_empty():
		actor.route_index = actor.route.size() - 1
	actor.global_position = bush.action_position
	await physics_frame
	await create_timer(0.35).timeout
	if bush.animation_state != "working":
		_fail("The reused bush did not restart work")
		return
	controller.clear_assignment()
	if bush.reserved_by != -1 or bush.reservation_state != "available" or bush.work_tween != null:
		_fail("Interruption did not release an occupied bush")
		return
	for slot in range(1, world.interactions["forest"].size()):
		var other = world.interactions["forest"][slot]
		if other.regrow_seconds > 0.0 or not other.reserve(100 + slot, "researching"):
			_fail("Existing forest bushes changed behavior")
			return
	for slot in range(world.interactions["forest_observe"].size()):
		if not world.interactions["forest_observe"][slot].reserve(200 + slot, "researching"):
			_fail("Observation point could not be occupied for all-busy research fixture")
			return
	_next_gather(controller)
	world.cast.assign_agent_state(0, "researching")
	if not actor.route.is_empty():
		actor.route_index = actor.route.size() - 1
	actor.global_position = bush.action_position
	await physics_frame
	await create_timer(1.6).timeout
	if controller.action_point != null or bush.reserved_by != -1 or controller.agent_activity != "researching" or actor.task_state != "researching" or not controller.waiting_for_resource or not controller.pending_activity.is_empty():
		_fail("No-free-bush completion did not wait without reserving a depleted bush")
		return
	bush._process(25.0)
	if controller.action_point != bush or bush.reserved_by != 0 or bush.reservation_state != "occupied":
		_fail("Regrowth did not resume waiting research")
		return
	print("LIVING FORAGING PASS: occupancy, depletion, reroute, activity, interruption, regrowth, reuse, all-busy wait")
	quit(0)


func _fail(message: String) -> void:
	push_error("LIVING FORAGING FAIL: " + message)
	quit(1)
