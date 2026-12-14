extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE STAFF EVENT WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-staff-event-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(village.armor_hub._ramen_window != null, "the owner is visible in the open doorway")
	_check(village.set_map_mode("east"), "east map with ramen approach opens")
	village.life_events.configure({"events": []})
	village.world_event_catalog.events = village.world_event_catalog.events.filter(
		func(event: Dictionary) -> bool: return event.id == "V20")
	village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	village.pair_session.clear()
	for index in range(village.resident_states.size()):
		var state: Dictionary = village.resident_states[index]
		state.phase = "recover"
		state.remaining = 1000.0
		village.resident_states[index] = state
	var state: Dictionary = village.resident_states[0]
	state.action = "east_walk"
	state.phase = "act"
	state.remaining = 1000.0
	state.goal_id = 1804
	state.position = village.path_graph.get_point_position(1804)
	village.resident_states[0] = state
	village.resident_nodes[0].position = state.position
	village.game_seconds = 430.0
	village.world_event_next_attempt = 0.0
	_check(village._world_event_context("V20").roles.staff.id == "ramen_armor",
		"observed ramen staff is the event target")
	village._tick_world_events(0.25)
	_check(village.world_events.snapshot().get("id", "") == "V20",
		"visible east trail resident starts the evening scene")
	village._update_venue_staff()
	_check(village.venue_staff_sprites.ramen.modulate.a == 1.0, "staff comes outside for the doorstep event")
	_check(village.armor_hub._ramen_window == null, "the doorway clears when the owner steps outside")
	for step in range(200):
		village.tick_game(0.25)
		if village.world_events.snapshot().is_empty():
			break
	var completed := false
	for entry in village.journal.snapshot().entries:
		if entry.action == "ambient_V20" and entry.status == "completed":
			completed = true
	_check(completed, "partial staff approach and sideways exit finish before journal")
	village._update_venue_staff()
	_check(village.armor_hub._ramen_window != null and village.venue_staff_sprites.ramen.modulate.a == 0.0,
		"one owner returns to the doorway after the event")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE STAFF EVENT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
