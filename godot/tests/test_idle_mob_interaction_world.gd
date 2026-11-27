extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE MOB INTERACTION WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-mob-interaction-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.life_events.configure({"events": []})
	village.world_event_catalog.events = village.world_event_catalog.events.filter(
		func(event: Dictionary) -> bool: return event.id == "V16")
	village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	var garden: Dictionary = village.garden_state.duplicate(true)
	garden.variant = "flower"
	garden.elapsed_game_seconds = 300.0
	garden.cycle = 1
	village.garden_state = garden
	village._refresh_garden_view()
	for index in range(village.resident_states.size()):
		var state: Dictionary = village.resident_states[index]
		state.phase = "recover"
		state.remaining = 1000.0
		village.resident_states[index] = state
	var state: Dictionary = village.resident_states[1]
	state.action = "rest"
	state.phase = "act"
	state.remaining = 1000.0
	state.goal_id = 53
	state.position = village.path_graph.get_point_position(53)
	village.resident_states[1] = state
	village.resident_nodes[1].position = state.position
	village.game_seconds = 300.0
	village.background_bush_visit_after = 0.0
	village.world_event_next_attempt = 0.0
	var materials_before: int = village.materials
	var interacted := false
	for step in range(180):
		village.tick_game(0.25)
		interacted = interacted or bool(village.background_mobs[0].interacting)
		if not village.journal.snapshot().entries.is_empty():
			break
	var completed := false
	for entry in village.journal.snapshot().entries:
		if entry.action == "ambient_V16" and entry.status == "completed":
			completed = true
	_check(interacted, "background resident reaches the visible garden bush and interacts")
	_check(completed, "Hachiware observes the actual interaction before journal")
	_check(village.materials == materials_before, "virtual sighting does not grant materials")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE MOB INTERACTION WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
