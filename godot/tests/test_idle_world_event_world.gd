extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE WORLD EVENT WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-world-event-world-%d.json" % OS.get_process_id()
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.game_seconds = 60.0
	var plan: Dictionary = village.world_events.start("G", village._world_event_observations(),
		village._world_event_context(), village.game_seconds, true)
	_check(plan.status == "started", "morning Hachiware event reserves a real resident")
	var before: int = village.materials
	for index in range(100):
		village.tick_game(0.25)
		if village.world_events.snapshot().is_empty():
			break
	_check(village.world_events.snapshot().is_empty(), "event reaches a terminal state")
	var found := false
	for entry in village.journal.snapshot().entries:
		if entry.action == "ambient_G" and entry.status == "completed":
			found = true
	_check(found, "only acknowledged visible scene enters the journal")
	_check(village.materials == before, "virtual scene does not award resources")
	village._save_game()
	village.queue_free()
	await process_frame
	var restored := SCENE.instantiate()
	restored.save_path = path
	restored.live_bridge_enabled = false
	root.add_child(restored)
	restored.set_process(false)
	_check(restored.world_events.snapshot().is_empty(), "running commands do not resume offline")
	_check(float(restored.world_events.save_snapshot(0.0).cooldowns.get("G", 0.0)) > 0.0,
		"completed scene cooldown survives restart")
	restored.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE WORLD EVENT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
