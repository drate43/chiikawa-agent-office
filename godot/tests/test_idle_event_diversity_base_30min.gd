extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE BASE EVENT DIVERSITY FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-base-diversity-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	var village := SCENE.instantiate()
	village.initial_map_mode = "base"
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(village.map_mode == "base" and village.resident_nodes.size() == 8,
		"a fresh unmodified village starts with its base map and eight residents")
	var event_ids := {}
	var cast_ids := {}
	var seen_entries := {}
	var playable_ids: Array = village.resident_states.map(func(state: Dictionary) -> String: return String(state.id))
	var first_event := -1.0
	var last_event := 0.0
	var longest_gap := 0.0
	for step in range(7200):
		village.tick_game(0.25)
		if step % 8 != 7:
			continue
		for entry in village.journal.recent_entries(20):
			if entry.status != "completed" or not String(entry.action).begins_with("ambient_") or seen_entries.has(entry.event_id):
				continue
			seen_entries[entry.event_id] = true
			event_ids[String(entry.action).trim_prefix("ambient_")] = true
			if first_event < 0.0:
				first_event = village.game_seconds
			longest_gap = maxf(longest_gap, village.game_seconds - last_event)
			last_event = village.game_seconds
			for id in entry.get("resident_ids", []):
				if String(id) in playable_ids:
					cast_ids[String(id)] = true
	longest_gap = maxf(longest_gap, village.game_seconds - last_event)
	_check(seen_entries.size() >= 6 and event_ids.size() >= 4,
		"the untouched base map still completes several distinct events")
	print("IDLE BASE EVENT DIVERSITY: %s completed=%d unique=%d cast=%d first=%.1fs max_gap=%.1fs ids=%s" % [
		"PASS" if failures == 0 else "%d FAIL" % failures, seen_entries.size(), event_ids.size(), cast_ids.size(),
		first_event, longest_gap, event_ids.keys()])
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	quit(0 if failures == 0 else 1)
