extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE C EVENT MIGRATION FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-c-event-migration-%d.json" % OS.get_process_id()
	for case: Dictionary in [
		{"legacy": 600.0, "current": 0.0, "expected": 600.0},
		{"legacy": 300.0, "current": 650.0, "expected": 650.0},
		{"legacy": 900.0, "current": 0.0, "expected": 720.0},
		{"legacy": "damaged", "current": 450.0, "expected": 450.0},
	]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"schema_version": 2, "materials": 7,
			"discovered_scenes": {"daily_work": 2}, "saved_at": int(Time.get_unix_time_from_system()),
			"life_event_cooldowns": {"cooldowns": {"C": case.legacy, "V22": 200.0},
				"active": {"id": "C", "phase": "action"}},
			"world_event_cooldowns": {"cooldowns": {"C": case.current}, "start_remaining": 12.0}}))
		file.close()
		var village := SCENE.instantiate()
		village.save_path = path
		village.live_bridge_enabled = false
		root.add_child(village)
		village.set_process(false)
		var world_saved: Dictionary = village.world_events.save_snapshot(village.game_seconds)
		var life_saved: Dictionary = village.life_events.save_snapshot(village.game_seconds)
		_check(is_equal_approx(float(world_saved.cooldowns.C), float(case.expected)),
			"C migration preserves the larger valid remaining cooldown and catalog cap: " + str(case))
		_check(not life_saved.cooldowns.has("C") and is_equal_approx(float(life_saved.cooldowns.V22), 200.0),
			"C has one owner while the remaining dedicated-life cooldown is preserved")
		_check(village.world_events.snapshot().is_empty() and village.life_events.snapshot().is_empty()
			and village.journal.entry_count() == 0, "loading cannot resume an unseen scene or create a completion")
		_check(village.materials == 7 and village.discovered_scenes == {"daily_work": 2.0},
			"C migration cannot create materials or album progress: " + str([village.materials, village.discovered_scenes]))
		village._save_game()
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(not saved.life_event_cooldowns.cooldowns.has("C")
			and is_equal_approx(float(saved.world_event_cooldowns.cooldowns.C), float(case.expected)),
			"the next save stores C only in the actual command scheduler")
		village.queue_free()
		await process_frame
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(path + suffix)
	print("IDLE C EVENT MIGRATION: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
