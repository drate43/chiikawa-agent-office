extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const STEP := 0.25

var failures := 0
var checks := 0
var serial := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE ARMOR REQUESTS WORLD FAIL: " + message)


func _spawn(path: String = "") -> Node:
	serial += 1
	var village := SCENE.instantiate()
	village.save_path = path if not path.is_empty() else "/private/tmp/idle-armor-world-%d-%d.json" % [OS.get_process_id(), serial]
	village.settings_path = village.save_path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.observing_enabled = true
	village.window_lifecycle.focused = true
	village.placed_props.clear()
	village.pair_session.clear()
	village.pair_action = ""
	for index in village.resident_states.size():
		var state: Dictionary = village.resident_states[index]
		state.phase = "recover"
		state.remaining = 1000.0
		state.action = "home"
		state.goal_id = int(village.content.residents[index].home_node)
		var position: Vector2 = village.path_graph.get_point_position(state.goal_id)
		village.resident_nodes[index].position = position
		state.position = position
	return village


func _dispose(village: Node) -> void:
	var path: String = village.save_path
	village.free()
	for suffix in ["", ".bak", ".tmp", ".cfg"]:
		DirAccess.remove_absolute(path + suffix)


func _tick(village: Node, index: int, delta: float = STEP) -> void:
	village.game_seconds += delta
	village._tick_resident(index, delta)


func _arrive(village: Node, index: int, action: String) -> bool:
	for step in 600:
		var state: Dictionary = village.resident_states[index]
		if state.action != action:
			return false
		if state.phase == "act":
			return true
		_tick(village, index)
	return false


func _request_entries(village: Node, request_id: String) -> Array:
	return village.journal.recent_entries().filter(func(entry: Dictionary): return entry.event_id == request_id)


func _check_completion(staff_id: String, action: String, resident_id: String) -> void:
	var village := _spawn()
	var index: int = village.resident_states.find_custom(func(state: Dictionary): return state.id == resident_id)
	_check(index >= 0, "resident is on the roster: " + resident_id)
	if index < 0:
		_dispose(village)
		return
	var start: Vector2 = village.resident_nodes[index].position
	var base_materials: int = village.materials
	var base_journal: int = village.journal.entry_count()
	var base_meal: float = village.resident_states[index].last_meal_at
	var base_album: Dictionary = village.discovered_scenes.duplicate()
	_check(village.request_armor_visit(index, staff_id), "request is queued: " + staff_id)
	var accepted: Dictionary = village.armor_requests.current(resident_id)
	var request_id: String = accepted.get("request_id", "")
	_check(accepted.get("status") == "accepted" and village.resident_states[index].action == "home", "queuing does not replace current action: " + staff_id)
	_check(not village.request_armor_visit(index, staff_id), "a queued request cannot be repeated: " + staff_id)
	village._schedule_next_action(index)
	var scheduled: Dictionary = village.resident_states[index]
	_check(scheduled.action == action and scheduled.phase == "travel" and scheduled.get("armor_request_id") == request_id \
		and request_id != "" and not scheduled.route.is_empty(), "requested action binds its ID and follows a path: " + staff_id)
	var arrived := _arrive(village, index, action)
	_check(arrived and village.resident_nodes[index].position.distance_to(start) > 1.0, "travel reaches the real activity: " + staff_id)
	_check(village.armor_requests.recent_entries().is_empty() and village.journal.entry_count() == base_journal \
		and village.materials == base_materials and village.discovered_scenes == base_album,
		"acceptance and arrival produce no completion, diary, materials or album entry: " + staff_id)
	if arrived:
		if action == "ramen_help":
			var visits: Dictionary = village.venue_visits.snapshot()
			_check(visits.get(resident_id, {}).get("place_id") == "ramen_helper" \
				and village.venue_visits.reserve("second_helper", "ramen", "ramen_helper", 1) == -1,
				"Shisa takes a dedicated exclusive helper place")
			_check(village.venue_visits.reserve("seated_customer", "ramen", "ramen_main", 1) == 0,
				"the dedicated helper place leaves the customer seat free")
		var remaining: float = village.resident_states[index].remaining
		_tick(village, index, remaining - STEP)
		_check(village.armor_requests.recent_entries().is_empty(), "unfinished activity does not complete the request: " + staff_id)
		_tick(village, index, STEP)
		if action == "work":
			for step in 800:
				if village.resident_states[index].phase == "labor_handoff":
					break
				_tick(village, index, STEP)
		var history: Array = village.armor_requests.recent_entries()
		var next_request: Dictionary = village.armor_requests.current(resident_id)
		_check(history.size() == 1 and history[0].request_id == request_id and history[0].status == "completed" \
			and history[0].action == action and next_request.get("request_id") != request_id,
			"finished action records one completion and retires its request ID: " + staff_id)
		_check(_request_entries(village, request_id).size() == 1, "observed finished action records one request diary entry: " + staff_id)
		_check(village.materials == base_materials + (1 if action == "work" else 0), "only the existing work reward is applied: " + staff_id)
		_check(not village.venue_visits.snapshot().has(resident_id), "completed action releases any venue place: " + staff_id)
		if action == "ramen_help":
			_check(village.resident_states[index].last_meal_at == base_meal and village.discovered_scenes == base_album,
				"helping is separate from eating and adds no album scene")
		if action == "eat":
			_check(village.resident_states[index].last_meal_at > base_meal, "a customer's finished meal updates hunger timing")
		_tick(village, index)
		_check(village.armor_requests.recent_entries().size() == 1 and _request_entries(village, request_id).size() == 1,
			"the next tick does not repeat completion: " + staff_id)
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(village.save_path))
		var saved_entries: Array = saved.get("journal", {}).get("entries", []) if saved is Dictionary else []
		var scene_id: String = village.content.activities[action].get("scene_id", "")
		_check(saved is Dictionary and saved.get("materials") == village.materials \
			and saved.get("discovered_scenes", {}).get(scene_id, 0) == village.discovered_scenes.get(scene_id, 0) \
			and saved_entries.size() == village.journal.entry_count(),
			"the completion save includes materials, album and diary: " + staff_id)
	_dispose(village)


func _check_interruptions() -> void:
	var village := _spawn()
	var start_materials: int = village.materials
	_check(village.request_armor_visit(0, "labor"), "labor request queues before user cancellation")
	village._schedule_next_action(0)
	var arrived := _arrive(village, 0, "work")
	_check(arrived, "labor action starts before user cancellation")
	if arrived:
		var remaining: float = village.resident_states[0].remaining
		var request_id: String = village.armor_requests.current("chiikawa").get("request_id", "")
		_check(village.cancel_armor_request(0, "user"), "user cancels the active labor request")
		for step in int(ceil(remaining / STEP)):
			_tick(village, 0)
		var latest: Array = village.armor_requests.recent_entries()
		_check(latest.size() == 1 and latest[0].status == "cancelled" and latest[0].reason == "user" \
			and _request_entries(village, request_id).is_empty() and village.materials == start_materials,
			"cancelled active labor yields no completion, diary or work reward")
	_dispose(village)

	village = _spawn()
	_check(village.request_armor_visit(0, "ramen"), "ramen request queues before Provider assignment")
	village._schedule_next_action(0)
	arrived = _arrive(village, 0, "eat")
	_check(arrived, "ramen action starts before Provider assignment")
	if arrived:
		var remaining: float = village.resident_states[0].remaining
		var request_id: String = village.armor_requests.current("chiikawa").get("request_id", "")
		var last_meal: float = village.resident_states[0].last_meal_at
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		village.live_sessions.on_session({"key": "codex:armor-fixture", "provider": "codex", "sessionId": "armor-fixture",
			"eventSequence": 1, "lastEvent": "turn_started", "lifecycle": "running", "currentActivity": "coding",
			"connected": true, "taskProgress": {"startedAt": 1}})
		var latest: Array = village.armor_requests.recent_entries()
		_check(village.live_requests.has(0) and latest.size() == 1 and latest[0].reason == "actual_session" \
			and not village.venue_visits.snapshot().has("chiikawa"), "Provider control interrupts the request and releases the seat")
		for step in int(ceil(remaining / STEP)):
			_tick(village, 0)
		_check(village.armor_requests.recent_entries().size() == 1 and _request_entries(village, request_id).is_empty() \
			and village.resident_states[0].last_meal_at == last_meal, "interrupted ramen action never counts as a meal")
	_dispose(village)


func _check_reload() -> void:
	var village := _spawn()
	_check(village.request_armor_visit(0, "pochette"), "shop request queues and writes a save")
	var request: Dictionary = village.armor_requests.current("chiikawa")
	village._schedule_next_action(0)
	_check(_arrive(village, 0, "pochette_visit"), "shop visit is in progress when saved")
	village._save_game()
	var path: String = village.save_path
	village.free()
	village = _spawn(path)
	var history: Array = village.armor_requests.recent_entries()
	_check(village.armor_requests.current("chiikawa").is_empty() and history.size() == 1 \
		and history[0].request_id == request.get("request_id") and history[0].status == "cancelled" and history[0].reason == "restart",
		"loading the real save file turns the pending request into one interruption")
	_check(not village.resident_states[0].has("armor_request_id") \
		and _request_entries(village, request.get("request_id", "")).is_empty(), "restart does not resume the action or journal completion")
	_dispose(village)


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	_check_completion("labor", "work", "chiikawa")
	_check_completion("pochette", "pochette_visit", "chiikawa")
	_check_completion("ramen", "eat", "chiikawa")
	_check_completion("ramen_help", "ramen_help", "shisa")
	_check_interruptions()
	_check_reload()
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	print("IDLE ARMOR REQUESTS WORLD %s (%d checks)" % ["PASS" if failures == 0 else "%d FAIL" % failures, checks])
	quit(0 if failures == 0 else 1)
