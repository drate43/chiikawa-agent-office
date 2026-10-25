extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	root.size = Vector2i(1280, 720)
	var world: Node = main.get_node("World")
	var deadline := Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.05).timeout
		var claude_key := ""
		var codex_key := ""
		for key in world.agent_slots.live_records:
			var record: Dictionary = world.agent_slots.live_records[key]
			if not record.get("connected", false):
				continue
			if record.get("provider") == "claude":
				claude_key = key
			elif record.get("provider") == "codex":
				codex_key = key
		if claude_key.is_empty() or codex_key.is_empty():
			continue
		if world.agent_slots.live_records[codex_key].get("currentActivity") != "testing":
			continue
		if not world.live_sessions.has(claude_key) or not world.live_sessions.has(codex_key):
			continue
		if world.controllers[world.live_sessions[codex_key]].zone_name != "exam":
			continue
		if world.live_sessions[claude_key] == world.live_sessions[codex_key]:
			push_error("REAL MULTI GUI FAIL: sessions share an actor")
			quit(1)
			return
		world.input_router.select_agent(world.live_sessions[codex_key])
		for frame in range(4):
			await process_frame
		var detail: String = world.monitor_panel.detail_view.detail.text
		if detail.find("구분: codex") == -1 or detail.find("활동: testing") == -1 or detail.find("월드 행동:") == -1 or detail.find("마지막 활동:") == -1:
			push_error("REAL MULTI GUI FAIL: monitor fields missing")
			quit(1)
			return
		var output := "/private/tmp/chiikawa-real-live-gui.png"
		var error := root.get_texture().get_image().save_png(output)
		if error != OK:
			push_error("REAL MULTI GUI FAIL: screenshot was not saved")
			quit(1)
			return
		print("REAL MULTI GUI PASS: Claude and Codex have separate actors; monitor rendered: " + output)
		quit(0)
		return
	push_error("REAL MULTI GUI FAIL: no concurrent actual sessions")
	quit(1)
