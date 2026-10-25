extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world: Node = main.get_node("World")
	var deadline := Time.get_ticks_msec() + 60000
	var completed_key := ""
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.05).timeout
		for key in world.agent_slots.live_records:
			var record: Dictionary = world.agent_slots.live_records[key]
			if record.get("provider") == "codex" and record.get("lifecycle") == "completed":
				completed_key = key
				break
		if not completed_key.is_empty():
			break
	if completed_key.is_empty():
		push_error("REAL COMPLETION FAIL: actual completed turn missing")
		quit(1)
		return
	var index: int = world.live_sessions.get(completed_key, -1)
	if index < 0 or world.registry.status(completed_key) != "completed":
		push_error("REAL COMPLETION FAIL: completed status missing")
		quit(1)
		return
	while Time.get_ticks_msec() < deadline and world.controllers[index].zone_name != "central":
		await create_timer(0.05).timeout
	if world.controllers[index].zone_name != "central":
		push_error("REAL COMPLETION FAIL: reward zone not selected")
		quit(1)
		return
	while Time.get_ticks_msec() < deadline and world.registry.status(completed_key) != "disconnected":
		await create_timer(0.05).timeout
	if world.registry.status(completed_key) != "disconnected" or world.controllers[index].behavior_state != "Resting":
		push_error("REAL COMPLETION FAIL: session did not settle to rest")
		quit(1)
		return
	print("REAL COMPLETION PASS: actual Codex turn completed, reward zone selected, then actor rested on session end")
	quit(0)
