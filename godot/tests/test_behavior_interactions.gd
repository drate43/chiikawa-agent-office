extends SceneTree

const ACTIONS := {
	"coding": "Weed",
	"researching": "GatheringBush",
	"planning": "StudyBook",
	"testing": "ExamDesk",
	"debugging": "TrainingMonster",
	"idle": "RestSpot",
}
const ACTION_TYPES := {
	"coding": "grass_pull", "researching": "gathering", "planning": "studying",
	"testing": "exam", "debugging": "hunting", "idle": "resting",
}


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
	for activity in ACTIONS:
		controller.dwell_remaining = 0.0
		world.cast.assign_agent_state(0, activity)
		var point = controller.action_point
		var expected_kind: String = "ObservationPlant" if activity == "researching" and controller.zone_name == "forest_observe" else ACTIONS[activity]
		if point == null or point.kind != expected_kind or point.reserved_by != 0:
			_fail("Missing reserved interaction for " + activity)
			return
		if actor.route.is_empty() or actor.route[-1].distance_to(point.action_position) > 0.1:
			_fail("Route does not end at interaction for " + activity)
			return
		actor.route_index = actor.route.size() - 1
		actor.global_position = point.action_position
		await physics_frame
		await create_timer(0.3).timeout
		if controller.behavior_state != ("Resting" if activity == "idle" else "Working") or point.animation_state != "working":
			_fail("No active object interaction for " + activity)
			return
		if controller.current_action_type != ACTION_TYPES[activity]:
			_fail("Wrong world action type for " + activity)
			return
		if activity == "testing" and controller.current_animation.find("passed") != -1:
			_fail("Test success was inferred from a visual cycle")
			return
		if activity == "testing":
			controller.apply_verified_test_result("passed", 1)
			if controller.behavior_state != "Reacting" or actor.reaction_kind != "test_passed":
				_fail("Confirmed test result did not create a reaction")
				return
			controller.apply_verified_test_result("failed", 1)
			if actor.reaction_kind != "test_passed":
				_fail("Duplicate test result changed the reaction")
				return
			controller._process(1.0)
		if activity == "coding":
			await create_timer(1.3).timeout
			if controller.action_point == point or point.reserved_by != -1 or point.reservation_state not in ["depleted", "regrowing"]:
				_fail("Grass work did not deplete the weed and continue at a free one")
				return
	controller.clear_assignment()
	if controller.action_point != null:
		_fail("Action point did not release on session end")
		return
	var sprite: AnimatedSprite2D = actor.get_node("Sprite")
	var original_frames: SpriteFrames = sprite.sprite_frames
	sprite.sprite_frames = original_frames.duplicate(true)
	sprite.sprite_frames.remove_animation("walk_N")
	Input.action_press("move_up")
	await physics_frame
	Input.action_release("move_up")
	if sprite.animation != &"idle_N":
		_fail("Missing walk animation had no idle fallback")
		return
	sprite.sprite_frames = original_frames
	for index in range(world.agents.size(), 10):
		world.cast.spawn_agent(index)
	if world.agents.size() != 10:
		_fail("Could not spawn ten independent Mock agents")
		return
	if world.agents[0].move_speed == world.agents[1].move_speed or world.agents[1].move_speed == world.agents[2].move_speed:
		_fail("Character behavior speeds are indistinguishable")
		return
	for weed in world.interactions["meadow"]:
		weed._process(weed.regrow_seconds)
	var used := {}
	for index in range(10):
		world.controllers[index].dwell_remaining = 0.0
		world.cast.assign_agent_state(index, "coding")
		var point = world.controllers[index].action_point
		if point == null or used.has(point.interaction_id) or point.reserved_by != index:
			_fail("Duplicate or missing work reservation at agent %d" % index)
			return
		used[point.interaction_id] = true
	if used.size() != 10:
		_fail("All ten work spots were not uniquely reserved")
		return
	var starts: Array[Vector2] = []
	for agent in world.agents:
		starts.append(agent.global_position)
	for _frame in range(90):
		await physics_frame
	var moving := 0
	var collision_diameter: float = world.agents[0].get_node("CollisionShape2D").shape.radius * 2.0
	for index in range(10):
		if world.agents[index].global_position.distance_to(starts[index]) > 10.0:
			moving += 1
		for other in range(index + 1, 10):
			if world.agents[index].global_position.distance_to(world.agents[other].global_position) < collision_diameter - 3.0:
				_fail("Ten-agent movement caused character overlap")
				return
	if moving < 8:
		_fail("Too many agents were stuck while moving together: %d" % moving)
		return
	actor.route_index = actor.route.size() - 1
	actor.global_position = controller.action_point.action_position
	var nearby = world.agents[1]
	nearby.route_index = nearby.route.size() - 1
	nearby.global_position = world.controllers[1].action_point.action_position
	await physics_frame
	await create_timer(0.3).timeout
	world.cast.on_interaction_cycle(controller.action_point.interaction_id)
	if nearby.reaction_kind != "cheer":
		_fail("Cheerful agent did not react to nearby coworker")
		return
	world.controllers[0].dwell_remaining = 6.0
	world.controllers[0].request_activity("planning")
	if world.controllers[0].agent_activity != "planning" or actor.task_state != "coding":
		_fail("Immediate Activity UI / delayed movement boundary failed")
		return
	world.controllers[0]._process(1.6)
	if actor.task_state != "coding":
		_fail("Minimum location dwell was not respected")
		return
	# The activity can move after the current weed reaches its pull marker.
	world.controllers[0].action_point.motion_phase = 0.85
	world.controllers[0]._process(6.0)
	if actor.task_state != "planning" or world.controllers[0].action_point.kind != "StudyBook":
		_fail("Delayed activity did not move to a new interaction")
		return
	print("BEHAVIOR PASS: six interactions, depleted weed reroute, ten moving agents and reservations, release, fallback, style, aggregation, dwell, verified-result-only reaction")
	quit(0)


func _fail(message: String) -> void:
	push_error("BEHAVIOR FAIL: " + message)
	quit(1)
