extends "res://tests/test_idle_exploration_world.gd"


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for interruption in ["job", "rain", "recent"]:
		var village := _spawn(2015)
		var walker: Dictionary = village.resident_states[0]
		var friend: Dictionary = village.resident_states[1]
		var traveling := _until(village, func(): return walker.phase == "explore_move")
		_check(traveling, "resident chooses a real free-area walk")
		if not traveling:
			_dispose(village)
			continue
		var original_goal: Vector2 = walker.exploration_target
		var origin: Vector2 = village.resident_nodes[0].position
		# A new neighbor enters from the west clearing, outside the walking line.
		var friend_point := Vector2(2010, 735)
		village.resident_nodes[1].position = friend_point
		friend.merge({"position": friend_point, "phase": "explore_pause", "remaining": 8.0, "exploration_entry": 2015}, true)
		if interruption == "recent":
			walker.encounter_times = {String(friend.id): village.game_seconds}
		var first_observation: float = walker.exploration_observe_at
		_tick(village, 0.05)
		_check(walker.get("exploration_target") == original_goal and not friend.has("exploration_approach_owner"),
			"new arrival does not immediately replace the current goal")
		village.game_seconds = first_observation
		village._tick_resident(0, 0.01)
		if interruption == "recent":
			_check(walker.exploration_target == original_goal and not friend.has("exploration_approach_owner"),
				"cooldown protects a recently greeted friend")
		else:
			_check(walker.has("exploration_approach_peer") and friend.get("exploration_approach_owner") == walker.id
				and walker.exploration_target != original_goal and origin.distance_to(village.resident_nodes[0].position) < 8,
				"the next observation reserves an approach without teleporting")
			if interruption == "job":
				village.live_sessions.on_connection(true)
				village.live_sessions.on_snapshot([])
				village.live_sessions.on_session(_record(1, "running"))
			else:
				OS.set_environment("CHIIKAWA_WEATHER", "rain")
			village._tick_resident(0, 0.01)
			_check(not friend.has("exploration_approach_owner") and not walker.has("exploration_approach_peer")
				and walker.phase != "explore_move" and not friend.has("encounter_times"),
				"%s releases the reserved approach before any greeting" % interruption)
		_dispose(village)
		OS.set_environment("CHIIKAWA_WEATHER", "clear")
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	var failures := checks.filter(func(check: Dictionary): return not check.ok)
	print("IDLE WALK OBSERVATION: %d/%d" % [checks.size() - failures.size(), checks.size()])
	quit(0 if failures.is_empty() else 1)
