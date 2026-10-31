extends SceneTree

# Observation only: all session records arrive through the unchanged WebSocket.
var world
var target := -1
var key := ""
var seen := []
var returned := false
var requested := false
var next_turn := false
var capture_busy := false
var started := 0
var previous_phase := ""

func _initialize() -> void:
	call_deferred("_run")

func _capture(phase: String) -> void:
	capture_busy = true
	world.status_label.text = "Task65 · Provider Live Codex · %s\n%s · Orca identity: unmapped" % [phase, key.trim_prefix("codex:")]
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		assert(image.get_size() == Vector2i(900, 600))
		assert(DisplayServer.window_get_size() == Vector2i(900, 600))
		image.save_png("res://../docs/images/captures/activities/social/task65-live-" + phase + ".png")
	print(JSON.stringify({"observedAt": Time.get_unix_time_from_system(), "phase": phase, "key": key, "slot": target, "record": world.registry.records.get(key, {}), "position": str(world.agents[target].position), "encounter": str(world.guest_visitors.momonga_encounter)}))
	capture_busy = false

func _event(session: Dictionary) -> void:
	if session.get("key") == key and requested and session.get("lastEvent") == "turn_started":
		assert(not previous_phase.is_empty(), "A real turn must interrupt an active encounter")
		next_turn = true
		print("REAL NEXT TURN RECEIVED; previous frame phase=" + previous_phase + "; encounter empty=" + str(world.guest_visitors.momonga_encounter.is_empty()))

func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.session_update.connect(_event)
	world.village_view_mode = true
	world._update_village_panels()
	world.day_night.set_phase(0.5)
	world.guest_visitors.start_shisa_guest_demo()
	started = Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 240000:
		await process_frame
		if target < 0:
			for session_key in world.live_sessions:
				if session_key == "codex:" + OS.get_environment("TASK65_THREAD"):
					key = session_key
					target = world.live_sessions[key]
					print("REAL PROVIDER SLOT=" + str(target) + " key=" + key)
			continue
		world.camera.position = world.agents[target].position + Vector2(65, -70)
		world.camera.zoom = Vector2.ONE
		world.camera.force_update_scroll()
		if capture_busy:
			continue
		if next_turn:
			assert(world.guest_visitors.momonga_encounter.is_empty())
			await _capture("cancelled")
			print("TASK65 PROVIDER LIVE PASS: navigation phases, return, real turn_started cancellation; Orca Live Idle NOT_TESTED")
			quit(0)
			return
		var phase: String = world.guest_visitors.momonga_encounter.get("phase", "")
		previous_phase = phase
		if not phase.is_empty() and not seen.has(phase):
			seen.append(phase)
			await _capture(phase)
		if seen == ["approach", "greet", "reply", "return"] and phase.is_empty() and not returned:
			returned = true
			await _capture("returned")
		if returned and phase == "approach" and not requested:
			requested = true
			await _capture("before-cancel")
			print("TASK65 READY FOR REAL NEXT TURN")
	push_error("TASK65 LIVE FAIL: timeout; slot=" + str(target) + " phases=" + str(seen))
	quit(1)
