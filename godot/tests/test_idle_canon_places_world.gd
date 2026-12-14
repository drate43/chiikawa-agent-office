extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const STEP := 0.25
const VISITS := ["bookshop_visit", "exam_study"]
const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")

var failures := 0
var checks := 0
var serial := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for mode: String in ["base", "east", "full"]:
		var village := _spawn(mode)
		_check(village.map_mode == mode and village.resident_states.size() == 8, "eight-resident scene loads in " + mode)
		for index in VISITS.size():
			_check_place(village, VISITS[index], index)
		if mode == "full":
			_check_save(village)
		else:
			_dispose(village)
	_check_interruptions()
	_check_study_and_temporary_arrivals()
	print("IDLE CANON PLACES WORLD %s (%d checks)" % ["PASS" if failures == 0 else "%d FAIL" % failures, checks])
	quit(0 if failures == 0 else 1)


func _spawn(mode: String, path: String = "") -> Node:
	serial += 1
	var village := SCENE.instantiate()
	village.initial_map_mode = mode
	village.save_path = path if not path.is_empty() else "/private/tmp/idle-canon-world-%d-%d.json" % [OS.get_process_id(), serial]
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


func _check_place(village: Node, action: String, index: int) -> void:
	var place: Dictionary = village.canon_places.place(action)
	var shape: Array = place.footprint
	var footprint := Rect2(shape[0], shape[1], shape[2], shape[3])
	var endpoint: int = int(place.spur.back().id)
	_check(village.path_graph.has_point(endpoint) and footprint in village._exploration_blockers(),
		"real map contains the destination node and treats the building as an obstacle: " + action)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = village.get_viewport().get_canvas_transform() * footprint.get_center()
	village._unhandled_input(click)
	click.pressed = false
	village._unhandled_input(click)
	_check(village.venue_panel.visible and village.venue_selector.selected == village.resident_states.size() + 3 + index \
		and village.venue_caption.text == place.title and village.pochette_request_row.visible,
		"clicking the building opens its own place and resident buttons: " + action)
	var expected_preview: Texture2D = village.venue_panel.facility_plate(action) if action == "bookshop_visit" else village.canon_places.yard_preview
	_check(village.venue_image.visible and expected_preview != null and village.venue_image.texture == expected_preview,
		"place opens its own art preview: " + action)
	_check(not village.venue_panel.outdoor_guest.visible, "No visitor before arrival: " + action)
	var origin: Vector2 = village.resident_nodes[index].position
	var before_materials: int = village.materials
	var before_album: Dictionary = village.discovered_scenes.duplicate()
	var before_diary := _entries(village, action)
	village.pochette_request_row.get_child(index).pressed.emit()
	var resident_id: String = village.resident_states[index].id
	_check(village.place_visit_requests.get(resident_id) == action and village.resident_states[index].action == "home",
		"resident button queues a visit while the current action stays active: " + action)
	village._schedule_next_action(index)
	var routed: Dictionary = village.resident_states[index]
	_check(routed.phase == "travel" and routed.action == action and routed.goal_id == endpoint \
		and not village.place_visit_requests.has(resident_id), "scheduler consumes the request and uses the real destination: " + action)
	var obstacles: Array = village.canon_places.blocking_rects()
	obstacles.append(Rect2(304, 548.46, 170, 81))
	var route_distance := _walk_clear(village, index, action, obstacles)
	_check(route_distance > 40.0 and origin.distance_to(village.resident_nodes[index].position) > 40.0,
		"resident walks from home to the new stop without cutting through book stalls or work furniture: " + action)
	if route_distance <= 0.0:
		return
	_check(village.resident_nodes[index].position.distance_to(village.path_graph.get_point_position(endpoint)) <= 1.0 \
		and village.resident_nodes[index].current_action == place.actor_action and _entries(village, action) == before_diary,
		"actual arrival starts the place action before any diary entry: " + action)
	village._update_venue_staff()
	var pose: AnimatedSprite2D = village.resident_nodes[index].sprite
	var guest: Sprite2D = village.venue_panel.outdoor_guest
	_check(guest.visible and guest.texture.get_height() == 512 and guest.frame == pose.frame
		and guest.texture.resource_path.ends_with("/%s/%s.png" % [resident_id, pose.animation]),
		"The open view follows the current reading frame: " + action)
	var length: float = village.resident_states[index].remaining
	_tick(village, index, length - STEP)
	_check(_entries(village, action) == before_diary, "partial place activity is not recorded: " + action)
	_tick(village, index)
	var after_diary := _entries(village, action)
	_check(after_diary.size() == before_diary.size() + 1 and after_diary[0].resident_ids == [resident_id] \
		and village.materials == before_materials and village.discovered_scenes == before_album,
		"completion records a single life diary entry and grants no rewards: " + action)
	village._schedule_next_action(index, "home")
	village._update_venue_staff()
	_check(not guest.visible, "The reader leaves the open view: " + action)
	_check(_walk_clear(village, index, "home", obstacles) > 40.0
		and village.resident_nodes[index].position.distance_to(origin) <= 1.0
		and _entries(village, action) == after_diary,
		"resident walks home after the visit without repeating its completion: " + action)


func _walk_clear(village: Node, index: int, action: String, obstacles: Array) -> float:
	var walked := 0.0
	var actor: Node2D = village.resident_nodes[index]
	for frame in 3600:
		var state: Dictionary = village.resident_states[index]
		if state.action != action:
			return -1.0
		if state.phase == "act":
			return walked
		var from := actor.position
		_tick(village, index, 1.0 / 60.0)
		for obstacle: Rect2 in obstacles:
			if PropLayout.segment_intersects_rect(from, actor.position, obstacle.grow(7.9)):
				return -1.0
		walked += from.distance_to(actor.position)
	return -1.0


func _check_save(village: Node) -> void:
	var path: String = village.save_path
	var diary_before := [_entries(village, VISITS[0]).size(), _entries(village, VISITS[1]).size()]
	_check(village.request_place_visit(2, VISITS[0]), "extra visit queues before saving")
	village._save_game()
	village.free()
	village = _spawn("base", path)
	_check(village.map_mode == "full" and village.path_graph.has_point(2302) and village.path_graph.has_point(2303) \
		and village.place_visit_requests.is_empty(), "persisted full map reattaches both places and discards pending visits")
	_check(diary_before == [_entries(village, VISITS[0]).size(), _entries(village, VISITS[1]).size()],
		"reload preserves completed diary entries and cannot fabricate a queued visit")
	_dispose(village)


func _check_interruptions() -> void:
	var village := _spawn("full")
	var kani: int = village.resident_states.find_custom(func(state: Dictionary): return state.id == "kani")
	_check(village.request_place_visit(kani, VISITS[0]) and village.remove_resident("kani") \
		and not village.place_visit_requests.has("kani"), "removing a resident clears their queued visit")
	_check(not village.request_place_visit(0, "unknown"), "unknown places do not queue")
	_check(village.request_place_visit(0, VISITS[1]), "study is requested before the Provider takes control")
	village._schedule_next_action(0)
	var arrived := _arrive(village, 0, VISITS[1])
	_check(arrived, "study action starts before Provider dispatch")
	if arrived:
		var remaining: float = village.resident_states[0].remaining
		var before_materials: int = village.materials
		_check(village.request_place_visit(0, VISITS[0]), "another place request is pending while the resident studies")
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		village.live_sessions.on_session({"key": "codex:canon-fixture", "provider": "codex", "sessionId": "canon-fixture",
			"eventSequence": 1, "lastEvent": "turn_started", "lifecycle": "running", "currentActivity": "coding",
			"connected": true, "taskProgress": {"startedAt": 1}})
		_check(village.live_requests.has(0) and not village.place_visit_requests.has("chiikawa") \
			and not village.request_place_visit(0, VISITS[0]), "Provider dispatch clears the pending visit and takes priority")
		for step in int(ceil(remaining / STEP)) + 1:
			_tick(village, 0)
		_check(_entries(village, VISITS[1]).is_empty() and _entries(village, VISITS[0]).is_empty() \
			and village.materials == before_materials, "neither interrupted nor queued place visits finish after Provider dispatch")
	_dispose(village)


func _check_study_and_temporary_arrivals() -> void:
	var village := _spawn("full")
	_check(village.remove_resident("momonga") and village.remove_resident("shisa"),
		"free both temporary cast members for actual arrivals beside the study area")
	_check(village.request_place_visit(0, "exam_study"), "a normal study request queues")
	village._schedule_next_action(0)
	if not _arrive(village, 0, "exam_study"):
		_check(false, "resident takes the public path to study")
		_dispose(village)
		return
	# This fixture advances only the temporary roles, so independent street walkers must not freeze at the gate.
	for passer: Node2D in village.neighborhood_passers:
		passer.hide()
	var student: Node2D = village.resident_nodes[0]
	var area: Dictionary = village.content.temporary_role_area
	var gate: Vector2 = village.path_graph.get_point_position(int(area.entrance))
	var original: Vector2 = student.position
	_check(original.distance_to(gate) > float(area.spawn_clearance), "a settled study visitor clears the real temporary gate")

	village.live_sessions.on_connection(true)
	var keys := ["codex:yard-helper-a", "codex:yard-helper-b"]
	village.live_sessions.on_snapshot(keys)
	for key: String in keys:
		village.live_sessions.on_session({"provider": "codex", "key": key, "agentId": key, "parentAgentId": "yard-parent",
			"sessionId": key, "lifecycle": "running", "lastEvent": "turn_started", "currentActivity": "coding",
			"eventSequence": 1, "connected": true})
	var reached := false
	for frame in 600:
		village._tick_temporary_roles(1.0 / 60.0)
		var actors: Dictionary = village.temporary_role_view.snapshot()
		reached = keys.all(func(key: String) -> bool: return actors.get(key, {}).get("phase") == "active")
		if reached:
			break
	var assigned: Array = village.temporary_role_view.reserved_destination_ids()
	var expected: Array = area.approaches.map(func(id: Variant) -> int: return int(id))
	_check(reached and assigned.size() == 2 and assigned.all(func(id: int) -> bool: return id in expected)
		and student.position == original and village.resident_states[0].phase == "act",
		"two temporary actors reach separate work points while an ordinary resident keeps studying")
	_dispose(village)


func _arrive(village: Node, index: int, action: String) -> bool:
	for step in 600:
		var state: Dictionary = village.resident_states[index]
		if state.action != action:
			return false
		if state.phase == "act":
			return true
		_tick(village, index)
	return false


func _tick(village: Node, index: int, delta: float = STEP) -> void:
	village.game_seconds += delta
	village._tick_resident(index, delta)


func _entries(village: Node, action: String) -> Array:
	return village.journal.recent_entries().filter(func(entry: Dictionary): return entry.action == action)


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE CANON PLACES WORLD FAIL: " + message)
