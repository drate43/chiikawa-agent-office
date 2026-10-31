extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(5):
		await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	var colors := []
	for index in range(3):
		var actor = world.agents[index]
		world.controllers[index].set_process(false)
		world.controllers[index].clear_assignment()
		actor.set_physics_process(false)
		var point = world.interactions.battle[index]
		actor.position = point.action_position
		actor.bind_action_point(point, "hunting")
		actor.sprite.play(actor.action_animation_for("hunting", "E"))
		point.animation_state = "working"
		point.motion_phase = 0.15
		var ready: Dictionary = actor.hunting_weapon_pose()
		if index == 2:
			if not ready.is_empty():
				return _fail("Usagi's pole was drawn twice")
			continue
		if ready.is_empty() or ready.fork.size() != 6 or actor.hunting_weapon_visual.z_index <= actor.sprite.z_index:
			return _fail("Sasumata is missing or behind the character")
		point.motion_phase = 0.6
		var attack: Dictionary = actor.hunting_weapon_pose()
		var target: Vector2 = point.global_position - actor.global_position
		if attack.end.distance_to(target) >= ready.end.distance_to(target) - 25.0:
			return _fail("Attack did not thrust toward the target")
		colors.append(attack.color)
		point.animation_state = "idle"
		if not actor.hunting_weapon_pose().is_empty():
			return _fail("Weapon remained after work stopped")
		point.animation_state = "working"
		actor.bind_action_point(null)
		if not actor.hunting_weapon_pose().is_empty():
			return _fail("Weapon remained after unbinding")
	if colors.size() != 2 or colors[0] == colors[1]:
		return _fail("Character weapon colors were lost")
	print("HUNTING WEAPONS PASS: pink/blue sasumata, foreground grips, target thrust, release, no duplicate Usagi pole")
	quit(0)

func _fail(message: String) -> void:
	push_error("HUNTING WEAPONS FAIL: " + message)
	quit(1)
