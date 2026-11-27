extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE JOURNAL WORLD FAIL: " + message)


func _village(path: String) -> Node:
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	return village


func _run() -> void:
	var path := "/private/tmp/idle-journal-world-%d.json" % OS.get_process_id()
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	var village := _village(path)
	var state: Dictionary = village.resident_states[0]
	state.action = "rest"
	village.resident_states[0] = state
	village._finish_action(0)
	_check(village.journal.entry_count() == 1, "completed observed life enters the journal once")
	_check(village.journal.recent_entries()[0].action == "rest", "journal names the virtual action")
	var before: Dictionary = village.game_snapshot()
	village._toggle_journal()
	_check("마을 생활 일기" in village.journal_contents.text and "치이카와" in village.journal_contents.text,
		"diary UI renders the completed virtual event")
	_check(village.game_snapshot() == before, "reading the diary does not alter game resources")
	village.window_lifecycle.on_focus_changed(false)
	state = village.resident_states[0]
	state.action = "home"
	village.resident_states[0] = state
	village._finish_action(0)
	_check(village.journal.entry_count() == 1, "unobserved background completion stays out of the diary")
	village._save_game()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(int(saved.schema_version) == 2 and saved.journal.entries.size() == 1,
		"save stores only the observed diary entry")
	village.queue_free()
	await process_frame
	var restored := _village(path)
	_check(restored.journal.entry_count() == 1 and restored.journal.recent_entries()[0].action == "rest",
		"diary entry returns after reloading")
	_check(restored.journal_next_id >= 1, "event counter resumes without duplicate IDs")
	restored.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE JOURNAL WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
