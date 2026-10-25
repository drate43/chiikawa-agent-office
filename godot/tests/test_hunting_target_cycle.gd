extends SceneTree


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
	var target = world.interactions["battle"][0]
	var actor = world.agents[0]
	var controller = world.controllers[0]
	var markers: Array[String] = []
	target.action_marker.connect(func(_id: String, marker: String) -> void: markers.append(marker))
	if not _check(target.visible and target.regrow_seconds == target.HUNTING_RESPAWN_SECONDS, "First visible target is not reusable"):
		return
	for other in world.interactions["battle"].slice(1, -1):
		if not _check(other.regrow_seconds == 0.0, "Other hunting points changed"):
			return
	world.cast.assign_agent_state(0, "debugging")
	if not _check(controller.action_point == target and not target.reserve(1, "debugging"), "Hunting reservation is not exclusive"):
		return
	_arrive(actor, target)
	await create_timer(0.7).timeout
	if not _check(markers.has("attack") and target.visible and target.cycle_sequence == 0 and actor.active_action_type == "hunting", "Attack did not precede departure"):
		return
	await create_timer(0.5).timeout
	if not _check(markers.has("react") and target.visible and target.cycle_sequence == 0, "React marker did not precede departure"):
		return
	await create_timer(0.6).timeout
	if not _check(target.cycle_sequence == 1 and not target.visible and target.reserved_by == -1 and target.work_tween == null, "Full hunting cycle did not hide and release target"):
		return
	if not _check(controller.action_point != null and controller.action_point != target and controller.action_point.kind == "TrainingMonster" and actor.task_state == "debugging" and controller.agent_activity == "debugging", "Debugging did not continue at another target"):
		return
	if not _check(actor.reaction_kind not in ["completed", "test_passed", "test_failed"] and controller.last_test_result_sequence == -1, "Game cycle inferred an actual outcome"):
		return
	controller.clear_assignment()
	await create_timer(target.regrow_remaining + 0.2).timeout
	if not _check(target.visible and target.reservation_state == "available", "Target did not reappear"):
		return
	# A cancelled attack must not retire the target later.
	world.cast.assign_agent_state(0, "debugging")
	_arrive(actor, target)
	await create_timer(0.7).timeout
	controller.clear_assignment()
	await create_timer(1.0).timeout
	if not _check(target.visible and target.reservation_state == "available" and target.cycle_sequence == 1 and target.work_tween == null, "Interrupted attack completed after release"):
		return
	# With every other point busy, two debugging characters wait for the same monster to return.
	for index in range(1, world.interactions["battle"].size() - 1):
		if not _check(world.interactions["battle"][index].reserve(100 + index, "debugging"), "Could not occupy remaining target"):
			return
	world.cast.assign_agent_state(0, "debugging")
	_arrive(actor, target)
	await create_timer(1.8).timeout
	world.controllers[1].dwell_remaining = 0.0
	world.cast.assign_agent_state(1, "debugging")
	if not _check(controller.waiting_for_resource and controller.action_point == null and world.controllers[1].waiting_for_resource and actor.task_state == "debugging" and not target.reserve(2, "debugging"), "Busy hunting characters did not wait exclusively"):
		return
	target._process(target.regrow_seconds)
	if not _check(target.visible and target.reserved_by == 0 and controller.action_point == target and world.controllers[1].action_point == world.interactions.battle[-1], "Respawn did not assign distinct cooperative positions"):
		return
	controller.clear_assignment()
	if not _check(target.reserved_by == -1 and world.controllers[1].action_point == world.interactions.battle[-1] and world.interactions.battle[-1].reserved_by == 1, "One release disturbed the remaining participant"):
		return
	world.controllers[1].clear_assignment()
	# A pending activity change must survive depletion without hunting resumption.
	world.cast.assign_agent_state(0, "debugging")
	_arrive(actor, target)
	await create_timer(0.4).timeout
	world.cast.assign_agent_state(0, "planning")
	await create_timer(1.4).timeout
	if not _check(not controller.waiting_for_resource and controller.pending_activity == "planning" and controller.agent_activity == "planning" and not target.visible, "Pending activity was lost on departure"):
		return
	controller.dwell_remaining = 0.0
	controller._process(0.01)
	target._process(target.regrow_seconds)
	if not _check(actor.task_state == "planning" and controller.action_point.kind == "StudyBook" and target.reserved_by == -1 and target.visible, "Respawn resurrected interrupted debugging"):
		return
	print("HUNTING TARGET PASS: real attack/react cycle, departure, reroute, respawn, cooperative waiters, interruption, pending activity, no inferred outcome")
	quit(0)


func _arrive(actor: CharacterBody2D, target: Node2D) -> void:
	actor.global_position = target.action_position
	actor._arrive()


func _check(condition: bool, message: String) -> bool:
	if not condition:
		push_error("HUNTING TARGET FAIL: " + message)
		quit(1)
	return condition
