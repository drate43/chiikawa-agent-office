extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE MOB EVENT WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-mob-event-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(village.background_mobs.size() == 2 and village.background_mobs[0].visible,
		"two actual V1 candidate mobs exist in the new village")
	village.game_seconds = 60.0
	village.world_event_catalog.events = village.world_event_catalog.events.filter(
		func(event: Dictionary) -> bool: return event.id == "V17")
	village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	village._tick_world_events(0.25)
	_check(village.world_events.snapshot().get("id", "") == "V17", "automatic selection starts V17 with real mob roles")
	for mob in village.background_mobs:
		_check(mob.claimed, "event owns the visible mob while speaking")
	for index in range(90):
		village.tick_game(0.25)
		if village.world_events.snapshot().is_empty():
			break
	var found := false
	for entry in village.journal.snapshot().entries:
		if entry.action == "ambient_V17" and entry.status == "completed":
			found = true

	_check(found, "two actual speaking mobs complete and enter the journal")
	_check(not village.background_mobs[0].claimed and not village.background_mobs[1].claimed,
		"completed scene releases both mobs")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE MOB EVENT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
