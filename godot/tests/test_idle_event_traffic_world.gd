extends "res://tests/test_idle_armor_requests_world.gd"

const EVENT_ID := "V19"
const EVENT_STEP := 0.05
const TEMP_KEY := "codex:traffic-helper"


class EventTrace extends "res://scripts/idle_game/idle_world_events.gd":
	var terminal: Dictionary = {}

	func cancel(now: float, reason: String = "interrupted") -> Dictionary:
		var result := super.cancel(now, reason)
		if result.get("status") == "cancelled":
			terminal = result.duplicate(true)
		return result


class WalkTrace extends "res://scripts/idle_game/idle_world_event_adapter.gd":
	var first_walk := ""
	var deadline := 0.0
	var arrived_at := Vector2.INF
	var expected_position := Vector2.INF
	var actual_acks: Dictionary = {}

	func submit(commands: Array, event: Dictionary) -> Array[Dictionary]:
		var results := super.submit(commands, event)
		for i in results.size():
			if first_walk.is_empty() and results[i].status == "started" and commands[i].do == "walk_to":
				first_walk = String(commands[i].token)
				deadline = float(results[i].timeout_seconds)
				expected_position = _jobs[first_walk].paths.chiikawa[-1]
		return results

	func tick(delta: float) -> Dictionary:
		var results := super.tick(delta)
		actual_acks.merge(results, true)
		if results.get(first_walk) == "arrived":
			arrived_at = _actors.chiikawa.position
		return results


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE EVENT TRAFFIC FAIL: " + message)


func _step(village: Node) -> void:
	village.game_seconds += EVENT_STEP
	village._tick_world_events(EVENT_STEP)


func _event_fixture() -> Node:
	var village := _spawn()
	village.game_seconds = 150.0
	village.environment_elapsed_offset = 0.0
	for actor: Node2D in village.resident_nodes:
		actor.hide()
	var lead: Node2D = village.resident_nodes[0]
	# The relocated shop is reached from its public eastern approach, within staff range.
	lead.show()
	lead.position = village.path_graph.get_point_position(96)
	lead.play_action("home", Vector2.DOWN)
	var state: Dictionary = village.resident_states[0]
	state.position = lead.position
	state.goal_id = 96
	state.phase = "act"
	state.action = "home"
	for mob: Node2D in village.background_mobs:
		mob.hide()
	village.world_event_catalog.events = village.world_event_catalog.events.filter(func(event): return event.id == EVENT_ID)
	village.world_events = EventTrace.new()
	village.world_event_adapter = WalkTrace.new()
	village._configure_world_event_adapter()
	var projection: Dictionary = village._world_event_projection(EVENT_ID, EVENT_STEP)
	var started: Dictionary = village.world_events.start(EVENT_ID, projection.residents,
		projection.context, village.game_seconds, true, "base")
	_check(started.get("status") == "started", "the normal V19 catalog binds its resident in the world: " + str(started))
	return village


func _temp_actor(village: Node) -> Node2D:
	var view: Node = village.temporary_role_view
	var record := {"provider": "codex", "agentId": "traffic-helper", "parentAgentId": "parent",
		"lifecycle": "running", "lastEvent": "working", "currentActivity": "coding", "connected": true}
	view.sync({"slots": {0: {"key": TEMP_KEY}}}, {TEMP_KEY: record}, [])
	var active: Dictionary = view.snapshot()
	return active[TEMP_KEY].actor if active.has(TEMP_KEY) else null


func _place_blocker(village: Node, temporary: bool, at_destination: bool) -> Node2D:
	var trace: WalkTrace = village.world_event_adapter
	var lead: Node2D = village.resident_nodes[0]
	var start: Vector2 = lead.position
	for _frame in range(40):
		_step(village)
		if not trace.first_walk.is_empty() and lead.position.distance_to(start) > 10.0:
			break
	_check(not trace.first_walk.is_empty() and lead.position.distance_to(start) > 10.0,
		"production adapter starts the first walk and takes real steps before the late blocker")
	if not trace._jobs.has(trace.first_walk):
		return null
	var path: PackedVector2Array = trace._jobs[trace.first_walk].paths.chiikawa
	var blocker: Node2D = _temp_actor(village) if temporary else village.resident_nodes[1]
	_check(is_instance_valid(blocker) and not path.is_empty(), "fixture has a real blocking actor and a remaining route")
	if not is_instance_valid(blocker) or path.is_empty():
		return null
	blocker.position = trace.expected_position if at_destination else lead.position.move_toward(path[0], 45.0)
	blocker.set_walking_lane(Vector2.ZERO)
	blocker.show()
	if not temporary:
		village.resident_states[1].position = blocker.position
	_check(lead.position.distance_to(blocker.position) > 40.0, "late actor starts with clear feet: lead=%s blocker=%s route=%s" % [lead.position, blocker.position, path])
	return blocker


func _completion_count(village: Node) -> int:
	return village.journal.recent_entries().filter(func(entry: Dictionary) -> bool:
		return entry.action == "ambient_" + EVENT_ID and entry.status == "completed").size()


func _check_blocking(scenario: String) -> void:
	var village := _event_fixture()
	var materials: int = village.materials
	var album: Dictionary = village.discovered_scenes.duplicate(true)
	var lead: Node2D = village.resident_nodes[0]
	var trace: WalkTrace = village.world_event_adapter
	var model: EventTrace = village.world_events
	var detour := scenario.begins_with("detour_")
	var blocker := _place_blocker(village, scenario.ends_with("temporary"), not detour)
	if not is_instance_valid(blocker):
		_dispose(village)
		return
	var minimum := lead.position.distance_to(blocker.position)
	var stopped_frames := 0
	var rerouted := false
	var original: PackedVector2Array = trace._jobs[trace.first_walk].paths.chiikawa.duplicate()
	for _frame in range(100):
		var previous: Vector2 = lead.position
		_step(village)
		minimum = minf(minimum, lead.position.distance_to(blocker.position))
		if model.snapshot().is_empty() or trace.actual_acks.has(trace.first_walk):
			break
		if not detour:
			stopped_frames = stopped_frames + 1 if previous.is_equal_approx(lead.position) else 0
			if stopped_frames >= 8:
				break
		else:
			var remaining: PackedVector2Array = trace._jobs[trace.first_walk].paths.chiikawa
			for point in remaining:
				rerouted = rerouted or not original.has(point)

	if detour:
		_check(rerouted and minimum >= 15.99 and trace.actual_acks.get(trace.first_walk) == "arrived"
			and trace.arrived_at.is_equal_approx(trace.expected_position),
			"%s is bypassed without overlap and the final target is unchanged (%.2fpx)" % [scenario, minimum])
	else:
		_check(minimum >= 15.99 and stopped_frames >= 8 and not trace.actual_acks.has(trace.first_walk),
			"%s occupies the destination and the actor waits without overlap or ACK (%.2fpx, %d stopped frames)" % [
				scenario, minimum, stopped_frames])
	_check(_completion_count(village) == 0, scenario + " has no journal entry before the scene completes")

	if detour or scenario.begins_with("departing_"):
		if not detour:
			blocker.position += Vector2(0, 145.0)
		for _frame in range(400):
			_step(village)
			if model.snapshot().is_empty():
				break
		_check(trace.actual_acks.get(trace.first_walk) == "arrived" and trace.arrived_at.is_equal_approx(trace.expected_position)
			and _completion_count(village) == 1,
			"%s reaches the authored target and completes one journal entry (%s, %s, at %s)" % [
				scenario, trace.actual_acks, model.terminal.get("reason", model.snapshot().get("phase", "")), lead.position])
	elif scenario == "provider":
		var before: Vector2 = lead.position
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		village.live_sessions.on_session({"key": "codex:traffic", "provider": "codex", "sessionId": "traffic",
			"eventSequence": 1, "lastEvent": "turn_started", "lifecycle": "running", "currentActivity": "coding",
			"connected": true, "taskProgress": {"startedAt": 1}})
		_check(model.snapshot().is_empty() and model.terminal.get("status") == "cancelled" and village.live_requests.has(0)
			and lead.position == before, "actual AI assignment immediately cancels the event from the current feet")
		blocker.position += Vector2(0, 145.0)
		var late_acks: Dictionary = trace.tick(trace.deadline + 1.0)
		_check(late_acks.is_empty() and not trace.actual_acks.has(trace.first_walk)
			and lead.position == before and _completion_count(village) == 0,
			"cancelled lease cannot move the actor, acknowledge, or journal a completion after the blocker leaves")
	else:
		for _frame in range(int(ceil(trace.deadline / EVENT_STEP)) + 10):
			if model.snapshot().is_empty():
				break
			_step(village)
		var reason: String = model.terminal.get("reason", "")
		_check(model.snapshot().is_empty() and (reason.begins_with("step_timeout:") or
			(reason.begins_with("step_failed:") and trace.actual_acks.get(trace.first_walk) == "failed")),
			"permanent blockage ends through the existing walk deadline: " + reason)
		_check(trace.actual_acks.get(trace.first_walk, "") != "arrived" and _completion_count(village) == 0,
			"timed-out walk does not acknowledge arrival or complete the journal")
	_check(village.materials == materials and village.discovered_scenes == album,
		scenario + " preserves virtual materials and album")
	print("EVENT TRAFFIC %s: minimum %.2fpx, stopped frames %d, deadline %.2fs" % [
		scenario, minimum, stopped_frames, trace.deadline])
	_dispose(village)


func _reserved_stage_fixture(event_id: String, starting_nodes: Dictionary) -> Node:
	var village := _spawn()
	village._apply_map_mode("full")
	village.game_seconds = 150.0
	village.environment_elapsed_offset = 0.0
	village.world_event_catalog.events = village.world_event_catalog.events.filter(func(event): return event.id == event_id)
	village._configure_world_event_adapter()
	for index in village.resident_states.size():
		var actor: Node2D = village.resident_nodes[index]
		var state: Dictionary = village.resident_states[index]
		actor.visible = starting_nodes.has(state.id)
		actor.set_walking_lane(Vector2.ZERO)
		if not actor.visible:
			continue
		state.goal_id = starting_nodes[state.id]
		state.position = village.path_graph.get_point_position(state.goal_id)
		state.action = "home"
		state.phase = "act"
		actor.position = state.position
		actor.play_action("home", Vector2.DOWN)
	for mob: Node2D in village.background_mobs:
		mob.hide()
	village.ambient_next_start = 0.0
	village.world_event_next_attempt = 0.0
	if event_id == "V30":
		village.request_training_observation("V30")
	village._tick_world_events(EVENT_STEP)
	return village


func _check_reserved_battle_floor() -> void:
	var village := _reserved_stage_fixture("V30", {"chiikawa": 5, "hachiware": 6})
	var event: Dictionary = village.world_events.snapshot()
	var stage: Dictionary = event.get("bindings", {}).get("stage", {})
	_check(event.get("id") == "V30" and stage.get("id") == "zone:battle",
		"the existing V30 scene books the actual battle clearing")
	if stage.is_empty():
		_dispose(village)
		return

	var adapter: RefCounted = village.world_event_adapter
	var actors: Dictionary = adapter._actors
	var lead_id: String = event.bindings.lead.id
	var witness_id: String = event.bindings.witness.id
	var lead: Node2D = actors[lead_id]
	var witness: Node2D = actors[witness_id]
	var floor_rect: Rect2 = village.map_zones.battle.bounds.grow(-village.EXPLORE_RADIUS)
	var origin: Vector2 = village.path_graph.get_point_position(2005)
	var destination: Vector2 = village.path_graph.get_point_position(2006)
	var midpoint := origin.lerp(destination, 0.5)
	lead.position = midpoint + Vector2.LEFT * 2.0
	witness.position = origin
	var normal_land: bool = village.IdleRouteGraph.WalkableLand.allows_segment(
		origin, destination, village.map_mode, village.EXPLORE_RADIUS)
	_check(not normal_land and not village._world_event_step_allowed(witness_id, origin, destination, actors),
		"the scene-only floor and a real partner are both necessary to exercise the detour")
	var id: String = event.event_id
	var lead_token := id + ":floor-lead"
	var witness_token := id + ":floor-witness"
	var offset := midpoint - Vector2(stage.position)
	var submitted: Array = adapter.submit([
		{"token": lead_token, "do": "walk_to", "actor_ids": [lead_id], "target": "stage",
			"target_id": stage.id, "target_position": stage.position, "offset": [offset.x, offset.y],
			"seconds": 4.0, "timeout": 4.0},
		{"token": witness_token, "do": "walk_to", "actor_ids": [witness_id], "target_position": destination,
			"seconds": 4.0, "timeout": 4.0},
	], event)
	var both_started: bool = submitted.size() == 2 and submitted.all(func(result): return result.status == "started")
	_check(both_started, "both real V30 actors receive a move in the same adapter batch: " + str(submitted))
	if both_started:
		var route: PackedVector2Array = adapter._jobs[witness_token].paths[witness_id]
		_check(route.size() >= 3 and route[-1] == destination and Array(route).all(func(point): return floor_rect.has_point(point)),
			"witness adds a local detour entirely inside the reserved scene floor")
		var first_acks: Dictionary = adapter.tick(EVENT_STEP)
		_check(first_acks.get(lead_token) == "arrived" and not first_acks.has(witness_token) and lead.position == midpoint,
			"lead arrives first and remains on the witness's original line")
		var minimum := witness.position.distance_to(lead.position)
		var witness_ack := ""
		for _frame in range(100):
			var acks: Dictionary = adapter.tick(EVENT_STEP)
			minimum = minf(minimum, witness.position.distance_to(lead.position))
			if acks.has(witness_token):
				witness_ack = acks[witness_token]
				break
		_check(witness_ack == "arrived" and witness.position == destination and minimum >= 15.99 and lead.position == midpoint,
			"witness clears the arrived lead by at least 16px and acknowledges the original destination (%.2fpx)" % minimum)
		print("EVENT TRAFFIC reserved battle floor: %.2fpx minimum" % minimum)

	var outside := Vector2(destination.x, floor_rect.position.y - 22.0)
	var inside := Vector2(origin.x, floor_rect.position.y + 22.0)
	_assert_no_detour(village, actors, lead, witness, witness_id, inside, outside, "route across the reserved floor boundary")
	_assert_no_detour(village, actors, lead, witness, witness_id, Vector2(1150, 600), Vector2(1250, 600), "protected passage")
	_dispose(village)


func _assert_no_detour(village: Node, actors: Dictionary, lead: Node2D, witness: Node2D, witness_id: String,
		from: Vector2, destination: Vector2, scenario: String) -> void:
	lead.position = from.lerp(destination, 0.5)
	witness.position = from
	var authored := PackedVector2Array([destination])
	_check(not village._world_event_step_allowed(witness_id, from, destination, actors),
		scenario + " has a real blocking partner")
	_check(village._world_event_plan_path(witness_id, from, authored, actors) == authored,
		scenario + " keeps the authored route while waiting")


func _check_reserved_riverside_floor() -> void:
	var village := _reserved_stage_fixture("V37", {"momonga": 1003, "usagi": 1005})
	var event: Dictionary = village.world_events.snapshot()
	var bindings: Dictionary = event.get("bindings", {})
	_check(event.get("id") == "V37" and bindings.get("stage", {}).get("id") == "zone:riverside",
		"V37 reserves the actual riverside stage")
	if not bindings.has("stage"):
		_dispose(village)
		return
	var actors: Dictionary = village.world_event_adapter._actors
	var witness_id: String = bindings.witness.id
	var lead: Node2D = actors[bindings.lead.id]
	var witness: Node2D = actors[witness_id]
	var floor_rect: Rect2 = village.map_zones.riverside.bounds.grow(-village.EXPLORE_RADIUS)
	var origin := Vector2(floor_rect.end.x - 10.0, floor_rect.position.y + 15.0)
	var destination := origin + Vector2.DOWN * 64.0
	witness.position = origin
	lead.position = origin.lerp(destination, 0.5)
	var normal_land: bool = village.IdleRouteGraph.WalkableLand.allows_segment(
		origin, destination, village.map_mode, village.EXPLORE_RADIUS)
	_check(not normal_land and not village._world_event_step_allowed(witness_id, origin, destination, actors),
		"the riverside route needs the reservation and is blocked by the actual partner")
	var route: PackedVector2Array = village._world_event_plan_path(witness_id, origin, PackedVector2Array([destination]), actors)
	var previous := origin
	var minimum := INF
	for point in route:
		minimum = minf(minimum, lead.position.distance_to(Geometry2D.get_closest_point_to_segment(lead.position, previous, point)))
		previous = point
	_check(route.size() == 3 and route[-1] == destination and minimum >= 15.99
		and Array(route).all(func(point): return floor_rect.has_point(point)),
		"riverside detour stays within the reserved floor, clears the lead, and retains the endpoint (%.2fpx)" % minimum)
	print("EVENT TRAFFIC reserved riverside floor: %.2fpx minimum" % minimum)
	_dispose(village)


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for scenario in ["detour_resident", "detour_temporary", "departing_resident", "departing_temporary", "provider", "timeout"]:
		_check_blocking(scenario)
	_check_reserved_battle_floor()
	_check_reserved_riverside_floor()
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	print("IDLE EVENT TRAFFIC WORLD: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
