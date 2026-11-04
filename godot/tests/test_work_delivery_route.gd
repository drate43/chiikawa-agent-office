extends SceneTree

const ForestWorkRules := preload("res://scripts/rules/forest_work_rules.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(5):
		await physics_frame
	var actor = world.agents[0]
	var controller = world.controllers[0]
	controller.clear_assignment()
	world.cast.assign_agent_state(0, "coding")
	var first = controller.action_point
	actor.global_position = first.action_position
	actor._arrive()
	controller._process(0.5)
	await create_timer(1.35).timeout
	if first.reservation_state not in ["depleted", "regrowing"] or not controller.weed_bundle_pending:
		_fail("Completed weed did not create a bundle")
		return
	var counter: Vector2 = world.ZONES["meadow"] + Vector2(55, -35)
	if actor.delivery_waypoint != counter or actor.route.is_empty() or actor.route[0] != counter or actor.carry_kind != "weed":
		_fail("Weed trip skipped the painted collection counter or its visible bundle")
		return
	if DisplayServer.get_name() != "headless":
		await _capture(world, actor, "/private/tmp/chiikawa-weed-carry.png")
	actor.global_position = counter
	for _frame in range(3):
		await physics_frame
	if controller.weed_bundle_pending or actor.delivery_waypoint != Vector2.INF or actor.delivery_pause_remaining <= 0.0 or actor.carry_transfer_remaining <= 0.0:
		_fail("Collection counter did not stop and transfer: pending=%s waypoint=%s pause=%s transfer=%s route_index=%s" % [controller.weed_bundle_pending, actor.delivery_waypoint, actor.delivery_pause_remaining, actor.carry_transfer_remaining, actor.route_index])
		return
	if DisplayServer.get_name() != "headless":
		await _capture(world, actor, "/private/tmp/chiikawa-weed-delivery.png")
	await create_timer(0.55).timeout
	if actor.carry_kind != "" or actor.route.is_empty():
		_fail("Actor retained the delivered bundle or lost the next work route")
		return
	controller.clear_assignment()
	while ForestWorkRules.kind(hash([controller._character_id(), 0, controller.gathering_visits + 1, "forest"]) & 0x7fffffff) != "gather":
		controller.gathering_visits += 1
	world.cast.assign_agent_state(0, "researching")
	if actor.carry_kind != "":
		_fail("An empty basket appeared before gathering")
		return
	var bush = controller.action_point
	actor.global_position = bush.action_position
	actor._arrive()
	controller._process(0.5)
	await create_timer(1.1).timeout
	if controller.foraged_items != 1 or actor.carry_kind != "":
		_fail("Fruit basket appeared during continuing work instead of the return trip")
		return
	if DisplayServer.get_name() != "headless":
		await _capture(world, actor, "/private/tmp/chiikawa-berry-work-no-basket.png")
	controller.clear_assignment()
	world.cast.assign_agent_state(0, "idle")
	if actor.carry_kind != "berries":
		_fail("Return trip did not show the gathered fruit")
		return
	if DisplayServer.get_name() != "headless":
		await _capture(world, actor, "/private/tmp/chiikawa-berry-carry.png")
	var rest = controller.action_point
	actor.global_position = rest.action_position
	actor._arrive()
	controller._process(0.5)
	if controller.foraged_items != 0 or not rest.food_visible or actor.carry_transfer_remaining <= 0.0:
		_fail("Rest arrival did not hand carried fruit to the meal")
		return
	print("WORK DELIVERY PASS: weed counter stop and transfer, berry travel and meal handoff")
	quit(0)


func _capture(world: Node, actor: Node2D, path: String) -> void:
	world.camera_director.follow_selected = false
	world.camera.zoom = Vector2.ONE * 1.4
	world.camera.global_position = actor.global_position
	world.camera.force_update_scroll()
	for _frame in range(3):
		await process_frame
	var frame: Image = root.get_texture().get_image()
	frame.save_png(path)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
