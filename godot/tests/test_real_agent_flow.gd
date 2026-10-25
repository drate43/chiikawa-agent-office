extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var provider := OS.get_environment("AGENT_TEST_PROVIDER")
	var activity := OS.get_environment("AGENT_TEST_ACTIVITY")
	if provider.is_empty() or activity.is_empty():
		push_error("Set AGENT_TEST_PROVIDER and AGENT_TEST_ACTIVITY")
		quit(1)
		return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world: Node = main.get_node("World")
	var deadline := Time.get_ticks_msec() + 60000
	var initial_positions: Array[Vector2] = []
	for actor in world.agents:
		initial_positions.append(actor.global_position)
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.05).timeout
		for key in world.agent_slots.live_records:
			var record: Dictionary = world.agent_slots.live_records[key]
			if record.get("provider") == provider and record.get("currentActivity") == activity:
				var index: int = world.live_sessions.get(key, -1)
				if index < 0:
					continue
				while Time.get_ticks_msec() < deadline and world.agents[index].task_state != activity:
					await create_timer(0.05).timeout
				if world.agents[index].task_state != activity or world.controllers[index].zone_name == "rest":
					push_error("REAL FLOW FAIL: activity did not select a work zone")
					quit(1)
					return
				await create_timer(0.5).timeout
				if world.agents[index].global_position.distance_to(initial_positions[index]) < 1.0:
					push_error("REAL FLOW FAIL: agent did not move")
					quit(1)
					return
				print("REAL FLOW PASS: %s %s moved Godot Agent %d toward its zone" % [provider, activity, index + 1])
				quit(0)
				return
	push_error("REAL FLOW FAIL: no matching actual agent event")
	quit(1)
