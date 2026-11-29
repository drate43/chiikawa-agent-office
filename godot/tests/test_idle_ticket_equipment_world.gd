extends "res://tests/test_idle_armor_requests_world.gd"

const EngineOwnership := preload("res://scripts/idle_game/idle_character_engine.gd")
const Geometry := preload("res://scripts/frame_geometry.gd")
const CAPTURE_DIR := "/private/tmp/idle-ticket-equipment"


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for id: String in ["chiikawa", "hachiware", "usagi", "rakko", "kani"]:
		await _exercise(id, "X25", false)
	await _exercise("usagi", "X26", true)
	for scout: String in ["X27", "X28", "X29", "X30"]:
		await _exercise("usagi", scout, false)
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	print("IDLE TICKET EQUIPMENT %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _exercise(id: String, encounter: String, interrupt: bool) -> void:
	var village := _spawn()
	village.set_map_mode("full")
	var index: int = village.resident_states.find_custom(func(state: Dictionary) -> bool: return state.id == id)
	if index < 0:
		_check(village.admit_resident(id), "admits " + id)
		index = village.resident_states.find_custom(func(state: Dictionary) -> bool: return state.id == id)
	if index < 0:
		_dispose(village)
		return
	var state: Dictionary = village.resident_states[index]
	var actor: Node2D = village.resident_nodes[index]
	var stock: int = village.materials
	_check(village.request_armor_visit(index, "labor_scout"), "obtains a real work ticket for " + id)
	village._schedule_next_action(index)
	if not _arrive(village, index, "labor_scout"):
		_check(false, "reaches the work site " + id)
		_dispose(village)
		return
	var request_id: String = state.armor_request_id
	var anchor := actor.position
	village.life_events.configure({"events": []})
	village.world_event_catalog.events = village.world_event_catalog.events.filter(
		func(event: Dictionary) -> bool: return event.id == encounter)
	village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	village.world_events.load_snapshot({}, village.game_seconds)
	village.ambient_next_start = 0.0
	village.world_event_next_attempt = 0.0
	var phases := {}
	var saw_creature := false
	var display_scale := 0.0
	var pivot_offsets: Array[float] = []
	var captured := {}
	var spark_stages := {}
	var must_equip := id != "kani" and encounter in ["X25", "X26"]
	for step in 350:
		village.game_seconds += 0.1
		village._tick_world_events(0.1)
		saw_creature = saw_creature or bool(village.world_event_creatures.status("creature").get("visible", false))
		var pose := actor.get_node_or_null("IdleTicketPose") as AnimatedSprite2D
		if pose != null:
			var phase: int = pose.get_meta("ticket_phase")
			if phases.is_empty():
				display_scale = pose.scale.x
			phases[phase] = int(phases.get(phase, 0)) + 1
			_check(actor.position == anchor and is_equal_approx(pose.scale.x, display_scale),
				"visual beat preserves actor position and one display scale")
			var texture := pose.sprite_frames.get_frame_texture(pose.animation, pose.frame)
			var pivot := Geometry.RUNTIME_FOOT_PIVOT if texture.get_size().x == Geometry.RUNTIME_FRAME_SIZE else Geometry.FOOT_PIVOT
			var offset := pose.to_global(pivot - texture.get_size() * 0.5).distance_to(anchor)
			pivot_offsets.append(offset)
			_check(offset <= Geometry.AGENT_GROUND_SINK + 0.01, "visible pose keeps the registered foot pivot")
			var prop := actor.get_node_or_null("IdleTicketProp") as Node2D
			_check((prop != null) == (id in ["chiikawa", "hachiware", "usagi"]),
				"forks and the Usagi effect have one scene-owned prop")
			if prop != null and id in ["chiikawa", "hachiware"]:
				_check(absf(prop.position.x) >= 26.0 and prop.position.y >= -30.0
					and signf(prop.position.x) == prop.scale.x,
					"ticket fork starts at the outside wrist on the active side")
			var capture_key := str(phase)
			var capture_now := true
			if id == "usagi":
				var stage: String = prop.get_meta("ticket_stage", "") if prop != null else ""
				spark_stages[stage] = true
				capture_key = stage
				capture_now = stage not in ["charge", "release"] or int(phases[phase]) >= 4
			if DisplayServer.get_name() != "headless" and not interrupt and capture_now and not captured.has(capture_key):
				captured[capture_key] = true
				await _capture(village, actor, "%s-%s" % [id, capture_key])
			if interrupt and phase == 1:
				_interrupt(village, index, request_id, stock, encounter)
				break
		if state.action == "labor_return":
			break
	_check(saw_creature, "the scene shows its existing creature")
	_check(phases.keys() == ([0, 1] if interrupt else [0, 1, 2]) if must_equip else phases.is_empty(),
		"%s has the expected stage sequence: %s" % [id, phases.keys()])
	if id == "usagi":
		var expected := ["prepare", "charge", "release"] if interrupt else ["prepare", "charge", "release", "recover"]
		_check(spark_stages.keys() == expected if must_equip else spark_stages.is_empty(),
			"Usagi's four VFX stages apply only to the two supported encounters")
	_check(not actor.has_node("IdleTicketPose") and not actor.has_node("IdleTicketProp") and actor.sprite.visible,
		"settling the scene restores the actor and clears props")
	if not interrupt:
		_check(state.action == "labor_return" and village.materials == stock, "encounter finishes without paying early")
		for step in 2100:
			if state.phase == "labor_handoff":
				break
			_tick(village, index)
		var history: Array = village.armor_requests.recent_entries()
		_check(state.phase == "labor_handoff" and village.materials == stock + 2 and history.size() == 1
			and history[0].request_id == request_id and history[0].status == "completed", "report pays exactly once")
	print("TICKET SEQUENCE %s %s phases=%s scale=%.4f max_pivot=%.3f" %
		[id, encounter, phases.keys(), display_scale, float(pivot_offsets.max()) if not pivot_offsets.is_empty() else 0.0])
	_dispose(village)


func _interrupt(village: Node, index: int, request_id: String, stock: int, encounter: String) -> void:
	var record := {"key": "codex:ticket-pose", "provider": "codex", "sessionId": "ticket-pose",
		"eventSequence": 1, "lastEvent": "tool_started", "lifecycle": "running", "currentActivity": "coding",
		"connected": true, "taskProgress": {"startedAt": 1}}
	village.live_sessions.preferences[record.key] = index
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session(record)
	_check(village.character_engine.owner(village, index) == EngineOwnership.Owner.LIVE_SESSION
		and village.world_events.snapshot().is_empty() and village.world_event_adapter._held.is_empty()
		and village.world_event_adapter.spawned_actor("creature") == null, "Provider preemption clears the equipment and creature")
	var history: Array = village.armor_requests.recent_entries()
	_check(history.size() == 1 and history[0].request_id == request_id and history[0].status == "cancelled"
		and village.materials == stock and _request_entries(village, request_id).is_empty()
		and not village.journal.snapshot().entries.any(func(entry: Dictionary) -> bool:
			return entry.action == "ambient_" + encounter), "preemption yields one cancellation and no rewards or diary completion")
	record.merge({"eventSequence": 2, "lastEvent": "turn_completed", "lifecycle": "completed"}, true)
	village.live_sessions.on_session(record)
	for step in 160:
		if village.character_engine.owner(village, index) == EngineOwnership.Owner.ROUTINE:
			break
		village.tick_game(0.25)
	_check(village.character_engine.owner(village, index) == EngineOwnership.Owner.ROUTINE and village.materials == stock,
		"ending the Provider turn restores daily ownership without granting materials")


func _capture(village: Node, actor: Node2D, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(CAPTURE_DIR)
	var camera: Camera2D = village.camera_controller.camera
	camera.zoom = Vector2.ONE * 1.55
	camera.global_position = actor.position + Vector2(0, 10)
	camera.reset_smoothing()
	camera.force_update_scroll()
	await process_frame
	RenderingServer.force_draw()
	var output := CAPTURE_DIR.path_join(name + ".png")
	_check(root.get_texture().get_image().save_png(output) == OK, "captures " + name)
