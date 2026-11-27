extends "res://tests/test_idle_world_event_catalog_execution.gd"

var checks: Array[Dictionary] = []


func _check(ok: bool, message: String) -> void:
	checks.append({"ok": ok, "message": message})
	if not ok:
		push_error("RECENT COMPANION EVENT FAIL: " + message)


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/expanded_world_events.json"))
	var event: Dictionary = catalog.events.filter(func(row): return row.id == "X11")[0]
	var village := SCENE.instantiate()
	var path := "/private/tmp/idle-recent-companion-%d.json" % OS.get_process_id()
	village.save_path = path
	village.settings_path = path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.life_events.configure({"events": []})
	village.garden_state.observed_scene = true
	village.pair_session.clear()
	for state: Dictionary in village.resident_states:
		state.phase = "recover"
		state.remaining = 1000.0
		state.last_companion = ""
	village.game_seconds = 150.0
	var lead := _place(village, "hachiware", 53, "rest")
	var witness := _place(village, "chiikawa", 69, "rest")
	var projection: Dictionary = village._world_event_projection("X11", 0.25)
	var capabilities: Dictionary = village.world_event_adapter.capabilities()
	_check(Rules.assess(event, projection.residents, projection.context, capabilities).status == "blocked", "nearby resting strangers cannot claim a prior shared experience")

	# Start at the established gathering positions, then execute the existing
	# friendship action to completion. No last_companion value is injected.
	_place(village, "hachiware", 59, "friend", "pair_arrived")
	_place(village, "chiikawa", 60, "friend", "pair_arrived")
	village.pair_session = {"indices": [lead, witness], "action": "friend", "phase": "travel"}
	village._start_pair(lead, witness)
	for tick in 100:
		village.game_seconds += 0.25
		village._tick_pair_session(0.25)
		if village.pair_session.is_empty():
			break
	_check(village.resident_states[lead].get("last_companion") == "chiikawa" and village.resident_states[witness].get("last_companion") == "hachiware", "real completed friendship action produces both relationship facts")
	_place(village, "hachiware", 53, "rest")
	_place(village, "chiikawa", 69, "rest")
	projection = village._world_event_projection("X11", 0.25)
	_check(Rules.assess(event, projection.residents, projection.context, capabilities).status == "eligible", "resting near the actual recent companion enables the follow-up scene")
	var lead_observation: Dictionary = projection.residents.filter(func(row): return row.id == "hachiware")[0]
	_check(lead_observation.life_action == "rest" and lead_observation.last_companion == "chiikawa", "world projection carries actual life and relationship facts")
	for mutation in ["missing_relation", "one_sided", "wrong_action", "busy"]:
		var residents: Array = projection.residents.duplicate(true)
		for resident: Dictionary in residents:
			if mutation == "one_sided" and resident.id == "chiikawa":
				resident.last_companion = "usagi"
			if resident.id == "hachiware":
				if mutation == "missing_relation": resident.erase("last_companion")
				if mutation == "wrong_action": resident.life_action = "work"
				if mutation == "busy": resident.ai_busy = true
		_check(Rules.assess(event, residents, projection.context, capabilities).status == "blocked", mutation + " blocks the scene")
	for mutation in ["relation_changed", "rest_ended"]:
		var model := TracedEvents.new()
		model.configure({"events": [event]}, capabilities)
		_check(model.start("X11", projection.residents, projection.context, village.game_seconds).status == "started", mutation + " begins from observed eligible facts")
		var changed: Array = projection.residents.duplicate(true)
		for resident: Dictionary in changed:
			if mutation == "relation_changed" and resident.id == "chiikawa": resident.last_companion = "usagi"
			if mutation == "rest_ended" and resident.id == "hachiware": resident.life_action = "work"
		_check(model.advance(0.25, changed, projection.context, village.game_seconds + 0.25).status == "cancelled", mutation + " cancels rather than finishing a stale relationship scene")

	var adapter := TracedAdapter.new()
	village.world_event_adapter = adapter
	village._configure_world_event_adapter()
	var traced := TracedEvents.new()
	village.world_events = traced
	village.world_event_catalog.events = [event]
	traced.configure(village.world_event_catalog, adapter.capabilities())
	village.world_event_next_attempt = 0.0
	village.ambient_next_start = 0.0
	var materials: int = village.materials
	var album: Dictionary = village.discovered_scenes.duplicate(true)
	var relationship: Array = [village.resident_states[lead].last_companion, village.resident_states[witness].last_companion]
	village._tick_world_events(0.25)
	_check(traced.snapshot().get("id") == "X11", "normal root candidate selection starts the eligible relationship event")
	for tick in 160:
		if traced.snapshot().is_empty(): break
		village.game_seconds += 0.25
		village._tick_world_events(0.25)
	_check(traced.last_result.get("status") == "completed" and traced.issued == 7 and traced.acknowledged.size() == 7 and adapter.rejected.is_empty(), "all seven real adapter commands acknowledge before completion")
	var entries: Array = village.journal.snapshot().entries.filter(func(row): return row.action == "ambient_X11")
	_check(entries.size() == 1 and entries[0].status == "completed", "exactly one observed follow-up entry reaches the life diary")
	_check(village.materials == materials and village.discovered_scenes == album and relationship == [village.resident_states[lead].last_companion, village.resident_states[witness].last_companion], "follow-up does not duplicate materials album or relationship progress")
	_check(not village.journal.record(entries[0]) and village.journal.snapshot().entries.filter(func(row): return row.action == "ambient_X11").size() == 1, "duplicate terminal delivery cannot duplicate the diary entry")
	_check(traced.advance(0.25, projection.residents, projection.context, village.game_seconds, traced.acknowledged).is_empty(), "late duplicate acknowledgements cannot complete an inactive scene again")
	var restored := TracedEvents.new()
	restored.configure({"events": [event]}, capabilities)
	restored.load_snapshot(traced.save_snapshot(village.game_seconds), village.game_seconds)
	_check(restored.audit(projection.residents, projection.context, village.game_seconds + 1300.0)[0].reason.begins_with("already_used"), "save and reload preserve the daily repeat cap after cooldown")
	var next_day: Dictionary = projection.context.duplicate(true)
	next_day.game_day += 1
	_check(restored.audit(projection.residents, next_day, village.game_seconds + 1300.0)[0].status == "eligible", "a later day can have another eligible reunion")

	# Start a fresh isolated attempt, then feed an actual session signal.
	_place(village, "hachiware", 53, "rest")
	_place(village, "chiikawa", 69, "rest")
	traced.configure(village.world_event_catalog, adapter.capabilities())
	village.world_event_next_attempt = 0.0
	village.ambient_next_start = 0.0
	village._tick_world_events(0.25)
	_check(traced.snapshot().get("id") == "X11", "cancellation fixture is selected through the real root")
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.preferences["codex:reunion-fixture"] = lead
	village.live_sessions.on_session({"key": "codex:reunion-fixture", "provider": "codex", "sessionId": "reunion-fixture",
		"eventSequence": 1, "lastEvent": "turn_started", "lifecycle": "running", "currentActivity": "coding", "connected": true})
	_check(village.live_requests.has(lead) and traced.snapshot().is_empty(), "actual AI ownership immediately releases the virtual reunion")
	village.game_seconds += 0.25
	village._tick_world_events(0.25)
	_check(traced.snapshot().is_empty(), "the cancelled reunion stays inactive on the next tick")
	_check(village.journal.snapshot().entries.filter(func(row): return row.action == "ambient_X11").size() == 1 and village.materials == materials and village.discovered_scenes == album, "cancelled attempt creates no completion or reward")
	var saved_cancel: Dictionary = traced.save_snapshot(village.game_seconds)
	var cancelled_restore := TracedEvents.new()
	cancelled_restore.configure({"events": [event]}, capabilities)
	cancelled_restore.load_snapshot(saved_cancel, village.game_seconds)
	_check(cancelled_restore.audit(projection.residents, projection.context, village.game_seconds + 1300.0)[0].reason.begins_with("already_used"), "cancelled attempt retains its daily repeat protection after reload")

	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	village.free()
	for suffix in ["", ".tmp", ".bak", ".cfg"]:
		DirAccess.remove_absolute(path + suffix)
	var failures := checks.filter(func(row): return not row.ok)
	var report_path := "/private/tmp/idle-recent-companion-event-%d.json" % OS.get_process_id()
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks": checks, "passed": checks.size() - failures.size(), "total": checks.size()}, "\t"))
	file.close()
	print("IDLE RECENT COMPANION EVENT: %s (%d/%d); report=%s" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size(), report_path])
	quit(0 if failures.is_empty() else 1)
