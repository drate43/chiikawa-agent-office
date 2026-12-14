extends "res://tests/test_idle_armor_requests_world.gd"


func _run() -> void:
	var village := _spawn()
	preload("res://tests/legacy_neighborhood_fixture.gd").attach(village)
	var passers: Array = village.neighborhood_passers
	_check(passers.size() == 2 and village.background_mobs.size() == 2,
		"two local passers coexist with the two separately cast event mobs")
	_check(not village.live_sessions.connected and village.live_sessions.snapshot().records.is_empty(),
		"the village starts without any active session")
	var before := [village.materials, village.journal.entry_count(), village.resident_states.size(), village.live_requests.size()]
	var stops_seen := [[], []]
	var dwell_after_moving := [false, false]
	var moved := [false, false]
	var stationary := [0.0, 0.0]
	var step_safe := true
	for frame in 200:
		var positions := passers.map(func(actor): return actor.position)
		village.tick_game(0.1)
		for i in passers.size():
			var actor: Node2D = passers[i]
			var distance: float = actor.position.distance_to(positions[i])
			step_safe = step_safe and distance <= actor.travel_speed * 0.1 + 0.01
			if distance > 0.01:
				moved[i] = true
				stationary[i] = 0.0
			elif moved[i]:
				stationary[i] += 0.1
				dwell_after_moving[i] = dwell_after_moving[i] or stationary[i] >= 1.0
			for point: Vector2 in actor.stops:
				if actor.position.distance_to(point) < 0.1 and not stops_seen[i].has(point):
					stops_seen[i].append(point)
	for i in passers.size():
		var actor: Node2D = passers[i]
		_check(actor.visible and actor.sprite.sprite_frames != null and moved[i] and dwell_after_moving[i]
			and stops_seen[i].size() >= 2, "offline passer %d walks to distinct spots and dwells there" % i)
		_check(not village.resident_nodes.has(actor) and not village.temporary_role_view.walking_actors().has(actor),
			"passer %d takes no roster or session slot" % i)
	_check(step_safe and passers[0].position.distance_to(passers[1].position) > 100.0, "both neighborhoods retain separate pedestrian traffic")
	_check(before == [village.materials, village.journal.entry_count(), village.resident_states.size(), village.live_requests.size()],
		"background walking itself does not award anything or create a session")
	_dispose(village)
	print("IDLE NEIGHBORHOOD PASSERS: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)
