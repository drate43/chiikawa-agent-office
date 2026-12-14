extends "res://tests/test_idle_armor_requests_world.gd"

const Picnic := preload("res://scripts/idle_game/idle_guitar_picnic.gd")


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	OS.set_environment("CHIIKAWA_RESIDENT_QWEN", "0")
	var w := _spawn()
	w.set_map_mode("full")
	w.set_physics_process(false)
	w.environment_elapsed_offset = 141.0 - w.game_seconds
	var group := []
	for id: String in Picnic.PARTS:
		var i: int = w.resident_states.find_custom(func(s): return s.id == id)
		group.append(i)
		_idle(w, i)
	var lead: int = group[0]
	var rabbit: int = group[2]
	w.live_requests[rabbit] = {}
	_check(not w.request_guitar_picnic(lead) and w.pair_session.is_empty(), "a work session takes priority over a solo invitation")
	w.live_requests.clear()
	_check(w.request_guitar_picnic(lead), "both friends accept")
	_check(w.pair_session.get("indices", []) == group, "performer and both friends share one outing")
	w.resident_states[rabbit].phase = "act"
	w.pair_session.ready[rabbit] = false
	w._tick_pair_session(STEP)
	_check(w.pair_session.get("phase") == "invited", "the song waits for the third resident")
	w._mark_pair_ready(rabbit)
	_walk(w)
	if w.pair_session.get("phase") == "act":
		_perform(w, group)
		w.live_requests[rabbit] = {}
		w._tick_pair_session(STEP)
		w.live_requests.clear()
		_check(w.pair_session.is_empty() and w.relationships.snapshot().is_empty(), "interruption does not credit a visit")
		_restored(w, group)
	for i: int in group:
		_idle(w, i)
	_check(w._request_pair(rabbit, "friend") and w.pair_session.get("picnic", false), "a friend's visit can also bring all three together")
	_walk(w)
	if w.pair_session.get("phase") == "act":
		_perform(w, group)
		for tick in 60:
			w._tick_pair_session(STEP)
			if w.pair_session.is_empty():
				break
		_restored(w, group)
		_check(w.relationships.snapshot().size() == 3 and w.relationships.snapshot().values().all(func(n): return n == 1), "one visit for each of the three friendships")
		_check(w.memories.firsts.get("friends_greet", []).size() == 3, "the album remembers the three friends")
		_check(w.discovered_scenes.get("friends_greet", 0) == 1, "one scene, not three")
	_dispose(w)
	print("GUITAR PICNIC %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _idle(w: Node, i: int) -> void:
	var a: Node2D = w.resident_nodes[i]
	a.visible = true
	var home: int = w.content.residents[i].home_node
	a.position = w.path_graph.get_point_position(home)
	w.resident_states[i].merge({"phase": "dwell", "action": "rest", "goal_id": home, "position": a.position,
		"last_meal_at": w.game_seconds, "last_rest_at": w.game_seconds}, true)


func _walk(w: Node) -> void:
	for tick in 300:
		w.game_seconds += STEP
		w._tick_pair_session(STEP)
		if w.pair_session.is_empty() or w.pair_session.phase == "act":
			break
	_check(w.pair_session.get("phase") == "act", "all three walk to the meadow")


func _perform(w: Node, group: Array) -> void:
	for tick in 25:
		w.game_seconds += STEP
		w._tick_pair_session(STEP)
	var keys := []
	for i: int in group:
		for other: int in group:
			if other > i:
				_check(w.resident_nodes[i].position.distance_to(w.resident_nodes[other].position) > 94.0, "separate spots")
		keys.append(w.pair_session.get("voices", {}).get(i, {}).get("speaker", {}).get("motion", {}).get("key", ""))
		_check(w.resident_nodes[i].has_node("PairEncounterPose"), "a simultaneous reaction")
	_check(keys == ["guitar", "little_dance", "usagi_dance"], "each participant uses their own animation")


func _restored(w: Node, group: Array) -> void:
	for i: int in group:
		var a: Node2D = w.resident_nodes[i]
		_check(not a.has_node("PairEncounterPose") and a.sprite.self_modulate.a > 0.99, "no lingering pose or invisible actor")
