extends SceneTree

const IDS := ["chiikawa", "hachiware", "usagi"]
const FAKE_POINT := "extends Node2D\nsignal action_marker(interaction_id, marker)\nvar interaction_id := 'unique-point'\nvar reserved_by := -1\nvar kind := 'Weed'\nvar animation_state := 'working'\nvar regrow_seconds := 0.0\nvar reservation_state := 'occupied'\nvar cycle_sequence := 1\n"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	for _frame in range(5):
		await physics_frame
	var source := GDScript.new()
	source.source_code = FAKE_POINT
	if source.reload() != OK:
		_fail("Fake interaction did not compile")
		return
	for index in range(3):
		var actor = world.agents[index]
		var controller = world.controllers[index]
		var id: String = IDS[index]
		if String(actor.behavior_profile.character_id) != id:
			_fail("Wrong cast character at " + str(index))
			return
		actor.route.clear()
		actor.velocity = Vector2.ZERO
		var point := Node2D.new()
		point.set_script(source)
		point.reserved_by = index
		actor.add_child(point)
		controller.action_point = point
		controller.behavior_state = "Working"
		actor.task_state = "coding"
		actor.bind_action_point(point, "grass_pull")
		point.action_marker.emit(point.interaction_id, "contact")
		if not _check_action(actor, id + "_unique_01"):
			return
		actor.unique_action = ""
		actor.unique_action_remaining = 0.0
		if id == "hachiware":
			controller.cheer_remaining = 0.0
			controller.behavior_state = "Working"
			controller.show_cheer()
		else:
			controller.behavior_state = "Working"
			actor.task_state = "debugging"
			controller.on_interaction_cycle(point.interaction_id)
		if not _check_action(actor, id + "_unique_02"):
			return
		actor.unique_action = ""
		actor.unique_action_remaining = 0.0
		controller.agent_activity = "testing"
		controller.behavior_state = "Working"
		actor.task_state = "testing"
		controller.last_test_result_sequence = -1
		controller.apply_verified_test_result("passed", 1)
		if actor.reaction_kind != "test_passed" or not _check_action(actor, id + "_unique_03"):
			return
		actor.unique_action = ""
		actor.unique_action_remaining = 0.0
		controller.apply_verified_test_result("failed", 1)
		if actor.unique_action != "" or actor.reaction_kind != "test_passed":
			_fail("Duplicate test result changed the unique action for " + id)
			return
	print("CHARACTER UNIQUE ACTIONS PASS")
	quit(0)


func _check_action(actor, expected: String) -> bool:
	if actor.unique_action != expected or actor.last_unique_action != expected:
		_fail("Expected " + expected + ", got " + actor.unique_action)
		return false
	actor._physics_process(0.15)
	if actor.sprite.position.distance_to(actor._base_sprite_position()) < 0.2 and not String(actor.sprite.animation).begins_with("clip_"):
		_fail("No visible unique motion for " + expected)
		return false
	return true


func _fail(message: String) -> void:
	push_error("CHARACTER UNIQUE ACTIONS FAIL: " + message)
	quit(1)
