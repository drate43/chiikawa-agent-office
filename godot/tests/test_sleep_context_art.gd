extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(6):
		await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	for index in range(world.agents.size()):
		var actor = world.agents[index]
		world.controllers[index].set_process(false)
		world.controllers[index].clear_assignment()
		actor.set_physics_process(false)
		actor.controlled = false
		actor.velocity = Vector2.ZERO
		actor.task_state = "idle"
		actor.set_sleeping(true)
		actor._physics_process(0.016)
		if actor.sprite.animation != "clip_context_sleeping_S" or actor.sprite.sprite_frames.get_frame_texture(actor.sprite.animation, 0).get_size() != Vector2(160, 160):
			return _fail(String(actor.behavior_profile.character_id) + " did not render its sleeping candidate")
		var expected_scale: float = float(actor.clips.display_scales.get(String(actor.sprite.animation), actor.display_scale))
		if not actor.sprite.scale.is_equal_approx(Vector2.ONE * expected_scale):
			return _fail("Sleeping art was stretched: " + String(actor.behavior_profile.character_id))
		actor.set_sleeping(false)
		actor.play_unique_action("waking_up")
		actor._physics_process(0.15)
		var wake_prefix := "clip_waking_up_" if String(actor.behavior_profile.character_id) in ["chiikawa", "hachiware"] else "idle_"
		if actor.unique_action != "waking_up" or not String(actor.sprite.animation).begins_with(wake_prefix):
			return _fail(String(actor.behavior_profile.character_id) + " did not return to its own wake motion")
	print("SLEEP CONTEXT ART PASS: eight same-character sleeping images and wake transitions")
	quit(0)


func _fail(message: String) -> void:
	push_error("SLEEP CONTEXT ART FAIL: " + message)
	quit(1)
