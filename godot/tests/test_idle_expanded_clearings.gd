extends "res://tests/test_idle_exploration_world.gd"

const Areas := preload("res://scripts/idle_game/idle_exploration_areas.gd")


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for entry: int in Areas.AREAS:
		var reached := false
		for visit in 16:
			var village := _spawn(entry, visit)
			var state: Dictionary = village.resident_states[0]
			var started := false
			for step in 800:
				_tick(village)
				if not state.has("exploration_entry"):
					if started:
						break
					continue
				started = true
				if state.phase == "explore_pause" and not Areas.ENTRY_CLEARINGS[entry].has_point(village.resident_nodes[0].position):
					reached = true
					break
			_dispose(village)
			if reached:
				break
		_check(reached, "resident %d walks into and pauses in the expanded ground through a normal outing" % entry)
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	var failures := checks.filter(func(check: Dictionary): return not check.ok)
	print("IDLE EXPANDED CLEARINGS: %d/%d" % [checks.size() - failures.size(), checks.size()])
	quit(0 if failures.is_empty() else 1)
