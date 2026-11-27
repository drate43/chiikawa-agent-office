extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("ROSTER REMOVAL CLEANUP FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-roster-removal-%d.json" % OS.get_process_id()
	for venue in ["ramen", "pochette"]:
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(path + suffix)
		var village := SCENE.instantiate()
		village.save_path = path
		village.live_bridge_enabled = false
		root.add_child(village)
		village.set_process(false)
		var ids: Array = []
		for state: Dictionary in village.resident_states:
			ids.append(state.id)
		var index := ids.find("kani")
		_check(index > 0 and index < ids.size() - 1, "fixture has residents before and after kani")
		var state: Dictionary = village.resident_states[index]
		state.action = "eat" if venue == "ramen" else "pochette_visit"
		state.phase = "travel"
		state.route = PackedVector2Array([village.resident_nodes[index].position])
		state.route_index = 0
		state.goal_id = 35 if venue == "ramen" else 42
		village.resident_states[index] = state
		village._tick_resident(index, 0.25)
		_check(village.venue_visits.snapshot().get("kani", {}).get("phase", "") == "staying", "kani occupies " + venue)
		village.pochette_visit_requests[index - 1] = true
		village.pochette_visit_requests[index] = true
		village.pochette_visit_requests[index + 1] = true
		var visits_before: Dictionary = village.venue_visits.snapshot()
		_check(not village.remove_resident("chiikawa") and not village.remove_resident("hachiware") and not village.remove_resident("usagi"), "core residents cannot be removed")
		village.pair_session = {"indices": [0, 1]}
		_check(not village.remove_resident("kani") and village.venue_visits.snapshot() == visits_before, "pair rejection preserves reservation")
		village.pair_session.clear()
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		village.live_sessions.on_session({"key": "codex:fixture", "provider": "codex", "sessionId": "fixture", "eventSequence": 1, "lastEvent": "turn_started", "lifecycle": "running", "currentActivity": "coding", "connected": true})
		_check(not village.live_sessions.snapshot().slots.is_empty(), "live lease exists")
		_check(not village.remove_resident("kani") and village.venue_visits.snapshot() == visits_before, "live rejection preserves reservation")
		village.live_sessions.slots.clear()
		village.live_requests.clear()
		_check(village.remove_resident("kani"), "optional resident removed")
		_check(not village.venue_visits.snapshot().has("kani"), "removed resident reservation cleared")
		_check(village.venue_visits.reserve("chiikawa", venue, venue + "_main", 1) == 0, "seat can be reused")
		_check(village.pochette_visit_requests.size() == 2 and village.pochette_visit_requests.has(index - 1) and village.pochette_visit_requests.has(index), "remaining requests reindexed")
		_check(village.resident_states[index - 1].id == ids[index - 1] and village.resident_states[index].id == ids[index + 1], "requests remain with same identities")
		village.queue_free()
		await process_frame
	for removed_role in ["yielding", "passing", "unrelated"]:
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(path + suffix)
		var village := SCENE.instantiate()
		village.save_path = path
		village.live_bridge_enabled = false
		root.add_child(village)
		village.set_process(false)
		var ids: Array = []
		for state: Dictionary in village.resident_states:
			ids.append(state.id)
		var index := ids.find("kani")
		var yielding := index if removed_role == "yielding" else index + 1
		var passing := index if removed_role == "passing" else index + 2
		var yielding_id: String = ids[yielding]
		var passing_id: String = ids[passing]
		for participant in [yielding, passing]:
			var participant_state: Dictionary = village.resident_states[participant]
			participant_state.phase = "travel"
			participant_state.route = PackedVector2Array([village.resident_nodes[participant].position + Vector2(100, 0)])
			participant_state.route_index = 0
			village.resident_nodes[participant].play_action("home", Vector2.DOWN)
		village.resident_states[yielding].phase = "narrow_yield"
		village.narrow_passage_yield = {"index": yielding, "passing": passing, "point": Vector2.ZERO, "clear": Vector2.ZERO, "side": "west", "passing_paused": true}
		_check(village.remove_resident("kani"), "removes resident in " + removed_role + " case")
		if removed_role == "unrelated":
			_check(village.resident_states[village.narrow_passage_yield.index].id == yielding_id and village.resident_states[village.narrow_passage_yield.passing].id == passing_id, "unrelated removal preserves passage identities")
		else:
			_check(village.narrow_passage_yield.is_empty(), "participant removal clears passage")
			var remaining := (yielding if removed_role == "passing" else passing) - 1
			var remaining_id: String = yielding_id if removed_role == "passing" else passing_id
			_check(village.resident_states[remaining].id == remaining_id and village.resident_states[remaining].phase == "travel" and village.resident_nodes[remaining].current_action == "walk", "remaining participant resumes walking")
			var before: Vector2 = village.resident_nodes[remaining].position
			village._tick_resident(remaining, 0.25)
			_check(village.resident_nodes[remaining].position.distance_to(before) > 0.0 and village.resident_nodes[remaining].current_action == "walk", "remaining participant moves while walking")
		village.queue_free()
		await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE ROSTER REMOVAL CLEANUP: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
