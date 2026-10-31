extends SceneTree

const WEED_POINT := "extends Node2D\nsignal action_marker(interaction_id, marker)\nvar interaction_id := 'weed-test'\nvar kind := 'Weed'\nvar animation_state := 'working'\n"


func _initialize() -> void:
	# This fixture verifies motion fallbacks; temporary candidate clips have their own playback checks.
	preload("res://scripts/action_clips.gd").set_roots(["res://assets/generated/"])
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	var actor = world.agents[1]
	var controller = world.controllers[1]
	controller.dwell_remaining = 0.0
	world.cast.assign_agent_state(1, "idle")
	var rest = controller.action_point
	if rest == null or rest.kind != "RestSpot":
		_fail("Idle did not reserve a rest spot")
		return
	actor.global_position = rest.action_position
	actor._arrive()
	await create_timer(0.4).timeout
	if controller.behavior_state != "Resting" or rest.animation_state != "working" or rest.food_visible:
		_fail("Idle without food did not begin at the rest spot")
		return
	rest.motion_phase = 0.25
	actor._physics_process(0.016)
	var breathing_position: Vector2 = actor.sprite.position
	rest.motion_phase = 0.75
	actor._physics_process(0.016)
	if actor.sprite.position.distance_to(breathing_position) < 1.0 or actor.sprite.rotation >= 0.0:
		_fail("Resting actor did not follow the breathing phase")
		return
	controller.rest_idle_seconds = 0.0
	controller._process(9.9)
	if actor.sleeping:
		_fail("Actor slept before the uninterrupted idle threshold")
		return
	controller._process(0.2)
	actor._physics_process(0.016)
	if not actor.sleeping or controller.current_action_type != "sleeping" or actor.sprite.position.distance_to(actor._base_sprite_position()) < 1.0:
		_fail("Idle rest did not show a sleeping pose")
		return
	controller.request_activity("coding", true)
	actor._physics_process(0.15)
	if actor.sleeping or actor.unique_action != "waking_up" or controller.current_action_type != "waking_up" or actor.sprite.position.distance_to(actor._base_sprite_position()) < 1.0:
		_fail("Observed activity did not wake the sleeping actor")
		return
	controller.clear_assignment()
	if not rest.reserve(1, "idle"):
		_fail("Food rest fixture could not reserve the spot")
		return
	controller.action_point = rest
	controller.agent_activity = "idle"
	controller.behavior_state = "Resting"
	actor.task_state = "idle"
	actor.route.clear()
	rest.food_visible = true
	rest.animation_state = "working"
	controller.rest_idle_seconds = 0.0
	controller._process(12.0)
	if actor.sleeping:
		_fail("Food rest was mistaken for sleeping")
		return
	controller.clear_assignment()
	var script := GDScript.new()
	script.source_code = WEED_POINT
	if script.reload() != OK:
		_fail("Weed fixture did not compile")
		return
	actor.task_state = "coding"
	actor.route.clear()
	actor.velocity = Vector2.ZERO
	actor.grass_work_visits = 0
	for visit in range(2):
		var point := Node2D.new()
		point.set_script(script)
		point.interaction_id = "weed-test-" + str(visit)
		actor.add_child(point)
		actor.bind_action_point(point, "grass_pull")
		point.action_marker.emit(point.interaction_id, "contact")
		var expected := "hachiware_unique_01" if visit == 0 else "grass_pull_hard"
		if actor.unique_action != expected:
			_fail("Weed contact chose " + actor.unique_action + " instead of " + expected)
			return
		actor._physics_process(0.15)
		if actor.sprite.position.distance_to(actor._base_sprite_position()) < 1.0:
			_fail("No visible pull pose for " + expected)
			return
		actor.bind_action_point(null)
	print("REST SLEEP HARD PULL PASS")
	quit(0)


func _fail(message: String) -> void:
	push_error("REST SLEEP HARD PULL FAIL: " + message)
	quit(1)
