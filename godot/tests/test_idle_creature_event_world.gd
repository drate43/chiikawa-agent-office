extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE CREATURE EVENT WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-creature-event-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.world_event_catalog.events = village.world_event_catalog.events.filter(
		func(event: Dictionary) -> bool: return event.id == "V31")
	village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	village.game_seconds = 60.0
	village._tick_world_events(0.25)
	_check(village.world_events.snapshot().get("id", "") == "V31", "real candidate sheet can be planned for Usagi")
	_check(village.world_event_creatures.status("creature").planned,
		"planned creature is not presented as already visible")
	var seen_visible := false
	for index in range(130):
		village.tick_game(0.25)
		seen_visible = seen_visible or bool(village.world_event_creatures.status("creature").visible)
		if village.world_events.snapshot().is_empty():
			break
	_check(seen_visible, "appear creates a visible candidate creature")
	var found := false
	for entry in village.journal.snapshot().entries:
		if entry.action == "ambient_V31" and entry.status == "completed":
			found = true
	_check(found, "visible appeared and moved creature scene reaches journal")
	_check(village.world_event_creatures.status("creature").status == "released",
		"finished creature is released")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE CREATURE EVENT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
