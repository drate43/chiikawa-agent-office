extends "res://tests/test_idle_world_event_catalog_execution.gd"

const CharacterEngine := preload("res://scripts/idle_game/idle_character_engine.gd")

const EVENT_ID := "X12"
const Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
const STEP := 0.25
const DAY := 720.0
const LIMIT_STEPS := 800

var failures := 0
var paths: Array[String] = []


class ExcursionAdapter extends TracedAdapter:
	var walks: Dictionary = {}

	func submit(commands: Array, event: Dictionary) -> Array[Dictionary]:
		for command: Dictionary in commands:
			if command.get("do") == "walk_to":
				walks[command.token] = command.duplicate(true)
		return super.submit(commands, event)


func _run() -> void:
	var weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	_check_completion()
	for phase in ["outbound", "practice", "return"]:
		_check_live_interrupt(phase)
	_check_start_gates()
	_check_observation_click()
	_check_encounter_click()
	_check_reload()
	OS.set_environment("CHIIKAWA_WEATHER", weather)
	for path in paths:
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(path + suffix)
	print("IDLE TRAINING EXCURSION WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)


func _spawn(tag: String, mode: String = "full") -> Node2D:
	var village := SCENE.instantiate()
	var path := "/private/tmp/idle-x12-%s-%d.json" % [tag, OS.get_process_id()]
	if not paths.has(path):
		paths.append(path)
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(village.set_map_mode(mode), tag + " opens " + mode)
	return village


func _fixture_world(tag: String, mode: String = "full") -> Dictionary:
	var village := _spawn(tag, mode)
	var definitions: Array = village.world_event_catalog.events.filter(func(row: Dictionary) -> bool: return row.id == EVENT_ID)
	_check(definitions.size() == 1, "the ordinary catalog has exactly one X12")
	village.world_event_catalog.events = definitions
	village.world_event_adapter = ExcursionAdapter.new()
	village.world_events = TracedEvents.new()
	village._configure_world_event_adapter()
	village.life_events.configure({"events": []})
	village.environment_elapsed_offset = 0.0
	village.game_seconds = 150.0
	return {"village": village, "indices": _place_training_pair(village)}


func _place_training_pair(village: Node2D) -> Dictionary:
	for state: Dictionary in village.resident_states:
		state.phase = "recover"
		state.remaining = 1000.0
	village.pair_session.clear()
	village.world_event_last_positions.clear()
	return {"rakko": _place(village, "rakko", 12), "hachiware": _place(village, "hachiware", 10)}


func _attempt(village: Node2D) -> bool:
	village.ambient_next_start = 0.0
	village.world_event_next_attempt = 0.0
	village._tick_world_events(0.0)
	return village.world_events.snapshot().get("id", "") == EVENT_ID


func _step(village: Node2D) -> void:
	village.game_seconds += STEP
	village._tick_world_events(STEP)


func _positions(village: Node2D, indices: Dictionary) -> Dictionary:
	var result := {}
	for id: String in indices:
		result[id] = village.resident_nodes[indices[id]].position
	return result


func _diary(village: Node2D) -> Array:
	return village.journal.snapshot().entries.filter(func(entry: Dictionary) -> bool: return entry.action == "ambient_X12")


func _check_completion() -> void:
	var fixture := _fixture_world("complete")
	var village: Node2D = fixture.village
	var traced: TracedEvents = village.world_events
	var adapter: ExcursionAdapter = village.world_event_adapter
	var origins := _positions(village, fixture.indices)
	var previous := origins.duplicate()
	var distance := {"rakko": 0.0, "hachiware": 0.0}
	var greatest_jump := 0.0
	var closest_return := INF
	var approach := Rect2(village.path_graph.get_point_position(2001), Vector2.ZERO).expand(
		village.path_graph.get_point_position(2061)).grow(12.0)
	var real_arrivals := {"rakko": [], "hachiware": []}
	var measured_tokens: Dictionary = {}
	var practice_order: Array[String] = []
	var early_diary := false
	var start_time: float = village.game_seconds
	var material: int = village.materials
	var album: Dictionary = village.discovered_scenes.duplicate(true)
	var provider: Dictionary = village.live_sessions.snapshot().duplicate(true)
	var hachiware: Node2D = village.resident_nodes[fixture.indices.hachiware]
	var normal: SpriteFrames = hachiware.sprite.sprite_frames
	var rakko: Node2D = village.resident_nodes[fixture.indices.rakko]
	var teacher_frames: SpriteFrames = rakko.sprite.sprite_frames
	_check(_attempt(village), "the real selector starts X12 from the village")
	var caped: SpriteFrames = hachiware.sprite.sprite_frames
	_check(caped != normal and teacher_frames == rakko.sprite.sprite_frames, "only Hachiware changes outfits")
	for angle: String in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		for action: String in ["walk_", "idle_"]:
			var pose := action + angle
			_check(caped.get_frame_count(pose) == normal.get_frame_count(pose)
				and caped.get_frame_texture(pose, 0) != normal.get_frame_texture(pose, 0),
				"cape drawn in matching frames for " + pose)

	_check(not village.set_map_mode("base") and not village.set_map_mode("east")
		and village.map_mode == "full" and traced.snapshot().get("id") == EVENT_ID,
		"map shrink waits for the full-map outing even while the cast is still inside")
	_check(_diary(village).is_empty() and traced.acknowledged.is_empty(), "start cannot manufacture completion")
	for frame in range(LIMIT_STEPS):
		if traced.snapshot().is_empty():
			break
		_step(village)
		if not traced.snapshot().is_empty():
			_check(hachiware.sprite.sprite_frames == caped, "cape remains through travel, encounter and return")
		var current := _positions(village, fixture.indices)
		if practice_order.size() == 2 and approach.has_point(current.rakko) and approach.has_point(current.hachiware):
			closest_return = minf(closest_return, current.rakko.distance_to(current.hachiware))
		for id: String in distance:
			var motion: float = current[id].distance_to(previous[id])
			distance[id] += motion
			greatest_jump = maxf(greatest_jump, motion)
		previous = current
		for token: String in adapter.walks:
			if traced.acknowledged.get(token) != "arrived" or measured_tokens.has(token):
				continue
			var id := String(adapter.walks[token].actor_ids[0])
			real_arrivals[id].append(current[id])
			if adapter.walks[token].get("offset", [0, 0])[1] == 28:
				practice_order.append(id)
			measured_tokens[token] = true
		if not traced.snapshot().is_empty() and not _diary(village).is_empty():
			early_diary = true
	_check(hachiware.sprite.sprite_frames == normal, "return restores the regular outfit")
	_check(not early_diary, "an unfinished observation cannot enter the diary")
	_check(traced.last_result.get("status") == "completed", "runtime completes X12: " + str(traced.last_result.get("reason", "")))
	_check(adapter.rejected.is_empty(), "every outgoing/practice/return command is supported: " + str(adapter.rejected))
	_check(real_arrivals.rakko == [Layout.point(Vector2(2500, 250)), Layout.point(Vector2(2500, 278)), origins.rakko],
		"lead reaches both marks and returns to his actual starting point: " + str(real_arrivals.rakko))
	_check(real_arrivals.hachiware == [Layout.point(Vector2(2400, 250)), Layout.point(Vector2(2400, 278)), origins.hachiware],
		"witness follows 28px and returns to its own starting point: " + str(real_arrivals.hachiware))
	_check(practice_order == ["rakko", "hachiware"], "the witness follows after the lead reaches the 28px mark")
	_check(is_finite(closest_return) and closest_return >= 75.0,
		"both returning residents stay visible at the notice board (%.2fpx)" % closest_return)
	_check(greatest_jump <= 45.0 and distance.rakko >= 2000.0 and distance.hachiware >= 2000.0,
		"both walk a long round-trip continuously without a teleport")
	_check(traced.issued > 0 and traced.issued == traced.acknowledged.size() and measured_tokens.size() == 6,
		"every command has a real acknowledgement, including six arrivals")
	_check(_diary(village).size() == 1 and _positions(village, fixture.indices) == origins,
		"the diary is recorded once with both participants back at the original coordinates")
	_check(village.materials == material and village.discovered_scenes == album
		and village.live_sessions.snapshot() == provider, "a completed outing changes no material, album or Provider record")
	print("X12 travelled=%s max_frame_step=%.2f seconds=%.2f real_arrivals=%s" % [
		distance, greatest_jump, village.game_seconds - start_time, real_arrivals])
	_check_cooldown(village)
	village.free()


func _check_cooldown(village: Node2D) -> void:
	var participants := _place_training_pair(village)
	for index: int in participants.values():
		# Completion can schedule a meal or work before the fixture puts both residents back.
		village.cancel_armor_request(index, "fixture_reset")
	village.game_seconds = 240.0
	_check(not _attempt(village) and _diary(village).size() == 1, "X12 is consumed for the same game day")
	village.game_seconds = 150.0 + DAY
	var projection: Dictionary = village._world_event_projection(EVENT_ID)
	var assessment: Array = village.world_events.audit(projection.residents, projection.context, village.game_seconds)
	_check(not assessment.is_empty() and assessment[0].get("reason") == "cooldown",
		"next day's otherwise eligible X12 is still under cooldown")
	_check(not _attempt(village) and _diary(village).size() == 1, "cooldown blocks the real selector on the next day")
	village.game_seconds = 150.0 + 3.0 * DAY
	_check(_attempt(village) and _diary(village).size() == 1, "training may start again after cooldown without a premature diary")


func _check_live_interrupt(phase: String) -> void:
	var fixture := _fixture_world("interrupt-" + phase)
	var village: Node2D = fixture.village
	var traced: TracedEvents = village.world_events
	var adapter: ExcursionAdapter = village.world_event_adapter
	var interrupted := "rakko" if phase == "practice" else "hachiware"
	_check(_attempt(village), phase + " interruption starts an actual X12")
	var moving := _wait_for_moving_walk(village, phase, interrupted, fixture.indices[interrupted])
	_check(moving, phase + " reaches active movement before Provider starts: " + str(traced.last_result.get("reason", "")))
	if moving:
		var before := _positions(village, fixture.indices)
		var index: int = fixture.indices[interrupted]
		_check(village.character_engine.owner(village, index) == CharacterEngine.Owner.WORLD_EVENT,
			phase + " character engine grants event control")
		village._tick_resident(index, 0.25)
		_check(_positions(village, fixture.indices) == before, phase + " ordinary movement cannot run during event control")
		_dispatch(village, index, "coding", phase)
		var friend: Node2D = village.resident_nodes[fixture.indices.hachiware]
		_check(friend.sprite.sprite_frames == friend._everyday_frames, phase + " interruption removes cape")
		_check(village.character_engine.owner(village, index) == CharacterEngine.Owner.LIVE_SESSION,
			phase + " character engine hands the resident over to the AI session")
		_check(traced.snapshot().is_empty() and adapter._held.is_empty() and adapter._jobs.is_empty(),
			phase + " Provider signal releases both actors in the same call")
		_check(_positions(village, fixture.indices) == before, phase + " interruption does not teleport either participant")
		_check(village.live_requests.has(fixture.indices[interrupted]), phase + " actual Provider gets the selected resident")
		for tick in range(5):
			_step(village)
		_check(_diary(village).is_empty(), phase + " interruption leaves no completed diary")
	village.free()


func _wait_for_moving_walk(village: Node2D, phase: String, id: String, index: int) -> bool:
	var starting_positions: Dictionary = {}
	for frame in range(LIMIT_STEPS):
		var active: Dictionary = village.world_events.snapshot()
		if active.is_empty():
			return false
		for command: Dictionary in active.get("commands", []):
			if command.do != "walk_to" or not command.actor_ids.has(id):
				continue
			var offset: Array = command.get("offset", [0, 0])
			var kind := "return" if command.get("return_origin", false) else "practice" if offset[1] == 28 else "outbound"
			if phase != kind:
				continue
			var point: Vector2 = village.resident_nodes[index].position
			if not starting_positions.has(command.token):
				starting_positions[command.token] = point
			if point.distance_to(starting_positions[command.token]) > 3.0:
				return true
		_step(village)
	return false


func _dispatch(village: Node2D, slot: int, activity: String, tag: String) -> void:
	var key := "codex:training-" + tag
	village.live_sessions.preferences[key] = slot
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session({"key": key, "provider": "codex", "sessionId": "training-" + tag,
		"eventSequence": 1, "lastEvent": "tool_started", "lifecycle": "running", "currentActivity": activity,
		"connected": true, "taskProgress": {"startedAt": 1}})


func _check_start_gates() -> void:
	for mode in ["base", "east"]:
		var fixture := _fixture_world("map-" + mode, mode)
		var village: Node2D = fixture.village
		_check(not _attempt(village) and village.request_training_observation() == "unavailable",
			mode + " cannot enter or queue training")
		village.free()
	var fixture := _fixture_world("gates")
	var village: Node2D = fixture.village
	OS.set_environment("CHIIKAWA_WEATHER", "rain")
	_check(not _attempt(village), "rain blocks actual selector admission")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var other := _place(village, "kani", 2025, "home", "travel")
	village.resident_states[other].goal_id = 2006
	_check(not _attempt(village) and not village._world_event_context(EVENT_ID).quiet_zones.has("battle"),
		"a nonparticipant already travelling to a stage slot reserves it")
	village.resident_states[other].goal_id = 2025
	_place(village, "kani", 2030, "home", "recover")
	_check(not _attempt(village), "a nonparticipant occupying a practice mark blocks the outing")
	_place(village, "kani", 2025, "home", "recover")
	_dispatch(village, other, "debugging", "battle-work")
	_check(village.live_requests.has(other) and village.live_requests[other].state.activity == "debugging",
		"battle-work fixture dispatches a genuine Provider event")
	_check(not _attempt(village) and not village._world_event_context(EVENT_ID).quiet_zones.has("battle"),
		"actual battle work blocks admission despite eligible participants")
	_check(_diary(village).is_empty(), "blocked attempts produce no diary")
	village.free()


func _check_encounter_click() -> void:
	var fixture := _fixture_world("encounter-click")
	var village: Node2D = fixture.village
	village.ambient_next_start = village.game_seconds + 20.0
	var sign: Rect2 = village.training_ground._signs.encounter
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = village.get_canvas_transform() * sign.get_center()
	click.pressed = true
	village._unhandled_input(click)
	click.pressed = false
	village._unhandled_input(click)
	_check(village.watched_training_event == "V30" and village.training_observe_until > village.game_seconds
		and village.world_events.snapshot().is_empty(), "the creature sign queues V30 without skipping event gates")
	village.game_seconds = 600.0
	_check(village.request_training_observation("V30") == "waiting" and "아침부터 저녁까지" in village.last_visit_report,
		"the observation request explains morning, daytime and evening encounters")
	village.free()


func _check_observation_click() -> void:
	var fixture := _fixture_world("click")
	var village: Node2D = fixture.village
	var local_point: Vector2 = village.training_ground._signs.practice.get_center()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = village.get_canvas_transform() * local_point
	OS.set_environment("CHIIKAWA_WEATHER", "rain")
	village._unhandled_input(click)
	click.pressed = false
	village._unhandled_input(click)
	_check(village.training_observe_until > village.game_seconds and village.world_events.snapshot().is_empty(),
		"training sign queues observation without bypassing the rain gate")
	_check(village.request_training_observation() == "waiting", "an ineligible observation reports waiting")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	_check(_attempt(village) and village.camera_controller.follow_index == fixture.indices.rakko
		and village.training_observe_until < 0.0, "a valid queued observation follows the lead selected by X12")
	_check(village.request_training_observation() == "following" and _diary(village).is_empty(),
		"an active visit is followed without another event or completion")
	village.free()
	fixture = _fixture_world("click-clear")
	village = fixture.village
	_check(village.request_training_observation() == "started"
		and village.camera_controller.follow_index == fixture.indices.rakko,
		"an eligible observation starts through the selector and follows its lead")
	village.free()


func _check_reload() -> void:
	var fixture := _fixture_world("reload")
	var village: Node2D = fixture.village
	_check(_attempt(village), "reload fixture starts an actual X12")
	_check(_wait_for_moving_walk(village, "outbound", "rakko", fixture.indices.rakko),
		"reload fixture is saved while travelling")
	village._save_game()
	_check(FileAccess.file_exists(village.save_path), "the running fixture saves successfully")
	village.free()
	village = _spawn("reload")
	_check(village.world_events.snapshot().is_empty() and village.world_event_adapter._jobs.is_empty()
		and _diary(village).is_empty(), "load does not restore the active excursion or add a diary entry")
	var saved: Dictionary = village.world_events.save_snapshot(village.game_seconds)
	_check(float(saved.cooldowns.get(EVENT_ID, 0.0)) > 0.0, "reload keeps the consumed outing cooldown")
	for tick in range(4):
		_step(village)
	_check(village.world_events.snapshot().get("id", "") != EVENT_ID and _diary(village).is_empty(),
		"ticks after reload do not resume or complete the interrupted outing")
	village.free()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("X12: " + message)
