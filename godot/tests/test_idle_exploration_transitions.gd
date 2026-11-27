extends "res://tests/test_idle_exploration_world.gd"

# Follow-up boundaries only. Parent _run() is never called; its established
# isolated scene/entry-route fixture is reused, without exploration-target injection.

func _greeting(peer_index: int) -> Node:
	var village := _spawn(61)
	var first: Dictionary = village.resident_states[0]
	var peer: Dictionary = village.resident_states[peer_index]
	var center: Vector2 = village.path_graph.get_point_position(61)
	if not _until(village, func(): return first.phase == "explore_pause" and village.resident_nodes[0].position.distance_to(center) > village.EXPLORE_RADIUS * 4.0):
		_check(false, "greeting fixture first explorer clears its entry")
		return village
	village.content.activities.explore_walk.approaches = [61]
	var goal: int = village._choose_goal_id(peer_index, "explore_walk", true)
	_check(goal == 61, "regular goal selector admits greeting peer")
	if goal != 61:
		return village
	var visits := 0
	for count in 100:
		var roll := float(posmod(hash([peer.id, count + 1, 1]), 1000)) / 1000.0
		if roll >= 0.2 and roll < 0.45:
			visits = count
			break
	var actor: Node2D = village.resident_nodes[peer_index]
	var approach: int = village.path_graph.get_point_connections(goal)[0]
	actor.position = center.move_toward(village.path_graph.get_point_position(approach), 12.0)
	peer.merge({"action": "explore_walk", "phase": "travel", "goal_id": goal, "goal": center,
		"position": actor.position, "route": PackedVector2Array([center]), "route_index": 0, "visits": visits}, true)
	for tick in 350:
		if peer.phase == "explore_greeting":
			break
		_tick(village)
		village._tick_resident(peer_index, 0.1)
	_check(first.phase == "explore_greeting" and peer.phase == "explore_greeting",
		"both actors establish greeting after normal entry travel on the same clock")
	return village


func _unchanged(village: Node, before: Array, message: String) -> void:
	_check([village.materials, village.discovered_scenes, village.journal.entry_count()] == before, message)


func _run() -> void:
	var weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _greeting(1)
	var before := [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]
	var positions := [village.resident_nodes[0].position, village.resident_nodes[1].position]
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.preferences["codex:exploration-fixture"] = 1
	village.live_sessions.on_session(_record(1, "running"))
	_check(village.live_requests.has(1), "actual session is assigned to the greeting peer")
	_check(not village.resident_states[0].has("exploration_peer") and not village.resident_states[1].has("exploration_peer"), "peer-side AI clears both greeting references immediately")
	_check([village.resident_nodes[0].position, village.resident_nodes[1].position] == positions, "peer-side AI signal preserves both current coordinates")
	village._tick_resident(1, 0.1)
	_check(village.resident_states[1].phase == "explore_exit" or village.resident_states[1].phase.begins_with("live_"), "AI peer uses exploration exit before normal work route")
	_check(village.pair_session.is_empty() and village.venue_visits.snapshot().is_empty(), "greeting never leaves a pair or venue reservation")
	_unchanged(village, before, "peer AI cancellation grants no life progress")
	observations.append({"case": "peer_ai", "assigned_slot": 1, "phase": village.resident_states[1].phase})
	_dispose(village)

	village = _spawn(61)
	var removable := -1
	for index in village.resident_states.size():
		if village.resident_states[index].id == "shisa":
			removable = index
	_dispose(village)
	village = _greeting(removable)
	before = [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]
	var survivor_position: Vector2 = village.resident_nodes[0].position
	_check(village.remove_resident("shisa"), "greeting peer can leave through normal roster action")
	_check(not village.resident_states[0].has("exploration_peer") and village.resident_states[0].phase == "explore_pause", "departure frees surviving greeting participant")
	_check(village.resident_nodes[0].position == survivor_position and village.resident_nodes.size() == village.resident_states.size(), "departure keeps survivor coordinates and actor/state indices aligned")
	_check(not village.resident_states.any(func(state): return state.get("exploration_peer", "") == "shisa") and not village.venue_visits.snapshot().has("shisa"), "departed peer leaves no greeting or venue reservation")
	var resumed := _until(village, func(): return village.resident_states[0].phase != "explore_pause", 50)
	_check(resumed, "survivor resumes current exploration after peer departure")
	_unchanged(village, before, "peer departure grants no life progress")
	observations.append({"case": "peer_departure", "remaining_cast": village.resident_states.size(), "resumed": resumed})
	_dispose(village)

	village = _spawn(2015)
	_check(_until(village, func(): return village.resident_states[0].phase == "explore_move" and _off_node(village)), "map shrink fixture reaches a real off-node destination route")
	var state_before: Dictionary = village.resident_states[0].duplicate(true)
	var position_before: Vector2 = village.resident_nodes[0].position
	before = [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]
	_check(not village.set_map_mode("base") and village.map_mode == "full", "map shrink is safely refused while explorer is outside base bounds")
	_check(village.resident_states[0] == state_before and village.resident_nodes[0].position == position_before and village.path_graph.has_point(2015), "rejected shrink preserves current route, target, phase and exit graph")
	_tick(village)
	_check(village.resident_nodes[0].position != position_before, "rejected shrink does not freeze ongoing exploration")
	_unchanged(village, before, "map shrink refusal grants no life progress")
	observations.append({"case": "map_shrink", "mode": village.map_mode, "phase": village.resident_states[0].phase})
	_dispose(village)

	for condition in ["rain", "fatigue", "fatigue_full", "meal_full"]:
		OS.set_environment("CHIIKAWA_WEATHER", "clear")
		village = _spawn(61)
		_check(_until(village, func(): return village.resident_states[0].phase == "explore_move" and _off_node(village)), condition + " begins during actual off-node motion")
		before = [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]
		position_before = village.resident_nodes[0].position
		var slots: Array = []
		if condition.ends_with("_full"):
			slots = village.content.activities["eat" if condition == "meal_full" else "rest"].approaches
			for offset in slots.size():
				var index := offset + 2
				var occupied: Dictionary = village.resident_states[index]
				occupied.goal_id = int(slots[offset])
				occupied.action = "eat" if condition == "meal_full" else "rest"
				occupied.phase = "act"
				village.resident_nodes[index].position = village.path_graph.get_point_position(occupied.goal_id)
				occupied.position = village.resident_nodes[index].position
				if condition == "meal_full":
					village.venue_visits.reserve(occupied.id, "ramen", "ramen_main", 1)
					village.venue_visits.arrive(occupied.id)
		if condition == "rain":
			OS.set_environment("CHIIKAWA_WEATHER", "rain")
		else:
			village.resident_states[0]["last_meal_at" if condition == "meal_full" else "last_rest_at"] = village.game_seconds - 500.0
		var reservations: Dictionary = village.venue_visits.snapshot()
		_tick(village)
		_check(village.resident_states[0].phase == "explore_exit", condition + " interrupts in the next actual movement tick")
		_check(position_before.distance_to(village.resident_nodes[0].position) <= float(village.content.residents[0].speed) * 0.1 + 0.01, condition + " keeps current coordinates without snapping")
		var saw_exit := false
		for tick in 150:
			_tick(village)
			saw_exit = saw_exit or village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(61)) <= 1.0
			if not village.resident_states[0].has("exploration_entry"):
				break
		var expected := "rest" if condition == "fatigue" else "home"
		_check(saw_exit and village.resident_states[0].action == expected and not village.resident_states[0].has("exploration_target"), condition + " leaves by designated exit and reselects safe " + expected)
		_check(village.venue_visits.snapshot() == reservations, condition + " neither steals occupied reservations nor creates one early")
		_unchanged(village, before, condition + " transition grants no completed-life rewards")
		observations.append({"case": condition, "exit_seen": saw_exit, "destination": village.resident_states[0].action, "occupied_slots": slots})
		_dispose(village)
	for condition in ["rain", "meal", "rest"]:
		OS.set_environment("CHIIKAWA_WEATHER", "rain" if condition == "rain" else "clear")
		village = _spawn(61)
		var state: Dictionary = village.resident_states[0]
		state.phase = "act"
		state.action = "rest"
		if condition != "rain":
			state["last_meal_at" if condition == "meal" else "last_rest_at"] = village.game_seconds - 500.0
		var selected := {}
		for visits in [0, 1, 2, 3, 4, 7, 11, 16, 23, 31, 47, 63]:
			state.visits = visits
			var action: String = village._choose_next_action(0)
			selected[action] = int(selected.get(action, 0)) + 1
		_check(not selected.has("explore_walk"), condition + " prevents a new exploration visit across fixed selection histories")
		observations.append({"case": "start_guard", "condition": condition, "selected_actions": selected})
		_dispose(village)
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	village = _spawn(2015)
	_tick(village)
	var approach_position: Vector2 = village.resident_nodes[0].position
	var approach_goal: Vector2 = village.path_graph.get_point_position(2015)
	_check(village.resident_states[0].phase == "travel" and approach_position.distance_to(approach_goal) > 1.0, "rain approach fixture is between actual graph connections")
	before = [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]
	OS.set_environment("CHIIKAWA_WEATHER", "rain")
	var reached_connection := false
	var exploration_started := false
	var jumped := false
	for tick in 100:
		var previous: Vector2 = village.resident_nodes[0].position
		_tick(village)
		jumped = jumped or previous.distance_to(village.resident_nodes[0].position) > float(village.content.residents[0].speed) * 0.1 + 0.01
		reached_connection = reached_connection or village.resident_nodes[0].position.distance_to(approach_goal) <= 1.0
		exploration_started = exploration_started or village.resident_states[0].has("exploration_entry")
		if village.resident_states[0].action == "home":
			break
	_check(reached_connection and not exploration_started and village.resident_states[0].action == "home" and not jumped, "rain during approach reaches next graph connection then heads home without exploring or teleporting")
	_unchanged(village, before, "rain diversion of an unfinished visit grants no life reward")
	observations.append({"case": "rain_approach", "connection_seen": reached_connection, "exploration_started": exploration_started, "destination": village.resident_states[0].action})
	_dispose(village)
	OS.set_environment("CHIIKAWA_WEATHER", weather)
	await process_frame
	var failures := checks.filter(func(row): return not row.ok)
	var evidence := "/private/tmp/idle-exploration-transitions-%d.json" % OS.get_process_id()
	var report := FileAccess.open(evidence, FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "observations": observations,
		"scope": "isolated transition fixtures; actual root ticks and session signal; no natural-frequency or visual acceptance"}, "\t"))
	report.close()
	print("IDLE EXPLORATION TRANSITIONS: %s (%d/%d checks); report=%s" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size(), evidence])
	quit(0 if failures.is_empty() else 1)
