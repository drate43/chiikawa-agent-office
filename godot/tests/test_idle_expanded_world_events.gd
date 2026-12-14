extends "res://tests/test_idle_world_event_catalog_execution.gd"

# Reuses the native catalog fixture for the expanded scenes.
const EXPANSION := "res://data/idle_game/expanded_world_events.json"
const EventPerformance := preload("res://scripts/event_performance.gd")
const LegacyRules := preload("res://scripts/rules/world_event_rules.gd")
const Model := preload("res://scripts/idle_game/idle_world_events.gd")
var checks := 0
var failures := 0


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("EXPANDED EVENTS FAIL: " + message)


func _run() -> void:
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EXPANSION))
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	var relationship_catalog: Dictionary = preload("res://data/idle_game/relationship_world_events.json").data
	var wildlife_catalog: Dictionary = preload("res://data/idle_game/wildlife_world_events.json").data
	var runtime_count: int = original.events.size() + source.events.size() + relationship_catalog.events.size() \
		+ wildlife_catalog.events.size() - LIFE_IDS.size()
	_check(source.events.size() == 30 and original.events.size() == 50, "thirty expansion definitions preserve original fifty")
	var ids := {}
	for event: Dictionary in original.events:
		ids[event.id] = true
	var leads := {}
	var original_weather := OS.get_environment("CHIIKAWA_WEATHER")
	for event: Dictionary in source.events:
		_check(not ids.has(event.id) and String(event.id).begins_with("X"), "unique expansion ID " + event.id)
		ids[event.id] = true
		_check(EventPerformance.invalid(event).is_empty() and Rules.weather_invalid(event).is_empty(), "supported performance and weather schema " + event.id)
		if event.id in preload("res://scripts/idle_game/idle_village.gd").TICKET_ENCOUNTERS:
			continue # Ticket-owned scenes are exercised by the labor integration test.
		leads[event.actor] = true
		_check(Rules.ACTORS.has(event.actor) and event.witnesses.all(func(id): return Rules.ACTORS.has(id)), "existing cast " + event.id)
		_check(event.canon_scope == "inspired" and event.staging == "game_reconstruction", "no canon claim " + event.id)
		_check(event.get("phase", "day") in LegacyRules.PHASES and event.once_per_day and event.cooldown_seconds >= 1200, "observed time and repeat limits " + event.id)
		_check(not event.has("reward") and not event.has("rewards") and not event.has("album_reward"), "no reward declaration " + event.id)
		var village := SCENE.instantiate()
		var path := "/private/tmp/idle-expanded-%s-%d.json" % [event.id, OS.get_process_id()]
		village.initial_map_mode = "full" if event.get("stage", {}).has("zone") else "base"
		village.save_path = path
		village.live_bridge_enabled = false
		root.add_child(village)
		village.set_process(false)
		_check(village.world_event_catalog.events.size() == runtime_count, "runtime merges originals, expansion, relationship and wildlife scenes except dedicated life pair")
		_check(village.world_event_catalog.events.any(func(row): return row.id == event.id), "runtime has " + event.id)
		village.pair_session.clear()
		village.life_events.configure({"events": []})
		var adapter := TracedAdapter.new()
		village.world_event_adapter = adapter
		village._configure_world_event_adapter()
		var traced := TracedEvents.new()
		village.world_events = traced
		if event.get("stage", {}).has("zone"):
			event = event.duplicate(true)
			village._project_event_layout(event)
		village.world_event_catalog.events = [event]
		traced.configure(village.world_event_catalog, adapter.capabilities())
		if event.has("creature"):
			_check(village.world_event_creatures.prepare(event.id, "creature", Vector2.ZERO).status == "planned",
				"the encounter sprite can be prepared")
		var fixture := _fixture(village, event)
		_check(fixture.status == "ready", "native map fixture " + event.id + ": " + str(fixture))
		var row := {"id": event.id, "fixture": fixture, "map_mode": village.map_mode,
			"status": "blocked", "commands_issued": 0, "commands_acknowledged": 0, "journal": false, "creature_seen": false}
		if fixture.status == "ready":
			var projection: Dictionary = village._world_event_projection(event.id, 0.25)
			var plan := Rules.assess(event, projection.residents, projection.context, adapter.capabilities())
			_check(plan.status == "eligible" and plan.source_ref == String(event.get("source_ref", EXPANSION + "#" + event.id)), "plan and source identity " + event.id)
			var wrong: Dictionary = projection.context.duplicate(true)
			if event.has("phase"):
				wrong.phase = "night" if event.phase != "night" else "day"
			else:
				wrong.weather = "clear"
			_check(Rules.assess(event, projection.residents, wrong, adapter.capabilities()).status == "blocked", "mismatched observed environment blocks " + event.id)
			var missing: Dictionary = projection.context.duplicate(true)
			missing.erase("phase" if event.has("phase") else "weather")
			_check(Rules.assess(event, projection.residents, missing, adapter.capabilities()).status == "blocked", "missing environment blocks " + event.id)
			var busy: Array = projection.residents.duplicate(true)
			for actor: Dictionary in busy:
				if actor.id == event.actor:
					actor.ai_busy = true
			_check(Rules.assess(event, busy, projection.context, adapter.capabilities()).status == "blocked", "actual work ownership blocks scene " + event.id)
			var boundary := Model.new()
			boundary.configure({"events": [event]}, adapter.capabilities())
			_check(boundary.start(event.id, projection.residents, projection.context, village.game_seconds).status == "started", "boundary fixture start " + event.id)
			var interrupted := boundary.advance(0.25, busy, projection.context, village.game_seconds + 0.25)
			_check(interrupted.status == "cancelled" and interrupted.reason.begins_with("condition_changed"), "AI work interrupts before completion " + event.id)
			boundary.configure({"events": [event]}, adapter.capabilities())
			boundary.start(event.id, projection.residents, projection.context, village.game_seconds)
			_check(boundary.advance(0.25, projection.residents, wrong, village.game_seconds + 0.25).status == "cancelled", "environment change cancels " + event.id)
			var materials: int = village.materials
			var album: Dictionary = village.discovered_scenes.duplicate(true)
			village.world_event_next_attempt = 0.0
			village.ambient_next_start = 0.0
			if event.get("practice_only", false):
				village.request_training_observation("V30")
			village._tick_world_events(0.25)
			_check(traced.snapshot().get("id") == event.id, "root starts selected expansion " + event.id)
			var started_at: float = village.game_seconds
			for tick in range(400 if event.get("stage", {}).has("zone") else 160):
				if traced.snapshot().is_empty():
					break
				village.game_seconds += 0.25
				village._tick_world_events(0.25)
				if event.has("creature"):
					row.creature_seen = row.creature_seen or bool(village.world_event_creatures.status("creature").visible)
			if event.has("creature"):
				_check(row.creature_seen, "the creature actually appears in the world: " + event.id)
			row.commands_issued = traced.issued
			row.commands_acknowledged = traced.acknowledged.size()
			row.elapsed_seconds = village.game_seconds - started_at
			row.adapter_rejections = adapter.rejected.duplicate(true)
			row.journal = village.journal.snapshot().entries.any(func(entry): return entry.action == "ambient_" + event.id and entry.status == "completed")
			row.virtual_rewards_unchanged = village.materials == materials and village.discovered_scenes == album
			row.status = "completed" if row.journal and row.commands_issued > 0 and row.commands_issued == row.commands_acknowledged and row.virtual_rewards_unchanged else "failed"
			row.reason = traced.last_result.get("reason", "")
			_check(row.status == "completed" and row.adapter_rejections.is_empty(), "native clips/commands/acks/journal/reward invariance " + event.id)
			if event.get("stage", {}).has("zone"):
				var positions := {}
				for resident_index in village.resident_states.size():
					positions[village.resident_states[resident_index].id] = village.resident_nodes[resident_index].position
				_check(positions.get(fixture.lead) == village.path_graph.get_point_position(fixture.node) \
					and positions.get(event.witnesses[0]) == village.path_graph.get_point_position(fixture.witness_node),
					"both actual actors return to their distinct starting points before the diary entry")
			_check(traced.audit(projection.residents, projection.context, village.game_seconds + 1300)[0].reason.begins_with("already_used"), "same day stays capped after cooldown " + event.id)
		results.append(row)
		print("EXPANDED CASE " + JSON.stringify(row))
		village.free()
		await process_frame
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(path + suffix)
	OS.set_environment("CHIIKAWA_WEATHER", original_weather)
	_check(leads.size() == 8, "all eight residents have a lead scene")
	var report := {"checks": checks, "failures": failures, "results": results,
		"scope": "native base-map and full-map fixtures; actual commands/acks/journals; no live Provider or art acceptance"}
	var evidence := "/private/tmp/idle-expanded-world-events-%d.json" % OS.get_process_id()
	var file := FileAccess.open(evidence, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("IDLE EXPANDED WORLD EVENTS: %s (%d checks); report=%s" % ["PASS" if failures == 0 else "FAIL", checks, evidence])
	quit(0 if failures == 0 else 1)
