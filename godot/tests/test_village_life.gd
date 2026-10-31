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
	for index in range(3):
		world.controllers[index].dwell_remaining = 0.0
		world.cast.assign_agent_state(index, "debugging" if index == 2 else "planning" if index == 0 else "testing")
		if world.agents[index].reaction_kind != "notice":
			_fail("New work did not produce a brief acknowledgement")
			return
	if not (world.controllers[0].notice_remaining > world.controllers[1].notice_remaining and world.controllers[1].notice_remaining > world.controllers[2].notice_remaining):
		_fail("Character profiles did not vary the transition reaction")
		return
	var actor = world.agents[0]
	var controller = world.controllers[0]
	var old_point = controller.action_point
	var before: Vector2 = actor.global_position
	controller.request_activity("testing")
	controller._process(1.6)
	if actor.global_position != before or actor.task_state != "testing" or controller.action_point.kind != "ExamDesk" or old_point.reserved_by != -1:
		_fail("New activity did not reroute from the current position and release the old point")
		return
	for _frame in range(12):
		before = actor.global_position
		await physics_frame
		if actor.global_position.distance_to(before) > actor.move_speed * (1.0 / 30.0):
			_fail("Rerouting moved the character in one abrupt jump")
			return
	# Crowded routine bubbles collapse on screen (docs/CHARACTER_ASSIGNMENT.md); the layout keeps the decided text.
	var bubbles: Array = range(3).map(func(index): return world.overview.actor_label_layout.get(index, {}).get("badge", world.agent_badges[index].text))
	if bubbles[0].find("시험 중") == -1 or bubbles[2].find("토벌 중") == -1:
		_fail("Village status bubbles did not follow confirmed Mock actions")
		return
	print("VILLAGE LIFE PASS: three profile cues, immediate moving reroute, no teleport, point release, study/exam/hunting bubbles")
	quit(0)


func _fail(message: String) -> void:
	push_error("VILLAGE LIFE FAIL: " + message)
	quit(1)
