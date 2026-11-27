extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const V2Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
const DURATION_SECONDS := 1800
const STEP_SECONDS := 0.25


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var original_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := SCENE.instantiate()
	var save_path := "/private/tmp/idle-living-expansion-%d.json" % OS.get_process_id()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)

	var seen := {}
	var visits := {}
	var events := {}
	var observations := []
	var farthest_x := 0.0
	for step in range(int(DURATION_SECONDS / STEP_SECONDS)):
		if step == 2300:
			OS.set_environment("CHIIKAWA_WEATHER", "rain")
		elif step == 4400:
			OS.set_environment("CHIIKAWA_WEATHER", "clear")
		village.tick_game(STEP_SECONDS)
		if step % 20 != 0:
			continue
		for actor in village.resident_nodes:
			farthest_x = maxf(farthest_x, actor.position.x)
		for entry: Dictionary in village.journal.recent_entries(30):
			if seen.has(entry.event_id):
				continue
			seen[entry.event_id] = true
			if entry.action in ["river_lookout", "southeast_rest"]:
				visits[entry.action] = int(visits.get(entry.action, 0)) + 1
			elif String(entry.action).begins_with("ambient_"):
				var id := String(entry.action).trim_prefix("ambient_")
				events[id] = int(events.get(id, 0)) + 1
				if id.begins_with("X"):
					var environment: Dictionary = village._environment_state()
					observations.append({"id": id, "seconds": village.game_seconds,
						"period_at_observation": environment.period, "raining_at_observation": environment.raining})

	var expanded_ids := events.keys().filter(func(id: String) -> bool: return id.begins_with("X"))
	var passed: bool = village.map_mode == "full" and village.map_bounds == V2Layout.BOUNDS \
		and farthest_x >= V2Layout.point(Vector2(2880.0, 0.0)).x and visits.has("river_lookout") and visits.has("southeast_rest") \
		and events.size() >= 12 and expanded_ids.size() >= 3
	var summary := {"map": str(village.map_bounds), "minutes": DURATION_SECONDS / 60, "farthest_x": farthest_x,
		"visits": visits, "events": events, "expansion_observations": observations}
	print("IDLE LIVING WORLD EXPANSION: %s %s" % ["PASS" if passed else "FAIL", JSON.stringify(summary)])
	OS.set_environment("CHIIKAWA_WEATHER", original_weather)
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(save_path + suffix)
	quit(0 if passed else 1)
