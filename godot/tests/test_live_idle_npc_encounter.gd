extends SceneTree

# Session dictionaries reproduce the existing Bridge contract, never a Live claim.
var main: Node
var world
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("LIVE IDLE NPC FAIL: " + message)


func _session(index: int, activity: String = "idle", event: String = "session_idle", lifecycle: String = "waiting", sequence: int = 1) -> Dictionary:
	return {"key": "codex:task64-%d" % index, "provider": "codex", "sessionId": "task64-%d" % index,
		"state": activity, "currentActivity": activity, "lastEvent": event, "lifecycle": lifecycle,
		"connected": true, "connectionStatus": "connected", "eventSequence": sequence,
		# A just-observed idle; an epoch-old time would read as a 15+ min long rest (agent_slots.tick_long_rest).
		"lastEventAt": Time.get_unix_time_from_system() * 1000.0}


func _fixture(target: int = 0, visitor: String = "shisa") -> void:
	if main != null:
		main.free()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	world.guest_visitors.allow_legacy_guest_demo = true
	world.guest_visitors.setup_rest_guest()
	world.live_bridge.set_process(false)
	for _frame in range(6):
		await physics_frame
	world.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	world.live_mode = 0
	for index in range(3):
		world.agent_slots.on_live_session(_session(index, "idle" if index == target else "coding", "session_idle" if index == target else "tool_started", "waiting" if index == target else "running"))
	world.controllers[target].clear_assignment()
	world.controllers[target].agent_activity = "idle"
	world.agents[target].clear_reaction()
	world.agents[target].position = world.ZONES.rest + Vector2(-100, 20)
	if visitor == "shisa":
		world.guest_visitors.start_shisa_guest_demo()
	else:
		world.guest_visitors.start_momonga_guest_demo()
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.day_night.set_phase(0.5)


func _step(index: int) -> void:
	await physics_frame
	world.guest_visitors.shisa_demo_elapsed += 1.0 / 60.0
	world.guest_visitors.momonga_demo_elapsed += 1.0 / 60.0
	if is_instance_valid(world.guest_visitors.shisa_guest):
		world.guest_visitors.update_guest_bob(world.guest_visitors.shisa_guest, world.guest_visitors.shisa_demo_elapsed)
	if is_instance_valid(world.guest_visitors.momonga_guest):
		world.guest_visitors.update_guest_bob(world.guest_visitors.momonga_guest, world.guest_visitors.momonga_demo_elapsed)
	world.guest_visitors.tick_momonga_encounter(1.0 / 60.0)
	world.camera.position = world.agents[index].position + Vector2(65, -70)
	world.camera.zoom = Vector2.ONE
	world.camera.force_update_scroll()


func _capture(phase: String, index: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	world.status_label.text = "Task64 · Codex session_idle fixture · slot %d\n실제 Orca Live Idle: NOT_TESTED · %s" % [index, phase]
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "900x600 actual GUI")
	if phase in ["greet", "reply"]:
		var speech: Label = world.social_effects[index]
		var bounds: Rect2 = speech.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, speech.size)
		_check(root.get_visible_rect().encloses(bounds), "speech fits viewport")
		for label in world.agent_labels + world.agent_badges:
			if label.is_visible_in_tree():
				_check(not bounds.grow(3.0).intersects(label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, label.size)), "speech/name separation")
	_check(image.save_png("res://../docs/images/captures/activities/social/task64-idle-" + phase + ".png") == OK, "capture save")


func _run() -> void:
	root.size = Vector2i(900, 600)
	# All slots and both existing visitors traverse real navigation without teleport.
	for visitor in ["shisa", "momonga"]:
		for index in range(3):
			await _fixture(index, visitor)
			var origin: Vector2 = world.agents[index].position
			var other_activities := []
			for other in range(3):
				other_activities.append(world.controllers[other].agent_activity)
			await _step(index)
			_check(world.guest_visitors.momonga_encounter.get("index") == index and world.guest_visitors.momonga_encounter.get("live", false), "confirmed idle selected slot %d %s" % [index, visitor])
			var phases := []
			for _frame in range(6500):
				var before: Vector2 = world.agents[index].position
				await _step(index)
				_check(world.agents[index].position.distance_to(before) < 6.0, "no teleport")
				var phase: String = world.guest_visitors.momonga_encounter.get("phase", "")
				if not phase.is_empty() and not phases.has(phase):
					phases.append(phase)
					if index == 2 and visitor == "shisa":
						await _capture(phase, index)
				if world.guest_visitors.momonga_encounter.is_empty():
					break
			_check(phases == ["approach", "greet", "reply", "return"], "complete navigation phases")
			_check(world.guest_visitors.momonga_encounter.is_empty() and world.guest_visitors.momonga_encounter_cooldown > 19.0 and world.agents[index].position.distance_to(origin) < 20.0, "departure point restored and cooldown")
			if index == 2 and visitor == "shisa":
				await _capture("returned", index)
			for other in range(3):
				_check(world.controllers[other].agent_activity == other_activities[other], "three independent activities preserved")
			_check(world.agents.size() == 8 and world.registry.records.size() == 8, "no guest worker entry")
			world.guest_visitors.tick_momonga_encounter(0.0)
			_check(world.guest_visitors.momonga_encounter.is_empty(), "no duplicate during cooldown")
	# These states may look neutral, but never qualify as observed idle.
	for invalid in ["unknown", "in_progress", "completed", "failed", "interrupted", "approval", "disconnected", "claude_stop", "released", "no_visitor", "hidden"]:
		await _fixture(1)
		var session := _session(1)
		match invalid:
			"unknown": session.merge({"state": "unknown", "currentActivity": "unknown", "lastEvent": "turn_started", "lifecycle": "running"}, true)
			"in_progress": session.merge({"lastEvent": "worker_activity", "lifecycle": "running"}, true)
			"completed", "failed", "interrupted": session["lifecycle"] = invalid
			"approval": session.merge({"currentActivity": "waiting_approval", "lastEvent": "approval"}, true)
			"disconnected": session.merge({"connected": false, "connectionStatus": "disconnected"}, true)
			"claude_stop": session.merge({"provider": "claude", "lastEvent": "turn_completed", "lifecycle": "completed"}, true)
			"released": world.agent_slots.release_live_session(session.key)
			"no_visitor": world.guest_visitors.stop_shisa_guest_demo()
			"hidden": world.guest_visitors.shisa_guest.hide()
		if invalid != "released":
			world.registry.upsert_live(session)
		world.guest_visitors.tick_momonga_encounter(0.0)
		_check(world.guest_visitors.momonga_encounter.is_empty(), "reject " + invalid)
	for index in range(3):
		for phase in ["approach", "greet", "reply", "return"]:
			for interruption in ["coding", "unknown", "approval", "disconnect", "social", "pending", "release"]:
				await _fixture(index)
				world.guest_visitors.tick_momonga_encounter(0.0)
				# Only cancellation uses phase fixtures; normal travel above uses physics.
				world.guest_visitors.momonga_encounter.phase = phase
				match interruption:
					"coding": world.agent_slots.on_live_session(_session(index, "coding", "tool_started", "running", 2))
					"unknown": world.agent_slots.on_live_session(_session(index, "unknown", "turn_started", "running", 2))
					"approval": world.agent_slots.on_live_session(_session(index, "waiting_approval", "approval", "waiting", 2))
					"disconnect": world.agent_slots.on_bridge_connection(false)
					"social": world.social_director.social_scene = {"indices": [index], "phase": "greet"}
					"pending": world.controllers[index].pending_activity = "testing"
					"release": world.agent_slots.release_live_session(world.actor_keys[index])
				world.guest_visitors.tick_momonga_encounter(0.0)
				_check(world.guest_visitors.momonga_encounter.is_empty(), "cancel slot %d %s %s" % [index, phase, interruption])
				if interruption == "coding":
					_check(world.controllers[index].pending_activity == "coding" or world.controllers[index].agent_activity == "coding", "new task preserved")
	# Two confirmed idles still share the existing single encounter reservation.
	await _fixture(1)
	world.agent_slots.on_live_session(_session(2, "idle", "session_idle", "waiting", 2))
	world.controllers[2].clear_assignment()
	world.controllers[2].agent_activity = "idle"
	world.agents[2].clear_reaction()
	world.guest_visitors.tick_momonga_encounter(0.0)
	var reservation: Dictionary = world.guest_visitors.momonga_encounter.duplicate()
	for _tick in range(5):
		world.guest_visitors.tick_momonga_encounter(0.0)
	_check(world.guest_visitors.momonga_encounter == reservation and reservation.index == 1 and world.controllers[2].action_point == null, "single reservation for multiple idles")
	# Orca worker state is never proof of idle, even with a synthetic idle string.
	for state in ["ready", "working", "blocked", "completed"]:
		await _fixture(0)
		for key in world.live_sessions.keys():
			world.agent_slots.release_live_session(key)
		world.agent_slots.on_orca_snapshot([{"id": "task64_orca", "workers": [{"dispatchId": "task64_orca", "workerState": state, "outcome": "in_progress", "activity": "idle"}]}], "connected")
		world.guest_visitors.tick_momonga_encounter(0.0)
		_check(world.guest_visitors.momonga_encounter.is_empty(), "Orca status never establishes idle " + state)
	# Explicit Mock mode retains the original neutral actor-0 debug demonstration.
	await _fixture(0)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "unknown"
	world.agents[0].clear_reaction()
	world.guest_visitors.tick_momonga_encounter(0.0)
	_check(world.guest_visitors.momonga_encounter.get("index") == 0 and not world.guest_visitors.momonga_encounter.get("live", true), "Mock demo remains separate")
	main.free()
	print("LIVE IDLE NPC %s: %d checks; both visitors x slots 0..2 real navigation; explicit idle gates, four-phase cancellation, one reservation, first three cast work, Mock; actual Orca Live Idle NOT_TESTED" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(1 if failures else 0)
