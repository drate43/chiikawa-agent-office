extends SceneTree

const CANDIDATE := "res://assets/candidates/momonga_front_poc/front_reference_S.png"
const HASH := "ad68e53a6ec839668c6f033c9531fdd5d607b55679d2eac5492322ab6acc3a3e"
var main: Node
var world
var failures := 0
var capture_frame := 0
var recording := false


func _initialize() -> void:
	call_deferred("_run")


func _fixture() -> void:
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
	for index in range(3):
		world.controllers[index].clear_assignment()
		world.controllers[index].agent_activity = "unknown" if index == 0 else "idle"
		world.agents[index].clear_reaction()
		world.agents[index].controlled = false
		world.agents[index].position = world.ZONES.rest + Vector2(-210 + index * 145, 90 if index == 0 else -65)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.camera.position = world.ZONES.rest + Vector2(0, -65)
	world.camera.zoom = Vector2.ONE
	world.camera.force_update_scroll()
	world.day_night.set_phase(0.50)


func _step() -> void:
	await physics_frame
	world.guest_visitors.momonga_demo_elapsed += 1.0 / 60.0
	if is_instance_valid(world.guest_visitors.momonga_guest):
		world.guest_visitors.update_guest_bob(world.guest_visitors.momonga_guest, world.guest_visitors.momonga_demo_elapsed)
	world.guest_visitors.tick_momonga_encounter(1.0 / 60.0)
	world.guest_visitors.update_rest_guest()
	if recording:
		await _capture("", false)


func _capture(phase: String, landmark: bool = true) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if landmark:
		world.status_label.text = "Task59 · 개발용 만남 · fixture · Live NOT_TESTED\n" + phase
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "900x600 GUI")
	var path := "/private/tmp/momonga-encounter/%05d.png" % capture_frame
	_check(image.save_png(path) == OK, "continuous frame save")
	capture_frame += 1
	if landmark:
		image.save_png("/private/tmp/momonga-encounter-" + phase + ".png")


func _run() -> void:
	root.size = Vector2i(900, 600)
	DirAccess.make_dir_recursive_absolute("/private/tmp/momonga-encounter")
	await _fixture()
	var records: Array = world.registry.records.keys()
	await _capture("before")
	recording = true
	world.guest_visitors.start_momonga_guest_demo()
	var start: Vector2 = world.agents[0].position
	await _step()
	_check(world.guest_visitors.momonga_encounter.get("phase") == "approach", "neutral approach starts")
	var seen_greet := false
	var seen_reply := false
	var reply_moved := false
	for _tick in range(1800):
		var before: Vector2 = world.agents[0].position
		await _step()
		_check(world.agents[0].position.distance_to(before) < 20.0, "natural navigation without teleport (frame %d, from %s, to %s)" % [_tick, before, world.agents[0].position])
		var phase: String = world.guest_visitors.momonga_encounter.get("phase", "")
		if phase == "greet" and not seen_greet:
			seen_greet = true
			_check(world.agents[0].reaction_kind == "social_greet", "existing greet reaction")
			await _capture("greet")
		if phase == "reply":
			var sprite: Sprite2D = world.guest_visitors.momonga_guest.get_node("Sprite")
			if sprite.position.y < -50.6:
				reply_moved = true
			if not seen_reply and world.guest_visitors.momonga_encounter.remaining <= 0.4:
				seen_reply = true
				await _capture("reply")
		if world.guest_visitors.momonga_encounter.is_empty():
			break
	_check(seen_greet and seen_reply and reply_moved and world.agents[0].position.distance_to(start) > 100.0, "approach/greet/whole-sprite reply complete")
	_check(world.guest_visitors.momonga_encounter.is_empty() and world.guest_visitors.momonga_encounter_cooldown > 19.0 and world.agents[0].reaction_kind != "social_greet" and world.social_effects[0].text.is_empty(), "clean completion and cooldown")
	for _tick in range(600):
		await _step()
		if world.controllers[0].behavior_state == "Resting" and world.agents[0].route.is_empty():
			break
	_check(world.controllers[0].agent_activity == "unknown" and world.agents[0].task_state == "idle" and world.controllers[0].action_point != null and world.controllers[0].behavior_state == "Resting", "prior neutral semantics and normal idle reservation resume")
	await _capture("resumed")
	for _tick in range(60):
		await _step()
		_check(world.guest_visitors.momonga_encounter.is_empty(), "cooldown suppresses repeat")
	world.guest_visitors.tick_momonga_encounter(21.0)
	_check(world.guest_visitors.momonga_encounter.get("phase") == "approach", "repeat allowed after cooldown")
	world.guest_visitors.stop_momonga_guest_demo()
	await _step()
	await _capture("after")
	recording = false
	_check(world.agents.size() == 8 and world.controllers.size() == 8 and world.CHARACTER_CAST.size() == 8 and world.registry.records.keys() == records, "eight cast and no extra guest registry entry")
	for interruption in ["coding", "waiting_approval", "pending", "attention", "bridge_disconnect", "orca_disconnect", "remove", "stop", "social"]:
		for phase in ["approach", "greet", "reply"]:
			await _fixture()
			world.guest_visitors.start_momonga_guest_demo()
			world.guest_visitors.tick_momonga_encounter(0.0)
			if phase != "approach":
				# Phase fixture; the happy path above traverses real physics/navigation.
				world.agents[0].position = world.guest_visitors.momonga_encounter.destination
				world.agents[0]._arrive()
				world.guest_visitors.tick_momonga_encounter(0.0)
				if phase == "reply":
					world.guest_visitors.tick_momonga_encounter(1.1)
			_check(world.guest_visitors.momonga_encounter.get("phase") == phase, "interruption phase fixture")
			match interruption:
				"coding", "waiting_approval": world.cast.assign_agent_state(0, interruption)
				"pending": world.controllers[0].pending_activity = "coding"
				"attention": world.registry.records[world.actor_keys[0]]["orcaRequiresAction"] = true
				"bridge_disconnect": world.agent_slots.on_bridge_connection(false)
				"orca_disconnect": world.agent_slots.on_orca_snapshot([], "disconnected")
				"remove": world.guest_visitors.momonga_guest.queue_free()
				"stop": world.guest_visitors.stop_momonga_guest_demo()
				"social": world.social_director.social_scene = {"indices": [1], "phase": "greet"}
			world.guest_visitors.tick_momonga_encounter(0.0)
			_check(world.guest_visitors.momonga_encounter.is_empty() and world.social_effects[0].text.is_empty(), "cancel " + interruption + " during " + phase)
			if interruption == "coding":
				_check(world.controllers[0].agent_activity == "coding" and world.agents[0].task_state == "coding" and not world.agents[0].route.is_empty(), "work route wins")
	await _fixture()
	world.cast.assign_agent_state(0, "coding")
	world.guest_visitors.start_momonga_guest_demo()
	world.guest_visitors.tick_momonga_encounter(0.0)
	_check(world.guest_visitors.momonga_encounter.is_empty(), "demo never overrides existing work")
	await _fixture()
	world.guest_visitors.start_momonga_guest_demo()
	world.guest_visitors.tick_momonga_encounter(0.0)
	world.agents[0].position = world.guest_visitors.momonga_encounter.destination
	world.agents[0]._arrive()
	world.guest_visitors.tick_momonga_encounter(0.0)
	world.social_director.start_social([0], "fixture_social")
	_check(world.guest_visitors.momonga_encounter.is_empty() and not world.social_director.social_scene.is_empty() and world.agents[0].route.is_empty(), "existing social takes ownership without idle route conflict")
	await _fixture()
	# Real resident creation path with synthetic Orca input; no live claim.
	world.live_mode = 0
	# Preserve the old full-cast resident scenario now that the village has eight slots.
	for slot in range(2, world.CHARACTER_CAST.size()):
		var filler_key := "orca:legacy_fixture_%d" % slot
		world.registry.upsert_live({"key": filler_key, "provider": "orca", "sessionId": "legacy_fixture_%d" % slot,
			"agentId": "legacy_fixture_%d" % slot, "parentAgentId": "legacy_parent", "worldRole": "cast_child",
			"state": "coding", "currentActivity": "coding", "lifecycle": "running", "connected": true})
		world.agent_slots.assign_orca_slot(filler_key, slot, "coding")
	var parent := {"dispatchId": "ctx_npc_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
	var child := {"dispatchId": "ctx_npc_child", "parentDispatchId": "ctx_npc_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
	var cast_main := {"dispatchId": "ctx_npc_main", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
	world.agent_slots.on_orca_snapshot([{"id": "run_npc", "workers": [parent, child, cast_main]}], "connected")
	var idle_session := {"key": "codex:npc_idle", "provider": "codex", "sessionId": "npc_idle",
		"state": "idle", "currentActivity": "idle", "lastEvent": "session_idle", "lifecycle": "waiting",
		"connected": true, "connectionStatus": "connected", "eventSequence": 1}
	world.agent_slots.on_live_session(idle_session)
	world.resident_manager.end_resident_greeting()
	var resident = world.resident_manager.orca_residents["orca:ctx_npc_child"]
	var route_before: PackedVector2Array = resident.route.duplicate()
	# Orca unknown remains neutral and must not authorize a visit.
	world.guest_visitors.start_momonga_guest_demo()
	world.guest_visitors.tick_momonga_encounter(0.0)
	_check(world.guest_visitors.momonga_encounter.is_empty(), "Orca unknown does not establish Idle")
	# A distinct, explicit provider Idle occupies the next real character slot.
	var idle_index: int = world.live_sessions[idle_session.key]
	world.controllers[idle_index].clear_assignment()
	world.controllers[idle_index].agent_activity = "idle"
	world.agents[idle_index].clear_reaction()
	world.controllers[0].clear_assignment()
	world.agents[0].clear_reaction()
	world.guest_visitors.start_momonga_guest_demo()
	world.guest_visitors.tick_momonga_encounter(0.0)
	_check(world.guest_visitors.momonga_encounter.get("phase") == "approach" and world.guest_visitors.rest_guest.visible and world.agents.size() == 8 and world.resident_manager.orca_residents.has("orca:ctx_npc_child") and resident.route == route_before, "eight cast/resident/legacy guest coexistence")
	parent.activity = "coding"
	parent["activityEvidence"] = {"source": "official_worker_transcript", "tool": "apply_patch"}
	world.agent_slots.on_orca_snapshot([{"id": "run_npc", "workers": [parent, child]}], "connected")
	world.guest_visitors.tick_momonga_encounter(0.0)
	_check(not world.guest_visitors.momonga_encounter.is_empty() and world.guest_visitors.momonga_encounter.index == idle_index and world.controllers[0].agent_activity == "coding", "other Worker work preserves confirmed Idle encounter")
	idle_session = idle_session.duplicate(true)
	idle_session.merge({"state": "coding", "currentActivity": "coding", "lastEvent": "tool_started", "lifecycle": "running", "eventSequence": 2}, true)
	world.agent_slots.on_live_session(idle_session)
	world.guest_visitors.tick_momonga_encounter(0.0)
	_check(world.guest_visitors.momonga_encounter.is_empty() and (world.controllers[idle_index].pending_activity == "coding" or world.controllers[idle_index].agent_activity == "coding"), "visited Worker new work wins")
	_check(FileAccess.get_sha256(CANDIDATE) == HASH, "candidate hash unchanged")
	main.free()
	print("MOMONGA ENCOUNTER %s: real navigation/greet/reply/idle resume; work/approval/pending/attention/disconnect/removal/social cancellation in all phases; cooldown; eight cast/resident/legacy guest; fixture only, Live NOT_TESTED; GUI frames=%d" % ["PASS" if failures == 0 else "FAIL", capture_frame])
	quit(1 if failures else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("MOMONGA ENCOUNTER FAIL: " + message)
