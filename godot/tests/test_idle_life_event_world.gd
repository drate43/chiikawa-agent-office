extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE LIFE EVENT WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-life-event-world-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	for index in [0, 1]:
		var state: Dictionary = village.resident_states[index]
		state.action = "rest"
		state.phase = "act"
		state.remaining = 30.0
		village.resident_states[index] = state
		village.resident_nodes[index].position = village.path_graph.get_point_position([53, 56][index])
	village.game_seconds = 45.0
	var before: Dictionary = village.game_snapshot()
	var scout: Dictionary = village.resident_states[2]
	var previous_scout := scout.duplicate(true)
	scout.merge({"action": "labor_scout", "phase": "act", "armor_request_id": "ticket-fixture"}, true)
	village._tick_life_events(0.25)
	_check(village.life_events.snapshot().is_empty(), "a new ambient event waits for the dispatched scout")
	village.resident_states[2] = previous_scout.duplicate(true)
	village._tick_life_events(0.25)
	_check(village.life_events.snapshot().id == "V22", "V1 waving event starts between residents resting at a distance")
	village.resident_states[2] = scout
	for step in range(40):
		village.game_seconds += 0.25
		village._tick_life_events(0.25)
	village.resident_states[2] = previous_scout
	_check(village.life_events.snapshot().is_empty(), "an ambient event already playing finishes while the scout waits")
	_check(village.journal.entry_count() == 1 and village.journal.recent_entries()[0].action == "ambient_V22",
		"only observed virtual event completion enters the diary")
	_check(village.materials == before.materials and village.discovered_scenes == before.discovered_scenes,
		"virtual event does not create materials or album discoveries")
	_check(village.resident_nodes[0].sprite.visible and village.resident_nodes[1].sprite.visible,
		"event overlays restore both resident sprites")
	village.world_event_catalog.events = village.world_event_catalog.events.filter(
		func(event: Dictionary) -> bool: return event.id == "C")
	village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	village.ambient_next_start = 0.0
	for index in [0, 1]:
		var state: Dictionary = village.resident_states[index]
		state.action = "rest"
		state.phase = "act"
		village.resident_states[index] = state
	village.resident_nodes[0].position = village.path_graph.get_point_position(53)
	village.resident_nodes[1].position = village.path_graph.get_point_position(69)
	village.game_seconds = 45.0
	village._tick_world_events(0.25)
	_check(village.world_events.snapshot().get("id", "") == "C" and village.life_events.snapshot().is_empty(),
		"two actual rest approaches permit C through only the command adapter")
	for step in range(60):
		village.game_seconds += 0.25
		village._tick_world_events(0.25)
		if village.world_events.snapshot().is_empty():
			break
	_check(village.journal.entry_count() == 2 and village.journal.recent_entries()[0].action == "ambient_C",
		"quiet-together event finishes before entering the diary")
	_check(village.materials == before.materials and village.discovered_scenes == before.discovered_scenes,
		"C command completion remains independent of materials and album")
	var life_source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	life_source.events = life_source.events.filter(func(event: Dictionary) -> bool: return event.id != "C")
	village.life_events.configure(life_source)
	village.pair_session.clear()
	village.resident_states[0].action = "rest"
	village.resident_states[0].phase = "act"
	var hachiware: Dictionary = village.resident_states[1]
	hachiware.phase = "recover"
	village.resident_states[1] = hachiware
	village.ambient_next_start = 0.0
	village.game_seconds = 60.0
	village._tick_life_events(0.25)
	_check(village.life_events.snapshot().get("id", "") == "V23",
		"morning Chiikawa can start the solo yawn scene")
	for step in range(60):
		village.game_seconds += 0.25
		village._tick_life_events(0.25)
		if village.life_events.snapshot().is_empty():
			break
	_check(village.journal.entry_count() == 3 and village.journal.recent_entries()[0].action == "ambient_V23",
		"observed morning yawn completes and enters the diary")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE LIFE EVENT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
