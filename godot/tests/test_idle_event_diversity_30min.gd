extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE EVENT DIVERSITY FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-event-diversity-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(village.resident_nodes.size() == 8, "all eight current playable residents appear from a fresh save")
	_check(village.set_map_mode("full"), "all event areas are reachable")
	var event_ids := {}
	var cast_ids := {}
	var seen_entries := {}
	var first_event := -1.0
	var last_event := 0.0
	var longest_gap := 0.0
	var playable_ids: Array = village.resident_states.map(func(state: Dictionary) -> String: return String(state.id))
	for step in range(7200):
		village.tick_game(0.25)
		if step % 20 == 0:
			for prop_id in ["cushion", "snack_basket", "tidy_basket"]:
				if not village.game_snapshot().placed_props.has(prop_id):
					village.place_prop(prop_id)
			if village.game_snapshot().restoration_unlocked:
				village.restore_shared_shade()
			for entry in village.journal.recent_entries(20):
				if entry.status != "completed" or not String(entry.action).begins_with("ambient_") or seen_entries.has(entry.event_id):
					continue
				seen_entries[entry.event_id] = true
				if first_event < 0.0:
					first_event = village.game_seconds
				longest_gap = maxf(longest_gap, village.game_seconds - last_event)
				last_event = village.game_seconds
				event_ids[String(entry.action).trim_prefix("ambient_")] = true
				for id in entry.get("resident_ids", []):
					if String(id) in playable_ids:
						cast_ids[String(id)] = true
	longest_gap = maxf(longest_gap, village.game_seconds - last_event)
	_check(event_ids.size() >= 8, "30 game minutes offer at least eight distinct completed events")
	# Scenario tests cover every resident's authored event eligibility. This natural run
	# checks broad representation without forcing a resident out of their chosen routine.
	_check(cast_ids.size() >= 7, "the natural sample includes at least seven resident participants: " + str(cast_ids.keys()))
	print("IDLE EVENT DIVERSITY: %s completed=%d unique=%d cast=%d first=%.1fs max_gap=%.1fs ids=%s" % [
		"PASS" if failures == 0 else "%d FAIL" % failures, seen_entries.size(), event_ids.size(), cast_ids.size(),
		first_event, longest_gap, event_ids.keys()])
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	quit(0 if failures == 0 else 1)
