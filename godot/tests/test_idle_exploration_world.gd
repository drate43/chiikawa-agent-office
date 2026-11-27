extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var checks: Array[Dictionary] = []
var observations: Array[Dictionary] = []
var serial := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks.append({"ok": ok, "message": message})
	if not ok:
		push_error("EXPLORATION WORLD FAIL: " + message)


func _spawn(entry: int, visits: int = 0) -> Node:
	serial += 1
	var village := SCENE.instantiate()
	village.save_path = "/private/tmp/idle-exploration-world-%d-%d.json" % [OS.get_process_id(), serial]
	village.settings_path = village.save_path + ".cfg"
	village.live_bridge_enabled = false
	village.initial_map_mode = "full"
	root.add_child(village)
	village.set_process(false)
	village.materials = 5
	village.game_seconds = 0.0
	village.last_friend_time = 0.0
	village.pair_session.clear()
	for index in village.resident_states.size():
		var state: Dictionary = village.resident_states[index]
		state.phase = "recover"
		state.remaining = 1000.0
		state.last_meal_at = 0.0
		state.last_rest_at = 0.0
	var previous: int = village.path_graph.get_point_connections(entry)[0]
	var actor: Node2D = village.resident_nodes[0]
	var state: Dictionary = village.resident_states[0]
	actor.position = village.path_graph.get_point_position(previous)
	state.position = actor.position
	state.action = "explore_walk"
	state.phase = "travel"
	state.goal_id = entry
	state.goal = village.path_graph.get_point_position(entry)
	state.route = PackedVector2Array([state.goal])
	state.route_index = 0
	state.visits = visits
	actor.play_action("walk", state.goal - actor.position)
	return village


func _dispose(village: Node) -> void:
	var path: String = village.save_path
	village.free()
	for suffix in ["", ".bak", ".tmp", ".cfg"]:
		DirAccess.remove_absolute(path + suffix)


func _tick(village: Node, delta: float = 0.1) -> void:
	village.game_seconds += delta
	village._tick_resident(0, delta)


func _until(village: Node, predicate: Callable, limit: int = 800) -> bool:
	for step in limit:
		if predicate.call():
			return true
		_tick(village)
	return predicate.call()


func _off_node(village: Node) -> bool:
	var point: Vector2 = village.resident_nodes[0].position
	return point.distance_to(village.path_graph.get_point_position(village.path_graph.get_closest_point(point))) > 2.0


func _record(sequence: int, lifecycle: String) -> Dictionary:
	return {"key": "codex:exploration-fixture", "provider": "codex", "sessionId": "exploration-fixture",
		"eventSequence": sequence, "lastEvent": "turn_started" if lifecycle == "running" else "turn_completed",
		"lifecycle": lifecycle, "currentActivity": "coding", "connected": true,
		"taskProgress": {"startedAt": 1}}


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for entry in [61, 2015, 2016, 2049, 2050]:
		var village := _spawn(entry)
		var started := false
		var moved := false
		var paused := false
		var exited := false
		var max_choices := 0
		var lane_zero := true
		var visits_at_start := -1
		for step in 600:
			_tick(village)
			var state: Dictionary = village.resident_states[0]
			if String(state.phase).begins_with("explore_"):
				if not started:
					visits_at_start = int(state.visits)
				started = true
				max_choices = maxi(max_choices, int(state.exploration_choices))
				lane_zero = lane_zero and village.resident_nodes[0].walking_lane_offset == Vector2.ZERO
				moved = moved or (state.phase == "explore_move" and _off_node(village))
				paused = paused or (state.phase == "explore_pause" and _off_node(village))
			elif started:
				exited = true
				break
		_check(started and moved and paused, "entry %d reaches a self-selected off-node point and pauses" % entry)
		_check(exited and max_choices >= 2 and max_choices <= 3, "entry %d reconsiders within a bounded episode" % entry)
		_check(lane_zero, "entry %d local exploration has zero walking-lane offset" % entry)
		_check(not village.resident_states[0].has("exploration_entry") and village.resident_states[0].visits == visits_at_start,
			"entry %d ends one episode without another completion or same-visit reentry" % entry)
		observations.append({"case": "episode", "entry": entry, "moved": moved, "paused": paused, "exited": exited,
			"choices": max_choices, "final_phase": village.resident_states[0].phase, "final_action": village.resident_states[0].action})
		_dispose(village)
	var village := _spawn(61)
	var entry_point: Vector2 = village.path_graph.get_point_position(61)
	var reached := _until(village, func(): return village.resident_states[0].phase == "explore_move" and village.resident_nodes[0].position.distance_to(entry_point) > 20.0)
	_check(reached, "AI fixture reaches real off-node movement without target injection")
	if reached:
		var before: Vector2 = village.resident_nodes[0].position
		var old_target: Vector2 = village.resident_states[0].exploration_target
		var resources := [village.materials, village.discovered_scenes.duplicate(true), village.resident_states[0].visits]
		var other_position: Vector2 = village.resident_nodes[1].position
		village.resident_nodes[1].position = entry_point
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		village.live_sessions.on_session(_record(1, "running"))
		_check(village.live_requests.has(0) and village.resident_nodes[0].position == before, "actual session signal preserves off-node coordinates")
		var min_distance := INF
		var last_position: Vector2 = before
		var stationary_ticks := 0
		for tick in 50:
			_tick(village)
			var point: Vector2 = village.resident_nodes[0].position
			min_distance = minf(min_distance, point.distance_to(entry_point))
			if point == last_position:
				stationary_ticks += 1
			last_position = point
		_check(village.resident_states[0].phase == "explore_exit" and min_distance > village.EXPLORE_RADIUS * 2 and stationary_ticks > 10,
			"occupied exit waits without crossing the blocking actor")
		village.resident_nodes[1].position = other_position
		var exit_seen := false
		var max_jump := 0.0
		for tick in 1600:
			var previous: Vector2 = village.resident_nodes[0].position
			_tick(village)
			max_jump = maxf(max_jump, previous.distance_to(village.resident_nodes[0].position))
			exit_seen = exit_seen or village.resident_nodes[0].position.distance_to(entry_point) <= 1.0
			if village.resident_states[0].phase == "live_act":
				break
		_check(exit_seen and village.resident_states[0].phase == "live_act", "unblocked actor uses designated exit before actual work")
		_check(max_jump <= float(village.content.residents[0].speed) * 0.1 + 0.01, "exit and live transition never teleport")
		_check([village.materials, village.discovered_scenes, village.resident_states[0].visits] == resources, "AI preemption adds no life completion or rewards")
		var live_position: Vector2 = village.resident_nodes[0].position
		village.resident_states[0].last_meal_at = village.game_seconds - 500.0
		village.resident_states[0].last_rest_at = village.game_seconds
		village.live_sessions.on_session(_record(2, "completed"))
		_check(village.resident_nodes[0].position == live_position, "live completion starts from current position")
		_until(village, func(): return not village.live_requests.has(0), 50)
		_check(village.resident_states[0].action == "eat" and not village.resident_states[0].has("exploration_target"), "live return reconsiders hunger instead of old exploration target")
		observations.append({"case": "live_interrupt", "exit_min_distance": min_distance, "stationary_ticks": stationary_ticks,
			"exit_seen": exit_seen, "max_jump": max_jump, "old_target": str(old_target), "return_action": village.resident_states[0].action})
	_dispose(village)
	village = _spawn(2015)
	reached = _until(village, func(): return village.resident_states[0].phase == "explore_move")
	_check(reached, "moving obstacle fixture enters exploration")
	if reached:
		var target: Vector2 = village.resident_states[0].exploration_target
		var other_position: Vector2 = village.resident_nodes[1].position
		village.resident_nodes[1].position = target
		var stopped := _until(village, func(): return village.resident_states[0].phase == "explore_pause", 100)
		_check(stopped and village.resident_nodes[0].position.distance_to(target) > village.EXPLORE_RADIUS * 2, "new obstacle stops movement before overlap")
		village.resident_nodes[1].position = other_position
		var finished := _until(village, func(): return not String(village.resident_states[0].phase).begins_with("explore_"), 400)
		_check(finished, "obstacle removal resumes bounded decisions without endless oscillation")
	_dispose(village)
	village = _spawn(61)
	reached = _until(village, func(): return village.resident_states[0].phase == "explore_move" and _off_node(village))
	_check(reached, "urgent need fixture reaches an actual off-node position")
	if reached:
		var choice_count: int = village.resident_states[0].exploration_choices
		var point: Vector2 = village.resident_nodes[0].position
		village.resident_states[0].last_meal_at = village.game_seconds - 500.0
		village.resident_states[0].last_rest_at = village.game_seconds
		var exiting := _until(village, func(): return village.resident_states[0].phase == "explore_exit", 100)
		_check(exiting and village.resident_states[0].exploration_choices == choice_count, "urgent hunger exits at next decision without selecting another exploration target")
		var at_exit := false
		for tick in 100:
			_tick(village)
			at_exit = at_exit or village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(61)) <= 1.0
			if not village.resident_states[0].has("exploration_entry"):
				break
		_check(at_exit and village.resident_states[0].action == "eat", "urgent hunger leaves through designated exit then chooses food")
		observations.append({"case": "urgent_need", "from": str(point), "exit_seen": at_exit,
			"return_action": village.resident_states[0].action, "choices": village.resident_states[0].exploration_choices})
	_dispose(village)
	# Existing 2012 -> 2016 -> 2044 road crosses this exploration entry.
	# Pick a completed-visit count yielding a normal first pause; never inject a target.
	var pause_visits := -1
	for count in 100:
		var roll := float(posmod(hash(["chiikawa", count + 1, 1]), 1000)) / 1000.0
		if roll < 0.2:
			pause_visits = count
			break
	_check(pause_visits >= 0, "deterministic visit history offers a real entry pause")
	village = _spawn(2016, pause_visits)
	reached = _until(village, func(): return village.resident_states[0].phase == "explore_pause")
	_check(reached, "road fixture reaches a normal paused exploration episode")
	if reached:
		var center: Vector2 = village.resident_nodes[0].position
		_check(village._explorer_blocks_step(1, center + Vector2(-5, 0), center + Vector2(10, 0)), "overlapping travel must not cross through explorer even if endpoint is farther")
		_check(not village._explorer_blocks_step(1, center + Vector2(-5, 0), center + Vector2(-10, 0)), "overlapping travel may separate outward")
		var entry: Vector2 = village.path_graph.get_point_position(2016)
		var approach: Vector2 = village.path_graph.get_point_position(2012)
		var passer: Dictionary = village.resident_states[1]
		var start := entry.move_toward(approach, 40.0)
		passer.action = "event_walk"
		passer.phase = "travel"
		passer.goal_id = 2044
		passer.goal = village.path_graph.get_point_position(2044)
		passer.route = PackedVector2Array([entry, passer.goal])
		passer.route_index = 0
		passer.position = start
		village.resident_nodes[1].position = start
		village.resident_nodes[1].play_action("walk", entry - start)
		var min_distance := INF
		var waited := false
		var resumed := false
		var closest := {}
		var active_min_distance := INF
		var visual_min_distance := INF
		var protected_min_distance := INF
		var protected_closest := {}
		var unprotected_visual_min := INF
		# Allow the resident to finish a variable-length pause and clear the entry.
		for tick in 180:
			_tick(village)
			var before: Vector2 = village.resident_nodes[1].position
			village._tick_resident(1, 0.1)
			var after: Vector2 = village.resident_nodes[1].position
			var distance: float = after.distance_to(village.resident_nodes[0].position)
			var explorer_foot: Vector2 = village.resident_nodes[0].position + village.resident_nodes[0].walking_lane_offset
			var passer_foot: Vector2 = after + village.resident_nodes[1].walking_lane_offset
			visual_min_distance = minf(visual_min_distance, explorer_foot.distance_to(passer_foot))
			if distance < min_distance:
				min_distance = distance
				closest = {"tick": tick, "explorer_phase": village.resident_states[0].phase,
					"exploration_entry": village.resident_states[0].get("exploration_entry", -1),
					"footprint_entry": village.resident_states[0].get("exploration_footprint_entry", -1),
					"explorer_position": str(village.resident_nodes[0].position), "passer_position": str(after),
					"explorer_route": str(village.resident_states[0].route), "passer_route": str(passer.route),
					"explorer_lane": str(village.resident_nodes[0].walking_lane_offset), "passer_lane": str(village.resident_nodes[1].walking_lane_offset),
					"explorer_foot": str(explorer_foot), "passer_foot": str(passer_foot),
					"foot_distance": explorer_foot.distance_to(passer_foot), "passer_phase": passer.phase,
					"passer_has_exploration_entry": passer.has("exploration_entry")}
			if village.resident_states[0].has("exploration_entry"):
				active_min_distance = minf(active_min_distance, distance)
			if village.resident_states[0].has("exploration_entry") or village.resident_states[0].has("exploration_footprint_entry"):
				if distance < protected_min_distance:
					protected_min_distance = distance
					protected_closest = {"tick": tick, "phase": village.resident_states[0].phase,
						"entry": village.resident_states[0].get("exploration_entry", -1),
						"footprint_entry": village.resident_states[0].get("exploration_footprint_entry", -1),
						"explorer_position": str(village.resident_nodes[0].position), "passer_position": str(after),
						"explorer_foot": str(explorer_foot), "passer_foot": str(passer_foot),
						"foot_distance": explorer_foot.distance_to(passer_foot)}
			else:
				unprotected_visual_min = minf(unprotected_visual_min, explorer_foot.distance_to(passer_foot))
			if before == after and passer.phase == "travel":
				waited = true
			elif waited and before != after:
				resumed = true
		_check(active_min_distance > village.EXPLORE_RADIUS * 2.0, "ordinary graph traveler never overlaps while exploration owns the area")
		_check(waited and resumed, "ordinary traveler waits for explorer then resumes existing road")
		_check(protected_min_distance > village.EXPLORE_RADIUS * 2.0, "entry handoff retains logical clearance throughout footprint protection")
		observations.append({"case": "existing_road", "route": [2012, 2016, 2044], "visits": pause_visits,
			"min_distance": min_distance, "active_min_distance": active_min_distance, "visual_min_distance": visual_min_distance,
			"protected_min_distance": protected_min_distance, "protected_closest": protected_closest, "unprotected_visual_min": unprotected_visual_min, "closest": closest, "waited": waited, "resumed": resumed,
			"explorer_phase": village.resident_states[0].phase, "passer_phase": passer.phase})
	_dispose(village)
	var greeting_visits := 0
	for count in 100:
		var roll := float(posmod(hash(["hachiware", count + 1, 1]), 1000)) / 1000.0
		if roll >= 0.2 and roll < 0.45:
			greeting_visits = count
			break
	village = _spawn(61)
	var first: Dictionary = village.resident_states[0]
	var second: Dictionary = village.resident_states[1]
	var center: Vector2 = village.path_graph.get_point_position(61)
	var entry_clear := func() -> bool:
		return first.phase == "explore_pause" and village.resident_nodes[0].position.distance_to(center) > village.EXPLORE_RADIUS * 4.0
	_check(_until(village, entry_clear),
		"the first explorer leaves the shared entry via its normal movement")
	village.content.activities.explore_walk.approaches = [61]
	var goal: int = village._choose_goal_id(1, "explore_walk", true)
	_check(goal == 61, "the regular destination selector admits a second resident after the entry clears")
	var resources_before: int = village.materials
	var journal_before: int = village.journal.entry_count()
	if goal == 61:
		var passer: Node2D = village.resident_nodes[1]
		second.action = "explore_walk"
		second.phase = "travel"
		second.goal_id = goal
		second.goal = center
		var approach: int = village.path_graph.get_point_connections(goal)[0]
		passer.position = center.move_toward(village.path_graph.get_point_position(approach), 12.0)
		second.position = passer.position
		second.route = PackedVector2Array([center])
		second.route_index = 0
		second.visits = greeting_visits
		for step in 350:
			if second.phase == "explore_greeting":
				break
			_tick(village)
			village._tick_resident(1, 0.1)
	_check(first.phase == "explore_greeting" and second.phase == "explore_greeting"
		and first.get("exploration_peer") == second.id and second.get("exploration_peer") == first.id,
		"the second resident reaches the first and chooses a reciprocal greeting")
	journal_before = village.journal.entry_count()
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session(_record(1, "running"))
	_check(not first.has("exploration_peer") and not second.has("exploration_peer")
		and second.phase == "explore_pause", "actual session signal releases both sides of the greeting immediately")
	_tick(village)
	_check(first.phase == "explore_exit" or first.phase.begins_with("live_"), "the assigned resident exits toward work")
	_check(village.materials == resources_before and village.journal.entry_count() == journal_before,
		"greeting interruption creates no reward or completed event")
	_dispose(village)
	village = _spawn(61)
	village.restoration_stage = village.content.restoration.stage_costs.size()
	var shade_slots: Array = village.content.activities.rain_shelter.approaches
	var seeker: Node2D = village.resident_nodes[0]
	seeker.position = village.path_graph.get_point_position(int(shade_slots[0]))
	_check(village._rain_destination(0) == "rain_shelter", "restored nearby shade is a viable rain destination")
	for slot in range(shade_slots.size()):
		village.resident_states[slot + 1].goal_id = int(shade_slots[slot])
	_check(village._rain_destination(0) == "home", "a full shelter sends the resident home")
	for slot in range(shade_slots.size()):
		village.resident_states[slot + 1].goal_id = -1
	village._schedule_next_action(0, "rain_shelter")
	village._request_pair(1, "shared_shade")
	_check(village.pair_session.is_empty(), "a shelter visitor holds the shared seats against new pair invitations")
	var before_shelter: int = village.materials
	var was_recorded := _until(village, func(): return village.journal.recent_entries(15).any(func(row): return row.action == "rain_shelter"))
	_check(was_recorded and village.materials == before_shelter and not village.discovered_scenes.has("shared_shade"),
		"rain refuge records the completed activity without claiming the pair reward")
	_dispose(village)
	await process_frame
	var failures := checks.filter(func(row): return not row.ok)
	var evidence := "/private/tmp/idle-exploration-world-%d-report.json" % OS.get_process_id()
	var report := FileAccess.open(evidence, FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "observations": observations,
		"scope": "isolated native scene, actual live-session signal fixtures, no target coordinate injection"}, "\t"))
	report.close()
	print("IDLE EXPLORATION WORLD: %s (%d/%d checks); report=%s" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size(), evidence])
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	quit(0 if failures.is_empty() else 1)
