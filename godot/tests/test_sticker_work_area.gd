extends SceneTree

const LAYOUT := preload("res://world/village_layout.tres")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	if LAYOUT.activity_zones.reviewing != "review" or world.STATE_ZONES.reviewing != "review":
		_fail("Reviewing does not route to the sticker work zone")
		return
	if world.ZONE_INFO.study.supportedActivities.has("reviewing") or world.ZONE_INFO.review.interactionSlots != 10:
		_fail("Reviewing still shares study or has too few work spots")
		return
	if world.path_graph.get_id_path(world.zone_ids.exam, world.zone_ids.review).is_empty() or world.path_graph.get_id_path(world.zone_ids.review, world.zone_ids.east_trail).is_empty():
		_fail("Sticker work zone is disconnected from the village loop")
		return
	var bounds: Rect2 = world.ZONE_INFO.review.bounds
	for point in world.interactions.review:
		if point.kind != "StickerDesk" or not point.supported_actions.has("reviewing") or not bounds.has_point(point.action_position):
			_fail("Sticker work spot is outside its zone or cannot review")
			return
	var actor = world.agents[0]
	var controller = world.controllers[0]
	var start: Vector2 = actor.global_position
	world.cast.assign_agent_state(0, "reviewing")
	var point = controller.action_point
	if point == null or point.kind != "StickerDesk" or point.reserved_by != 0:
		_fail("Reviewing did not reserve a sticker desk")
		return
	if actor.route.is_empty() or actor.route[-1].distance_to(point.action_position) > 0.1:
		_fail("Reviewing route does not reach the sticker desk")
		return
	for _frame in range(20):
		await physics_frame
	if actor.global_position.distance_to(start) < 5.0:
		_fail("Reviewing actor did not begin walking")
		return
	for _frame in range(1200):
		if controller.behavior_state == "Working":
			break
		await physics_frame
	if controller.behavior_state != "Working" or point.animation_state != "working":
		_fail("Reviewing actor did not reach the sticker desk and start work")
		return
	if controller.current_action_type != "sticker_work" or actor.active_action_type != "sticker_work":
		_fail("Reviewing did not play the sticker work action")
		return
	controller.clear_assignment()
	if point.reserved_by != -1:
		_fail("Sticker desk remained reserved after assignment cleared")
		return
	print("STICKER WORK AREA PASS: loop paths, ten desks, review route, walking, work and release")
	quit(0)


func _fail(message: String) -> void:
	push_error("STICKER WORK AREA FAIL: " + message)
	quit(1)
