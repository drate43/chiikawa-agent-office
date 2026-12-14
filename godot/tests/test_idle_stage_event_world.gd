extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE STAGE EVENT WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-stage-event-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(village.set_map_mode("full"), "connected stage map opens")
	village.world_event_catalog.events = village.world_event_catalog.events.filter(
		func(event: Dictionary) -> bool: return event.id == "V38")
	village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	village.pair_session.clear()
	village.life_events.configure({"events": []})
	for index in range(village.resident_states.size()):
		var state: Dictionary = village.resident_states[index]
		state.phase = "recover"
		state.remaining = 1000.0
		village.resident_states[index] = state
		if index >= 2:
			village.resident_nodes[index].hide()
	for index in [0, 1]:
		var state: Dictionary = village.resident_states[index]
		state.action = "rest"
		state.phase = "act"
		state.remaining = 1000.0
		state.goal_id = 50 if index == 0 else 47
		state.position = village.path_graph.get_point_position(state.goal_id)
		village.resident_states[index] = state
		village.resident_nodes[index].position = state.position
	village.game_seconds = 150.0
	village.ambient_next_start = 0.0
	village.world_event_next_attempt = 0.0
	village.pair_session.clear()
	village._tick_world_events(0.25)
	_check(village.world_events.snapshot().get("id", "") == "V38", "two central resting residents start forest visit")
	var appeared := false
	for index in range(500):
		village.tick_game(0.25)
		appeared = appeared or bool(village.world_event_creatures.status("creature").visible)
		if village.world_events.snapshot().is_empty():
			break
	var completed := false
	for entry in village.journal.snapshot().entries:
		if entry.action == "ambient_V38" and entry.status == "completed":
			completed = true
	_check(appeared, "request prop appears on the distant stage")
	_check(completed, "actual long route and visible commands reach journal")
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	village.world_event_catalog.events = source.events.filter(
		func(event: Dictionary) -> bool: return event.id == "V30")
	village.pair_session.clear()
	for event: Dictionary in village.world_event_catalog.events:
		for step: Dictionary in event.performance.steps:
			if step.get("do", "") == "walk_to" and step.get("who", "") != "creature":
				step.timeout = maxf(float(step.timeout), 60.0)
	village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	for index in range(village.resident_states.size()):
		var state: Dictionary = village.resident_states[index]
		state.phase = "recover"
		state.remaining = 1000.0
		village.resident_states[index] = state
		if index >= 2:
			village.resident_nodes[index].hide()
	for index in [0, 1]:
		var state: Dictionary = village.resident_states[index]
		state.action = "home"
		state.phase = "act"
		state.remaining = 1000.0
		state.goal_id = 5 if index == 0 else 6
		state.position = village.path_graph.get_point_position(state.goal_id)
		village.resident_states[index] = state
		village.resident_nodes[index].position = state.position
	village.game_seconds = 150.0
	village.ambient_next_start = 0.0
	village.world_event_next_attempt = 0.0
	village._tick_world_events(0.25)
	_check(village.world_events.snapshot().is_empty(), "the practice beast stays out of everyday village life")
	village.request_training_observation("V30")
	_check(village.world_events.snapshot().get("id", "") == "V30", "hamlet residents start battle stage scene")
	appeared = false
	for index in range(500):
		village.tick_game(0.25)
		appeared = appeared or bool(village.world_event_creatures.status("creature").visible)
		if village.world_events.snapshot().is_empty():
			break
	completed = false
	for entry in village.journal.snapshot().entries:
		if entry.action == "ambient_V30" and entry.status == "completed":
			completed = true
	_check(appeared and completed, "battle creature and two residents finish on visible stage")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE STAGE EVENT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
