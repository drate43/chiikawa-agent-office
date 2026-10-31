extends SceneTree

var world
var gui := false
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		push_error("RIVERSIDE FAIL: " + message)
		quit(1)
		assert(value, message)


func _session(sequence: int, activity: String = "idle", event: String = "session_idle", lifecycle: String = "waiting") -> Dictionary:
	return {"key": "codex:river", "provider": "codex", "sessionId": "river", "currentActivity": activity, "state": activity, "lastEvent": event, "lifecycle": lifecycle, "connected": true, "connectionStatus": "connected", "eventSequence": sequence}


func _capture(label: String, actor) -> void:
	if not gui:
		return
	world.camera.position = actor.position
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	await process_frame
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "actual GUI dimensions")
	_check(image.save_png(ProjectSettings.globalize_path("res://../docs/images/captures/world/riverside/task70-" + label + ".png")) == OK, "GUI capture " + label)


func _trip(key: String, actor, prefix: String) -> void:
	var origin: Vector2 = actor.position
	_check(world.riverside.start(key), "visit starts " + prefix)
	_check(not world.riverside.start(key), "single shared reservation")
	await _capture(prefix + "-village", actor)
	var drawing := false
	var returning := false
	var water_reaction := false
	for frame in range(7200):
		var before: Vector2 = actor.position
		await physics_frame
		_check(actor.position.distance_to(before) < 4.0, "continuous natural movement")
		_check(Rect2(Vector2.ZERO, Vector2(world.WORLD_SIZE)).has_point(actor.position), "world bounds")
		if world.riverside.visit.is_empty():
			break
		var phase: String = world.riverside.visit.phase
		if phase == "drawing" and not drawing:
			drawing = true
			await _capture(prefix + "-water", actor)
		if phase == "drawing" and world.riverside.water_phase > 0.5:
			water_reaction = true
		if phase == "return" and not returning:
			returning = true
			await _capture(prefix + "-return", actor)
	_check(drawing and returning and water_reaction and world.riverside.visit.is_empty(), "travel, drawing prop/ripple, return, release")
	_check(actor.position.distance_to(origin) < 20.0, "walked back to departure point")
	await _capture(prefix + "-home", actor)


func _run() -> void:
	gui = DisplayServer.get_name() != "headless"
	root.size = Vector2i(900, 600)
	if gui:
		DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.map_settings_path = "user://riverside_map_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	for frame in range(8):
		await physics_frame
	world.set_process(false)
	# This fixture manually drives water visits while the world's social timer is paused.
	world.social_director.end_social()
	world.social_director.social_cooldown = 9999.0
	world.riverside.set_process(true)
	world.riverside.cooldown = 9999.0
	world.day_night.set_phase(0.5)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.camera.zoom = Vector2.ONE
	if gui:
		var layer := CanvasLayer.new()
		layer.layer = 100
		root.add_child(layer)
		var label := Label.new()
		label.position = Vector2(750, 12)
		label.text = "Task70 FIXTURE\nLive NOT_TESTED"
		label.add_theme_color_override("font_color", Color.BLACK)
		layer.add_child(label)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	world.live_mode = 0
	world.agent_slots.on_live_session(_session(1))
	var actor = world.agents[0]
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	actor.clear_reaction()
	actor.controlled = false
	# Initial Fixture placement only. All visit and return movement uses real physics.
	actor.position = world.ZONES.rest + Vector2(-100, 20)
	var progress: Dictionary = world.registry.records["codex:river"].taskProgress.duplicate(true)
	_check(world.agents.size() == world.CHARACTER_CAST.size() and world.STATE_ZONES.idle == "rest" and world.WORLD_SIZE == Vector2i(2048, 1152), "cast, activity mapping, bounds preserved")
	_check(world.camera.limit_right == 2048 and world.minimap.map_rect().has_point(world.minimap.world_to_map(world.ZONES.riverside)), "camera/minimap include water")
	var road_index := -1
	for index in range(world.LINKS.size()):
		if world.LINKS[index][0] == "east_trail" and world.LINKS[index][1] == "riverside":
			road_index = index
	_check(road_index >= 0, "riverside link exists")
	var road: PackedVector2Array = world.paths[road_index]
	_check(road[0] == world.ZONE_INFO.east_trail.roadEntry and road[-1] == world.ZONE_INFO.riverside.roadEntry, "connected visible path")
	for i in range(road.size() - 1):
		for obstacle in world.blocking_props:
			_check(Geometry2D.get_closest_point_to_segment(obstacle, road[i], road[i + 1]).distance_to(obstacle) >= 64.0, "path obstacle clearance")
	await _trip("codex:river", actor, "main")
	_check(world.registry.records["codex:river"].taskProgress == progress, "no worker progress mutation")
	world.riverside.cooldown = 9999.0
	# Unknown Orca/main state is never inferred as Idle from ready/in_progress.
	world.agent_slots.on_live_session(_session(2, "unknown", "tool_finished", "running"))
	_check(not world.riverside.eligible("codex:river"), "unknown main is not Idle")
	world.controllers[0].clear_assignment()
	world.agent_slots.on_live_session(_session(3))
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	actor.clear_reaction()
	_check(world.riverside.start("codex:river"), "restart")
	var preserved: Dictionary = world.riverside.visit.duplicate()
	world.agent_slots.on_live_session(_session(2, "coding", "tool_started", "running"))
	_check(world.riverside.visit == preserved, "stale event cannot interrupt")
	world.agent_slots.on_live_session(_session(4))
	_check(world.riverside.visit == preserved, "fresh Idle snapshot preserves route")
	world.agent_slots.on_live_session(_session(5, "waiting_approval", "approval_requested"))
	_check(world.riverside.visit.is_empty(), "approval interrupts/releases immediately")
	# Interruption matrix uses synthetic phase fixtures, separate from the natural trips above.
	var sequence := 10
	for phase in ["approach", "drawing", "return"]:
		for event in ["coding", "waiting_approval", "disconnect", "completed", "bridge"]:
			world.agent_slots.on_live_session(_session(sequence))
			sequence += 1
			world.controllers[0].clear_assignment()
			world.controllers[0].agent_activity = "idle"
			actor.clear_reaction()
			_check(world.riverside.start("codex:river"), "matrix reserve " + phase + event)
			world.riverside.visit.phase = phase
			world.riverside.water_phase = 0.7
			if event == "bridge":
				world.agent_slots.on_bridge_connection(false)
			else:
				var next := _session(sequence, event, "tool_started", "running")
				if event == "disconnect":
					next.connected = false
					next.connectionStatus = "disconnected"
				if event == "completed":
					next.lifecycle = "completed"
				world.agent_slots.on_live_session(next)
			sequence += 1
			_check(world.riverside.visit.is_empty() and world.riverside.water_phase == 0.0, "matrix releases/clears prop " + phase + event)
	var child := {"dispatchId": "river-child", "parentDispatchId": "river-parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
	var run := {"id": "river-run", "workers": [{"dispatchId": "river-parent", "activity": "unknown", "workerState": "ready", "outcome": "in_progress"}, child,
		{"dispatchId": "river-main-extra", "activity": "unknown", "workerState": "ready", "outcome": "in_progress"}]}
	for index in range(5):
		run.workers.insert(1, {"dispatchId": "river-fill-%d" % index, "activity": "unknown", "workerState": "ready", "outcome": "in_progress"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	var key := "orca:river-child"
	var resident = world.resident_manager.orca_residents[key]
	for frame in range(1200):
		await physics_frame
		if resident.passage_phase.is_empty():
			break
	_check(resident.passage_phase.is_empty(), "resident naturally enters")
	world.riverside.cooldown = 9999.0
	await _trip(key, resident, "resident")
	_check(world.registry.records[key].currentActivity == "unknown", "free resident does not become observed Idle")
	world.riverside.cooldown = 9999.0
	_check(world.riverside.start(key), "resident reserves")
	world.agent_slots.on_orca_snapshot([run], "connected")
	_check(world.riverside.owns(key), "duplicate resident snapshot keeps visit")
	world.agent_slots.on_orca_snapshot([run], "disconnected")
	_check(world.riverside.visit.is_empty() and resident.route.is_empty(), "disconnect releases/freezes")
	world.agent_slots.on_orca_snapshot([run], "connected")
	_check(world.resident_manager.orca_residents[key] == resident and world.riverside.start(key), "same resident reconnects safely")
	child.activity = "coding"
	world.agent_slots.on_orca_snapshot([run], "connected")
	_check(world.riverside.visit.is_empty() and resident.foraging_enabled, "work interrupts and hands movement back")
	child.activity = "unknown"
	world.agent_slots.on_orca_snapshot([run], "connected")
	resident.route.clear()
	_check(world.riverside.start(key), "free again")
	child.outcome = "succeeded"
	child.workerState = "completed"
	world.agent_slots.on_orca_snapshot([run], "connected")
	_check(world.riverside.visit.is_empty(), "terminal releases before departure")
	run.workers.pop_back()
	world.agent_slots.release_orca_slot("orca:river-main-extra")
	for index in range(5):
		run.workers.remove_at(1)
		world.agent_slots.release_orca_slot("orca:river-fill-%d" % index)
	# Automatic selection and two eligible main actors share the same reservation.
	world.agent_slots.on_live_session(_session(sequence))
	var other := _session(1)
	other.key = "codex:river-other"
	other.sessionId = "river-other"
	world.agent_slots.on_live_session(other)
	for index in [0, world.live_sessions[other.key]]:
		world.controllers[index].clear_assignment()
		world.controllers[index].agent_activity = "idle"
		world.agents[index].clear_reaction()
	_check(world.riverside.eligible(other.key), "second main eligible")
	world.riverside.cooldown = 0.0
	world.riverside._process(0.0)
	_check(world.riverside.owns("codex:river") and not world.riverside.start(other.key), "automatic exclusive selection across actors")
	world.riverside.cancel()
	var parent_key := "orca:river-parent"
	_check(not world.riverside.eligible(parent_key), "unknown Orca main remains ineligible")
	run.workers[0].activity = "idle"
	world.agent_slots.on_orca_snapshot([run], "connected")
	var parent_index: int = world.orca_slots[parent_key]
	world.controllers[parent_index].clear_assignment()
	world.controllers[parent_index].agent_activity = "idle"
	world.agents[parent_index].clear_reaction()
	_check(world.riverside.start(parent_key), "explicit Orca activity Idle can visit")
	run.workers[0].activity = "unknown"
	world.agent_slots.on_orca_snapshot([run], "connected")
	_check(world.riverside.visit.is_empty(), "unknown Orca update releases immediately")
	print("RIVERSIDE PASS: ", checks, " checks; real main/resident round trips, shared reservation, prop/ripple, no progress, snapshot/interruption/reconnect; GUI=", gui, "; Fixture only, Live NOT_TESTED")
	quit(0)
