extends "res://tests/test_idle_world_event_catalog_execution.gd"

const Resident := preload("res://scripts/rules/idle_resident_rules.gd")
const Exploration := preload("res://scripts/rules/idle_exploration_choice_rules.gd")
const STEP := 0.25
var bridge_fixture := OS.get_environment("CHIIKAWA_RELATIONSHIP_BRIDGE") == "1"
var failures := 0
var checked := 0


func _check(ok: bool, description: String) -> void:
	checked += 1
	print("  ", "PASS " if ok else "FAIL ", description)
	if not ok:
		failures += 1


func _rules() -> void:
	var state := {"id": "hachiware", "position": Vector2.ZERO}
	var candidates: Array[Dictionary] = [state,
		{"id": "rakko", "phase": "dwell", "position": Vector2(34, 0)},
		{"id": "chiikawa", "phase": "dwell", "position": Vector2(45, 0)}]
	_check(Resident.available_partner_index(candidates, 0, {}, [], "visit") == 1, "Hachiware chooses Rakko for a nearby visit")
	_check(Resident.available_partner_index(candidates, 0, {}, [], "walk") == 2, "the same residents yield a different walking partner")
	state.last_companion = "rakko"
	_check(Resident.available_partner_index(candidates, 0, {}, [], "visit") == 2, "recent company gets lower priority on a repeat visit")
	state.erase("last_companion")
	candidates[1].last_companion = "hachiware"
	_check(Resident.available_partner_index(candidates, 0, {}, [], "visit") == 2, "a recent companion on either side defers to a fresh visit")
	candidates[1].erase("last_companion")
	for busy in [{"phase": "act", "action": "work"}, {"phase": "act", "action": "labor_collect"},
			{"phase": "act", "armor_request_id": "ticket"}, {"phase": "live_travel"}]:
		var copy := candidates.duplicate(true)
		copy[1].merge(busy, true)
		_check(Resident.available_partner_index(copy, 0, {}, [], "visit") == 2, "busy visitor excluded " + str(busy))
	var nearby: Array[Dictionary] = []
	for id: String in ["rakko", "chiikawa"]:
		nearby.append({"id": id, "visible": true, "available": true, "ai_busy": false,
			"position": Vector2(50 if id == "rakko" else 40, 0)})
	_check(Exploration.choose_companion(state, nearby, 60).target_id == "chiikawa", "greeting favors the nearer eligible resident")
	state.encounter_times = {"chiikawa": 50}
	_check(Exploration.choose_companion(state, nearby, 60).target_id == "rakko", "greeting cooldown overrides familiarity")
	nearby[0].ai_busy = true
	_check(Exploration.choose_companion(state, nearby, 60).choice == "explore", "busy neighbor and recently greeted friend leave no greeting")


func _run() -> void:
	_rules()
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var visit := _spawn("visit")
	_friend_visit(visit)
	_dispose(visit)
	var village := _spawn("events", bridge_fixture)
	var catalog: Array = village.world_event_catalog.events.duplicate(true)
	var caps: Dictionary = village.world_event_adapter.capabilities()
	var training: Dictionary = catalog.filter(func(e): return e.id == "X12")[0]
	var trainees := []
	for id: String in ["rakko", "usagi", "hachiware", "chiikawa"]:
		trainees.append({"id": id, "visible": true, "available": true, "stationary": true,
			"ai_busy": false, "position": Vector2.ZERO if id == "rakko" else Vector2(110, 0), "zone": "east_trail"})
	var context := {"phase": "day", "weather": "clear", "game_day": 1, "quiet_zones": ["battle"],
		"anchors": {"zone:battle": {"safe": true, "position": Vector2(2500, 250)}}}
	# Scene layout may project its stage to a different local coordinate.
	context.anchors["zone:battle"].position = Vector2(training.stage.required_anchor[0], training.stage.required_anchor[1])
	var plan := Rules.assess(training, trainees, context, caps)
	_check(plan.get("resident_ids") == ["rakko", "hachiware"], "X12 favors Hachiware in an equally available training group")
	context.recent_event_cast_counts = {"hachiware": 1}
	plan = Rules.assess(training, trainees, context, caps)
	_check(plan.get("resident_ids") == ["rakko", "hachiware"], "recent encounters cannot replace the trainee in X12")
	trainees[2].available = false
	_check(Rules.assess(training, trainees, context, caps).status == "blocked", "X12 waits while Hachiware is unavailable")
	var trace := TracedEvents.new()
	village.world_events = trace
	for cast in [["R01", "shisa", "kurimanju"], ["R02", "kani", "momonga"], ["R02", "hachiware", "usagi"],
			["R02", "chiikawa", "hachiware"], ["R02", "chiikawa", "usagi"], ["R01", "chiikawa", "hachiware"]]:
		var definitions := catalog.filter(func(e): return e.id == cast[0])
		_check(definitions.size() == 1, "runtime includes " + str(cast))
		if definitions.size() != 1:
			continue
		var event: Dictionary = definitions[0]
		_prepare(village, trace, event, cast)
		var projection: Dictionary = village._world_event_projection(event.id, STEP)
		plan = Rules.assess(event, projection.residents, projection.context, caps)
		_check(plan.get("resident_ids") == [cast[1], cast[2]], "admission binds " + str(cast) + " " + plan.reason)
		if plan.status != "eligible":
			continue
		_gate_checks(event, projection, caps, cast)
		var origins := {}
		for role: String in ["lead", "witness"]:
			origins[role] = plan.bindings[role].position
		var moved := {"lead": 0.0, "witness": 0.0}
		var front: int = int(village.resident_states.find_custom(func(r): return r.id == cast[1]))
		var friend: int = int(village.resident_states.find_custom(func(r): return r.id == cast[2]))
		village.camera_controller.frame_area(Rect2(origins.lead - Vector2(300, 200), Vector2(600, 400)))
		village._tick_world_events(STEP)
		_check(trace.snapshot().get("id") == event.id, "normal candidate selection starts " + str(cast))
		var previous_issued := trace.issued
		var previous_acks := trace.acknowledged.size()
		for tick in 220:
			if trace.snapshot().is_empty(): break
			village.game_seconds += STEP
			village._tick_world_events(STEP)
			moved.lead = maxf(moved.lead, origins.lead.distance_to(village.resident_nodes[front].position))
			moved.witness = maxf(moved.witness, origins.witness.distance_to(village.resident_nodes[friend].position))
			if tick == 7 and event.id == "R01" and cast[1] == "chiikawa":
				await _capture(village, "study")
			if tick == 13 and event.id == "R02":
				await _capture(village, "walk")
		_check(trace.last_result.get("status") == "completed" and trace.issued - previous_issued == event.performance.steps.size()
			and trace.acknowledged.size() - previous_acks == event.performance.steps.size(),
			str(cast) + " completes all adapter commands " + str(trace.last_result.get("reason", "")))
		if event.id == "R02":
			_check(moved.lead >= 32 and moved.witness >= 32
				and trace.participant_ids().is_empty()
				and village.resident_states[front].phase != "recover" and village.resident_states[friend].phase != "recover",
				"walkers move and both return to routine control " + str(moved))
		var observed: bool = trace.last_result.get("event", {}).get("observed", false)
		if DisplayServer.get_name() == "headless": _check(observed, "headless observer saw the entire scene")
		var entries: Array = village.journal.recent_entries().filter(func(row):
			return row.action == "ambient_" + String(event.id) and row.resident_ids == [cast[1], cast[2]])
		_check(entries.size() == (1 if observed else 0), "diary follows observed completion " + str([cast, observed]))
		var saved := trace.save_snapshot(village.game_seconds)
		trace.load_snapshot(saved, village.game_seconds)
		_check(trace.audit(projection.residents, projection.context, village.game_seconds + 2000)[0].reason.begins_with("already_used"),
			"daily limit survives snapshot restore")
		if event.id == "R01" and cast[1] == "chiikawa":
			await _interrupt(village, trace, event, cast)
	_dispose(village)
	print("IDLE RESIDENT RELATIONSHIPS ", "PASS" if failures == 0 else "FAIL", " (", checked - failures, "/", checked, ")")
	quit(0 if failures == 0 else 1)


func _spawn(label: String, live: bool = false) -> Node:
	var village := SCENE.instantiate()
	var path := "/private/tmp/idle-relationships-%d-%s.json" % [OS.get_process_id(), label]
	village.save_path = path
	village.settings_path = path + ".cfg"
	village.live_bridge_enabled = live
	root.add_child(village)
	village.set_process(false)
	village.garden_state.observed_scene = true
	village.life_events.configure({"events": []})
	village.pair_session.clear()
	village.observing_enabled = true
	village.window_lifecycle.focused = true
	return village


func _dispose(village: Node) -> void:
	var path: String = village.save_path
	village.free()
	for suffix in ["", ".bak", ".tmp", ".cfg"]:
		DirAccess.remove_absolute(path + suffix)


func _friend_visit(village: Node) -> void:
	var first := _place(village, "hachiware", 59, "rest", "dwell")
	var friend := _place(village, "rakko", 60, "rest", "dwell")
	var neighbor := _place(village, "usagi", 60, "rest", "dwell")
	_settle_nonparticipants(village, {"first": {"id": "hachiware"}, "friend": {"id": "rakko"}, "neighbor": {"id": "usagi"}})
	for index in village.resident_states.size():
		var state: Dictionary = village.resident_states[index]
		state.last_meal_at = village.game_seconds
		state.last_rest_at = village.game_seconds
		if index not in [first, friend, neighbor]: state.phase = "recover"
	var first_state: Dictionary = village.resident_states[first]
	var village_noon: float = 155.0 - village.game_seconds
	village.environment_elapsed_offset = 600.0 - village.game_seconds
	village._request_pair(first, "friend")
	_check(village.pair_session.is_empty(), "night delays an outdoor friend visit")
	village.environment_elapsed_offset = village_noon
	# Usagi is a walking companion, but Rakko is closer.
	village.resident_nodes[neighbor].position += Vector2(60, 0)
	village.resident_states[neighbor].position = village.resident_nodes[neighbor].position
	for mutation in ["hidden", "prior", "task", "open"]:
		village.resident_nodes[friend].visible = mutation != "hidden"
		first_state.last_companion = "rakko" if mutation == "prior" else ""
		if mutation == "task":
			_check(village.request_armor_visit(friend, "labor", false), "a real errand reservation blocks the available friend")
		village._request_pair(first, "friend")
		var chosen := friend if mutation == "open" else neighbor
		_check(village.pair_session.get("indices", []) == [first, chosen], "world visit selects eligible host for " + mutation)
		if mutation != "open":
			village._cancel_pair()
		if mutation == "task":
			village.cancel_armor_request(friend)
	village.resident_nodes[neighbor].hide()
	for tick in 640:
		if village.pair_session.is_empty(): break
		village.game_seconds += STEP
		village._tick_pair_session(STEP)
	_check(first_state.get("last_companion") == "rakko" and village.resident_states[friend].get("last_companion") == "hachiware",
		"finished friend visit records the selected pair through the real gathering and visit")


func _prepare(village: Node, trace: RefCounted, event: Dictionary, cast: Array) -> void:
	village.pair_session.clear()
	village.pair_action = ""
	village.game_seconds += 150.0
	village.environment_elapsed_offset = (150.0 if event.phase == "day" else 72.0) - village.game_seconds
	village.world_event_next_attempt = 0
	village.ambient_next_start = 0
	village.world_event_last_positions.clear()
	village.world_event_catalog.events = [event]
	trace.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	for state in village.resident_states:
		state.phase = "recover"
		state.remaining = 1000
		state.last_rest_at = village.game_seconds
		state.last_meal_at = village.game_seconds
	_settle_nonparticipants(village, {"lead": {"id": cast[1]}, "witness": {"id": cast[2]}})
	for id: String in [cast[1], cast[2]]:
		var index: int = village.resident_states.find_custom(func(row): return row.id == id)
		village.cancel_armor_request(index, "fixture_reset")
		village.venue_visits.cancel(id)
	if event.id == "R02":
		_place(village, cast[1], 2026, "event_walk")
		_place(village, cast[2], 2027, "event_walk")
	else:
		_place(village, cast[1], 50, "rest")
		_place(village, cast[2], 47, "rest")


func _gate_checks(event: Dictionary, projection: Dictionary, caps: Dictionary, cast: Array) -> void:
	var wrong_time: Dictionary = projection.context.duplicate()
	wrong_time.phase = "night"
	_check(Rules.assess(event, projection.residents, wrong_time, caps).reason == "phase", "night blocks the daylight scene")
	for change in [{"zone": "battle"}, {"available": false}, {"visible": false}, {"ai_busy": true},
			{"assigned": true}, {"sleeping": true}, {"position": Vector2(3000, 1000)}]:
		var observations: Array = projection.residents.duplicate(true)
		for actor in observations:
			if actor.id == cast[2]: actor.merge(change, true)
		_check(Rules.assess(event, observations, projection.context, caps).status == "blocked", "witness must qualify " + str(change))
	var stranger := "usagi" if cast[1] == "kani" else "momonga"
	if event.id == "R01":
		stranger = "kurimanju" if cast[2] == "hachiware" else "hachiware"
	var pair: Array = projection.residents.filter(func(row): return row.id in [cast[1], cast[2]]).duplicate(true)
	for actor in pair:
		if actor.id == cast[2]: actor.id = stranger
	_check(Rules.assess(event, pair, projection.context, caps).status == "blocked", "listed witness without the needed pair relationship is excluded")


func _interrupt(village: Node, trace: RefCounted, event: Dictionary, cast: Array) -> void:
	_prepare(village, trace, event, cast)
	var index: int = village.resident_states.find_custom(func(row): return row.id == cast[1])
	var state: Dictionary = village.resident_states[index]
	var materials: int = village.materials
	var album: Dictionary = village.discovered_scenes.duplicate(true)
	var diary_count: int = village.journal.recent_entries().size()
	village._tick_world_events(STEP)
	for tick in 8:
		village.game_seconds += STEP
		village._tick_world_events(STEP)
	_check(trace.snapshot().get("phase") == "action", "study action in progress before isolated AI signal " + str(trace.snapshot().get("phase", "inactive")))
	if bridge_fixture:
		for frame in 100:
			if village.live_bridge.was_open and not village.live_sessions.awaiting_snapshot: break
			await create_timer(0.05).timeout
		_check(village.live_bridge.was_open and not village.live_sessions.awaiting_snapshot, "isolated Bridge snapshot reached the scene")
	else:
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
	var key := "claude:relationship-test" if bridge_fixture else "codex:relationship-test"
	village.live_sessions.preferences[key] = index
	var record := {"key": key, "provider": "codex", "sessionId": "relationship-test", "lastEvent": "turn_started",
		"eventSequence": 1, "lifecycle": "running", "currentActivity": "coding", "connected": true, "taskProgress": {"startedAt": 1}}
	var position: Vector2 = village.resident_nodes[index].position
	if bridge_fixture:
		print("RELATIONSHIP HOOK PreToolUse")
		for frame in 100:
			if village.live_requests.has(index): break
			await create_timer(0.05).timeout
	else:
		village.live_sessions.on_session(record)
	_check(trace.snapshot().is_empty() and village.live_requests.has(index) and village.resident_nodes[index].position == position,
		"live lease immediately preempts the relationship event at its current position")
	for tick in 800:
		village.game_seconds += STEP
		village.live_sessions.tick(STEP)
		village._tick_resident(index, STEP)
		if state.phase == "live_act": break
	_check(state.phase == "live_act" and position.distance_to(village.resident_nodes[index].position) > 20.0,
		"leased resident physically reaches the coding workstation " + str([state.phase, state.action, village.resident_nodes[index].position]))
	village.camera_controller.follow_actor(index)
	await _capture(village, "work")
	var station: Vector2 = village.resident_nodes[index].position
	record.merge({"lastEvent": "turn_completed", "lifecycle": "completed", "eventSequence": 2}, true)
	if bridge_fixture:
		print("RELATIONSHIP HOOK Stop")
		for frame in 100:
			if village.live_releases.has(index): break
			await create_timer(0.05).timeout
	else:
		village.live_sessions.on_session(record)
	for tick in 800:
		village.game_seconds += STEP
		village.live_sessions.tick(STEP)
		village._tick_resident(index, STEP)
		if not village.live_requests.has(index) and not state.phase.begins_with("live_"): break
	_check(not village.live_requests.has(index) and not village.live_releases.has(index)
		and village.character_engine.owner(village, index) == village.CharacterEngine.Owner.ROUTINE, "completed session returns the resident to a routine " + str([state.phase, state.action]))
	_check(village.journal.recent_entries().size() == diary_count and village.materials == materials
		and village.discovered_scenes == album, "preemption creates no extra diary entry, material or discovery")
	for tick in 600:
		village.tick_game(STEP)
		if village.resident_nodes[index].position.distance_to(station) > 20: break
	_check(village.resident_nodes[index].position.distance_to(station) > 20, "resident walks away from the workstation on the next routine " + str([state.phase, state.action, state.get("goal_id")]))



func _capture(village: Node, name: String) -> void:
	var out := OS.get_environment("CHIIKAWA_RELATIONSHIP_FRAMES")
	if out.is_empty() or DisplayServer.get_name() == "headless": return
	village._layout_resident_labels()
	village.camera_controller.tick(0.0)
	await process_frame
	RenderingServer.force_draw(false)
	var screenshot: Image = root.get_texture().get_image()
	_check(screenshot != null and screenshot.save_png(out.path_join(name + ".png")) == OK, "native frame saved for " + name)
