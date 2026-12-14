extends "res://tests/test_idle_world_event_catalog_execution.gd"

const STEP := 0.25
var checks := 0
var failures := 0


func _run() -> void:
	var weather := OS.get_environment("CHIIKAWA_WEATHER")
	var village := SCENE.instantiate()
	var path := "/private/tmp/idle-v2-layout-world-%d.json" % OS.get_process_id()
	village.save_path = path
	village.settings_path = path + ".cfg"
	village.initial_map_mode = "full"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.life_events.configure({"events": []})
	var projected: Array = village.world_event_catalog.events.filter(func(event: Dictionary): return event.id == "X12")
	_check(projected.size() == 1, "the real scene includes exactly one projected X12")
	if projected.size() == 1:
		_check_training(village, projected[0])
	village.free()
	for suffix: String in ["", ".bak", ".tmp", ".cfg"]:
		DirAccess.remove_absolute(path + suffix)
	OS.set_environment("CHIIKAWA_WEATHER", weather)
	print("IDLE V2 LAYOUT WORLD: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _check_training(village: Node, event: Dictionary) -> void:
	var traced_adapter := TracedAdapter.new()
	village.world_event_adapter = traced_adapter
	village._configure_world_event_adapter()
	var traced := TracedEvents.new()
	village.world_events = traced
	village.world_event_catalog.events = [event]
	traced.configure(village.world_event_catalog, traced_adapter.capabilities())
	var fixture := _fixture(village, event)
	_check(fixture.status == "ready", "compact full map offers a valid actual training fixture")
	if fixture.status != "ready":
		return
	var graph: AStar2D = village.path_graph
	var lead_anchor := graph.get_point_position(2006)
	var witness_anchor := graph.get_point_position(2005)
	var lead_practice := graph.get_point_position(2030)
	var witness_practice := graph.get_point_position(2031)
	_check(lead_anchor == Vector2(event.stage.required_anchor[0], event.stage.required_anchor[1]),
		"the live scene projects the required training anchor onto the actual node")
	var lead: Node2D
	var witness: Node2D
	for actor: Node2D in village.resident_nodes:
		if actor.character_id == "rakko":
			lead = actor
		if actor.character_id == event.witnesses[0]:
			witness = actor
	var starts := [lead.position, witness.position]
	var materials: int = village.materials
	var album: Dictionary = village.discovered_scenes.duplicate()
	var reached := [false, false, false, false]
	village.world_event_next_attempt = 0.0
	village.ambient_next_start = 0.0
	village._tick_world_events(STEP)
	_check(traced.snapshot().get("id") == "X12", "normal world event selection starts the projected event")
	var elapsed := 0.0
	for step in 400:
		if traced.snapshot().is_empty():
			break
		village.game_seconds += STEP
		elapsed += STEP
		village._tick_world_events(STEP)
		reached[0] = reached[0] or lead.position.distance_to(lead_anchor) <= 1.0
		reached[1] = reached[1] or witness.position.distance_to(witness_anchor) <= 1.0
		reached[2] = reached[2] or lead.position.distance_to(lead_practice) <= 1.0
		reached[3] = reached[3] or witness.position.distance_to(witness_practice) <= 1.0
	_check(reached == [true, true, true, true], "both actors physically reach the projected departure and return locations")
	_check(traced.last_result.get("status") == "completed" and traced_adapter.rejected.is_empty(),
		"the standard adapter completes the entire event: " + str(traced.last_result.get("reason", "")))
	_check(lead.position == starts[0] and witness.position == starts[1],
		"both participants return to their exact starting feet")
	_check(traced.issued == 13 and traced.acknowledged.size() == traced.issued,
		"each real command is acknowledged once")
	var diary: Array = village.journal.recent_entries().filter(func(entry: Dictionary): return entry.action == "ambient_X12")
	_check(diary.size() == 1 and village.materials == materials and village.discovered_scenes == album,
		"only the completed virtual-life event is recorded")
	print("V2 TRAINING elapsed=%.2fs lead=%s witness=%s" % [elapsed, lead_anchor, witness_anchor])


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE V2 LAYOUT WORLD FAIL: " + message)
