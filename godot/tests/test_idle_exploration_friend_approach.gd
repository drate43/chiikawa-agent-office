extends "res://tests/test_idle_exploration_world.gd"


# Only the existing road starting position and deterministic choice seed are fixtures.
# Both residents then travel and make decisions on the same game clock.
func _approaching(entry: int, peer_index: int = 1) -> Node:
	var village := _spawn(entry)
	var center: Vector2 = village.path_graph.get_point_position(entry)
	var first: Dictionary = village.resident_states[0]
	_check(_until(village, func(): return first.phase == "explore_pause" and \
		village.resident_nodes[0].position.distance_to(center) > 32.0), "first resident walks into the clearing")
	village.content.activities.explore_walk.approaches = [entry]
	_check(village._choose_goal_id(peer_index, "explore_walk", true) == entry, "regular selector admits the second resident")
	var peer: Dictionary = village.resident_states[peer_index]
	var visits := 0
	for count in 100:
		var roll := float(posmod(hash([peer.id, count + 1, 1]), 1000)) / 1000.0
		if roll >= 0.2 and roll < 0.45:
			visits = count
			break
	var actor: Node2D = village.resident_nodes[peer_index]
	var previous: int = village.path_graph.get_point_connections(entry)[0]
	actor.position = center.move_toward(village.path_graph.get_point_position(previous), 12.0)
	peer.merge({"action": "explore_walk", "phase": "travel", "goal_id": entry, "goal": center,
		"position": actor.position, "route": PackedVector2Array([center]), "route_index": 0, "visits": visits}, true)
	for step in 350:
		_tick(village)
		village._tick_resident(peer_index, 0.1)
		if peer.has("exploration_approach_peer"):
			break
	_check(peer.has("exploration_approach_peer") and first.get("exploration_approach_owner") == peer.id,
		"real decisions reserve an approach after actual entry travel")
	return village


func _free(village: Node) -> bool:
	return not village.resident_states.any(func(state: Dictionary):
		return state.has("exploration_approach_peer") or state.has("exploration_approach_owner"))


func _wealth(village: Node) -> Array:
	return [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count(),
		village.resident_states[0].get("last_companion", "")]


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for entry in [61, 2015]:
		var village := _approaching(entry)
		var first: Dictionary = village.resident_states[0]
		var peer: Dictionary = village.resident_states[1]
		var start: Vector2 = village.resident_nodes[1].position
		var waiting: Vector2 = village.resident_nodes[0].position
		var before := _wealth(village)
		_check(peer.phase == "explore_move" and first.phase == "explore_pause", "approach does not greet remotely")
		_check(not first.has("encounter_times") and not peer.has("encounter_times"), "approach does not consume encounter cooldown")
		_check(not village._begin_exploration_approach(2, 0), "reserved friend rejects a third participant")
		var minimum := 1000.0
		var maximum_step := 0.0
		for step in 150:
			var old: Vector2 = village.resident_nodes[1].position
			_tick(village)
			village._tick_resident(1, 0.1)
			maximum_step = maxf(maximum_step, old.distance_to(village.resident_nodes[1].position))
			minimum = minf(minimum, village.resident_nodes[0].position.distance_to(village.resident_nodes[1].position))
			if peer.phase == "explore_greeting":
				break
		var separation: float = village.resident_nodes[0].position.distance_to(village.resident_nodes[1].position)
		_check(peer.phase == "explore_greeting" and first.phase == "explore_greeting", "physical arrival starts reciprocal greeting")
		_check(start.distance_to(village.resident_nodes[1].position) > 1.0 and maximum_step <= float(village.content.residents[1].speed) * 0.1 + 0.01, "friend approach walks without teleporting")
		_check(waiting == village.resident_nodes[0].position and minimum > 16.0 and separation <= 26.0, "waiting friend stays put and feet never overlap")
		_check(_free(village) and first.get("encounter_times", {}).has(peer.id), "arrival releases approach reservation and records actual encounter")
		_check(_wealth(village) == before, "greeting leaves materials album diary and companion unchanged")
		observations.append({"case": "arrival", "entry": entry, "separation": separation, "minimum": minimum, "maximum_step": maximum_step})
		_dispose(village)

	for assigned in [0, 1]:
		var village := _approaching(2015)
		for frame in 12:
			village._tick_resident(1, 1.0 / 60.0)
			_tick(village, 1.0 / 60.0)
			if village.resident_nodes[1].position.distance_to(village.path_graph.get_point_position(2015)) > 1.0:
				break
		_check(village.resident_states[1].has("exploration_approach_peer") and \
			village.resident_nodes[1].position.distance_to(village.path_graph.get_point_position(2015)) > 1.0,
			"approaching friend physically leaves entry before AI interruption")
		var before := _wealth(village)
		var positions := [village.resident_nodes[0].position, village.resident_nodes[1].position]
		var cancelled_deadline: float = village.resident_states[1].exploration_approach_until
		var cancelled_choice: int = village.resident_states[1].exploration_choices
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		village.live_sessions.preferences["codex:exploration-fixture"] = assigned
		village.live_sessions.on_session(_record(1, "running"))
		_check(village.live_requests.has(assigned) and _free(village), "actual AI signal immediately frees both approach reservations")
		_check(positions == [village.resident_nodes[0].position, village.resident_nodes[1].position], "AI signal preserves current coordinates")
		village._tick_resident(assigned, 0.1)
		var ai_state: Dictionary = village.resident_states[assigned]
		observations.append({"case": "ai", "assigned": assigned, "phase": ai_state.phase,
			"entry": ai_state.get("exploration_entry", -1), "node": ai_state.get("node_id", -1)})
		_check(ai_state.phase == "explore_exit" or (not ai_state.has("exploration_entry") and ai_state.phase.begins_with("live_")), "AI takes the designated exit from current position")
		village.live_sessions.on_session(_record(2, "completed"))
		for step in 150:
			_tick(village)
			village._tick_resident(1, 0.1)
			if not village.live_requests.has(assigned):
				break
		observations.append({"case": "terminal_release", "assigned": assigned, "time": village.game_seconds,
			"live_requests": village.live_requests.duplicate(true),
			"states": [village.resident_states[0].duplicate(true), village.resident_states[1].duplicate(true)]})
		# Release may resume life and start a new choice in the same tick. The old
		# reservation was already proven absent at the actual assignment signal.
		var source: Dictionary = village.resident_states[1]
		var renewed: bool = source.get("exploration_approach_peer", "") == village.resident_states[0].id \
			and village.resident_states[0].get("exploration_approach_owner", "") == source.id \
			and int(source.exploration_choices) > cancelled_choice \
			and float(source.get("exploration_approach_until", 0.0)) > cancelled_deadline
		_check(not village.live_requests.has(assigned) and (_free(village) or renewed),
			"terminal release clears AI and retains only a newly chosen reciprocal approach, if any")
		_check(_wealth(village) == before, "AI interruption grants no life rewards")
		_dispose(village)

	var village := _approaching(2015)
	village._tick_resident(1, 0.05)
	_tick(village, 0.05)
	var before := _wealth(village)
	OS.set_environment("CHIIKAWA_WEATHER", "rain")
	_tick(village)
	village._tick_resident(1, 0.1)
	observations.append({"case": "rain", "states": [village.resident_states[0].duplicate(true), village.resident_states[1].duplicate(true)]})
	_check(_free(village) and [0, 1].all(func(index: int): return village.resident_states[index].phase == "explore_exit" or \
		(not village.resident_states[index].has("exploration_entry") and village.resident_states[index].action in ["home", "rain_shelter"])), "rain cancels approach and sends both residents to safe exits")
	_check(_wealth(village) == before, "rain cancellation grants no life rewards")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	_dispose(village)

	village = _approaching(2015)
	var target: Vector2 = village.resident_states[1].exploration_target
	village.resident_nodes[2].position = target
	_tick(village)
	village._tick_resident(1, 0.1)
	_tick(village)
	village._tick_resident(1, 0.1)
	_check(_free(village) and not village.resident_states[1].has("encounter_times"), "occupied approach destination cancels without a phantom greeting")
	_dispose(village)

	village = _spawn(2015)
	# Furuhonya and Chiikawa can greet in passing without a standing invitation.
	var removable: int = village.resident_states.find_custom(func(state): return state.id == "kani")
	_check(removable >= 0 and village.relationships.can_invite("chiikawa", "kani", "greet")
		and not village.relationships.can_invite("chiikawa", "kani", "friend"), "departure fixture uses a greeting-only pair")
	_dispose(village)
	village = _approaching(2015, removable)
	before = _wealth(village)
	var survivor: Vector2 = village.resident_nodes[0].position
	_check(village.remove_resident("kani"), "approaching optional resident can leave through roster control")
	_check(_free(village) and village.resident_nodes[0].position == survivor and \
		village.resident_states[0].phase == "explore_pause", "departure frees waiting friend at their current position")
	_check(_wealth(village) == before, "departure does not invent a completed encounter or reward")
	_dispose(village)

	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	var failures := checks.filter(func(check: Dictionary): return not check.ok)
	var path := "/private/tmp/idle-exploration-friend-approach-%d.json" % OS.get_process_id()
	var report := FileAccess.open(path, FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "observations": observations, "passed": checks.size() - failures.size(), "total": checks.size()}, "\t"))
	report.close()
	print("IDLE FRIEND APPROACH: %s (%d/%d); report=%s" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size(), path])
	quit(0 if failures.is_empty() else 1)
