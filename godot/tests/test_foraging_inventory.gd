extends SceneTree

const ForestWorkRules := preload("res://scripts/rules/forest_work_rules.gd")


func _assign_gather(world, index: int) -> void:
	var controller = world.controllers[index]
	while ForestWorkRules.kind(hash([controller._character_id(), index, controller.gathering_visits + 1, "forest"]) & 0x7fffffff) != "gather":
		controller.gathering_visits += 1
	world.cast.assign_agent_state(index, "researching")


func _initialize() -> void:
	call_deferred("_run")


func _arrive(world, index: int) -> void:
	var actor = world.agents[index]
	actor.global_position = world.controllers[index].action_point.action_position
	actor._arrive()
	world.controllers[index]._process(0.4)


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
		_assign_gather(world, index)
		_arrive(world, index)
	await create_timer(1.05).timeout
	for index in range(3):
		var controller = world.controllers[index]
		if controller.foraged_items != 1:
			_fail("A real gathering cycle did not yield exactly one item for character %d" % index)
			return
		var point = controller.action_point
		var cycles: int = controller.completed_cycles
		world.cast.on_interaction_cycle(point.interaction_id)
		world.cast.on_interaction_cycle("forest_00")
		if controller.foraged_items != 1 or controller.completed_cycles != cycles:
			_fail("Duplicate gathering completion granted another item")
			return
		controller.clear_assignment()
		world.cast.assign_agent_state(index, "idle")
		if controller.foraged_items != 1 or controller.action_point.food_visible:
			_fail("Travel consumed an item or displayed food")
			return
	# Cancel before arrival: the gathered item remains owned by this character.
	world.controllers[0].clear_assignment()
	_assign_gather(world, 0)
	var interrupted_bush = world.controllers[0].action_point
	_arrive(world, 0)
	world.controllers[0].clear_assignment()
	world.cast.on_interaction_cycle(interrupted_bush.interaction_id)
	await create_timer(1.05).timeout
	if world.controllers[0].foraged_items != 1:
		_fail("Interrupted gathering or cancelled travel changed inventory")
		return
	world.cast.assign_agent_state(0, "idle")
	for index in range(3):
		_arrive(world, index)
		var controller = world.controllers[index]
		if controller.foraged_items != 0 or not controller.action_point.food_visible:
			_fail("Idle arrival did not consume one character-owned item")
			return
		world.cast.assign_agent_state(index, "idle")
		controller._start_work()
		if controller.foraged_items != 0 or not controller.action_point.food_visible:
			_fail("Repeated idle/start event restarted or consumed the meal")
			return
	# A non-idle observation cancels the visible meal even during minimum dwell.
	var first_rest = world.controllers[0].action_point
	world.cast.assign_agent_state(0, "waiting_approval")
	if first_rest.food_visible or world.controllers[0].foraged_items != 0:
		_fail("Meal interruption retained food or refunded an already consumed item")
		return
	await create_timer(1.05).timeout
	for index in range(1, 3):
		var controller = world.controllers[index]
		if controller.action_point.food_visible or controller.action_point.animation_state != "working" or controller.foraged_items != 0:
			_fail("A meal repeated or the existing resting motion stopped")
			return
	for index in range(3):
		world.controllers[index].clear_assignment()
		world.cast.assign_agent_state(index, "idle")
		_arrive(world, index)
		if world.controllers[index].action_point.food_visible or world.controllers[index].action_point.animation_state != "working":
			_fail("Empty inventory did not preserve food-free resting")
			return
	# A newly observed activity prevents a late in-flight gather from granting food.
	var first = world.controllers[0]
	first.clear_assignment()
	_assign_gather(world, 0)
	var pending_bush = first.action_point
	world.cast.on_interaction_cycle(pending_bush.interaction_id)
	_arrive(world, 0)
	world.cast.assign_agent_state(0, "waiting_approval")
	await create_timer(1.05).timeout
	if first.foraged_items != 0:
		_fail("An uncompleted or late gathering cycle granted an item after a state change")
		return
	first.clear_assignment()
	_assign_gather(world, 0)
	_arrive(world, 0)
	var cycle_start: int = first.action_point.cycle_sequence
	for _step in range(65):
		await create_timer(0.05).timeout
		if first.action_point.cycle_sequence >= cycle_start + 2:
			break
	if first.action_point.cycle_sequence < cycle_start + 2 or first.foraged_items != 1:
		_fail("Repeated gathering exceeded the one-item carrying slot")
		return
	first.clear_assignment()
	world.cast.assign_agent_state(0, "idle")
	_arrive(world, 0)
	await create_timer(1.05).timeout
	if first.foraged_items != 0 or first.action_point.food_visible:
		_fail("One idle visit did not consume the carried item exactly once")
		return
	first.clear_assignment()
	world.cast.assign_agent_state(0, "idle")
	_arrive(world, 0)
	if first.foraged_items != 0 or first.action_point.food_visible:
		_fail("A later idle visit created food without a new item")
		return
	first.clear_assignment()
	# Replayed/reconnected bridge observations cannot themselves grant game items.
	var worker := {"dispatchId": "ctx_inventory", "taskId": "task_inventory", "agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "researching", "activityEvidence": {"source": "official_worker_transcript", "tool": "read"}}
	var run := {"id": "run_inventory", "objective": "inventory replay", "derivedStatus": "running", "tasks": [{"id": "task_inventory", "title": "inventory", "status": "dispatched", "parentId": null}], "workers": [worker]}
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.agent_slots.on_orca_snapshot([run], "disconnected")
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.agent_slots.on_orca_snapshot([run], "connected")
	for controller in world.controllers:
		if controller.foraged_items != 0:
			_fail("Bridge replay/reconnect granted inventory without a completed cycle")
			return
	print("FORAGING INVENTORY PASS: three owners, real cycles, duplicate completion, interruptions, one meal per visit, empty rest, reconnect replay")
	quit(0)


func _fail(message: String) -> void:
	push_error("FORAGING INVENTORY FAIL: " + message)
	quit(1)
