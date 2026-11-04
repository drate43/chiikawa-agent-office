extends SceneTree

# Observe production startup without snapshots, forced events, actor placement or mode changes.
const Rules := preload("res://scripts/rules/world_event_rules.gd")
const OBSERVATION_SECONDS := 120.0
var failures := 0
var world
var event_counts := {}
var event_diagnostics := {}
var attempt_samples: Array = []
var transitions: Array = []
var opportunities: Array = []
var ambient_animations := {}
var visible_ambient := {}
var invariant_failures := {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var observation_seconds := OBSERVATION_SECONDS
	var configured_seconds := OS.get_environment("CHIIKAWA_STARTUP_OBSERVATION_SECONDS")
	if not configured_seconds.is_empty():
		if not configured_seconds.is_valid_float() or configured_seconds.to_float() <= 0.0:
			_check(false, "CHIIKAWA_STARTUP_OBSERVATION_SECONDS must be positive")
			quit(1)
			return
		observation_seconds = configured_seconds.to_float()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	var isolated_prefix := "/private/tmp/world-life-startup-%d" % OS.get_process_id()
	world.map_settings_path = isolated_prefix + ".cfg"
	world.restoration_save_path = isolated_prefix + "-restoration"
	root.add_child(main)
	world.live_bridge.set_process(false)
	var initial_records: Dictionary = world.registry.records.duplicate(true)
	var initial_agent_count: int = world.agents.size()
	var positions: Array[Vector2] = []
	var distances: Array[float] = []
	for index in range(3):
		positions.append(world.agents[index].global_position)
		distances.append(0.0)
		print("STARTUP INITIAL actor=%s position=%s controlled=%s state=%s" % [world.agents[index].behavior_profile.character_id, positions[index], world.agents[index].controlled, world.world_events._state(index)])
	_check(world.live_mode == 0 and not world.expanded_map, "production startup retains Live 0 and the isolated base map")
	_check(not world.riverside.owns("") and not world.district_rest.owns(""), "empty session key never owns a riverside/rest visit")
	_check(world.live_sessions.is_empty() and world.orca_slots.is_empty(), "startup has no injected or actual sessions")
	for event in world.world_events.catalog.events:
		event_counts[event.id] = {"started": 0, "completed": 0, "cancelled": 0}
		event_diagnostics[event.id] = {"samples": 0, "eligible": 0, "place": 0, "witness": 0, "time_motion": 0, "assets": 0, "ready_without_scheduler": 0, "blocked": {}}
	var clearings: Array = []
	for zone in world.ZONE_INFO:
		for point: Vector2 in world.ZONE_INFO[zone].get("leisurePoints", []):
			clearings.append({"zone": zone, "point": point, "spatial_blockers": _place_blockers(point, false, false), "inside_zone": world.ZONE_INFO[zone].bounds.has_point(point)})
	print("STARTUP CLEARINGS %s" % [clearings])
	var elapsed := 0.0
	var next_diagnostic := 0.0
	var previous_id := ""
	var previous_phase := ""
	var previous_event_elapsed := 0.0
	var previous_duration := 0.0
	var previous_participants: Array = []
	var return_observations: Array = []
	var previous_attempt: float = world.world_events.attempt_remaining
	var largest_ambient_count := 0
	while elapsed < observation_seconds:
		await process_frame
		var delta: float = world.get_process_delta_time()
		elapsed += delta
		_invariant(world.live_mode == 0, "live_mode changed without input")
		_invariant(world.registry.records == initial_records, "natural life changed registry records")
		_invariant(world.agents.size() == initial_agent_count, "natural life changed core actor count")
		_invariant(not world.riverside.owns("") and not world.district_rest.owns(""), "empty session key acquired a visit")
		for index in range(3):
			var actor = world.agents[index]
			distances[index] += positions[index].distance_to(actor.global_position)
			positions[index] = actor.global_position
			_invariant(not actor.controlled, "free protagonist %d became controlled" % index)
		var active: Dictionary = world.world_events.active
		var id: String = active.get("id", "")
		if id != previous_id:
			if not previous_id.is_empty():
				var finished := previous_event_elapsed + delta * 2.0 >= previous_duration
				event_counts[previous_id]["completed" if finished else "cancelled"] += 1
				transitions.append({"at": snappedf(elapsed, 0.01), "id": previous_id, "end": "completed" if finished else "cancelled", "observed_elapsed": previous_event_elapsed})
				for participant in previous_participants:
					return_observations.append({"id": previous_id, "index": participant.index, "ended_at": elapsed, "position_at_end": participant.actor.global_position, "last_position": participant.actor.global_position, "travel_after_end": 0.0, "processing_at_end": participant.controller.is_processing(), "roaming_at_end": world.cast.waiting_roam.has(participant.index), "route_at_end": participant.actor.route.size(), "sleeping_at_end": participant.actor.sleeping})
			if not id.is_empty():
				event_counts[id].started += 1
				transitions.append({"at": snappedf(elapsed, 0.01), "id": id, "start": true})
		if not active.is_empty():
			var phase: String = active.get("phase", "")
			if id != previous_id or phase != previous_phase:
				transitions.append({"at": snappedf(elapsed, 0.01), "id": id, "phase": phase})
			previous_phase = phase
			previous_participants = active.participants.duplicate()
			previous_event_elapsed = float(active.elapsed)
			previous_duration = float(active.event.duration_seconds)
			for participant in active.participants:
				if not active.event.get("requires_sleep", false):
					_invariant(not participant.controller.is_processing() and not world.cast.waiting_roam.has(participant.index), "event and controller/roaming simultaneously own actor %d" % participant.index)
		previous_id = id
		if id.is_empty():
			previous_phase = ""
		for observation in return_observations:
			var actor = world.agents[observation.index]
			observation.travel_after_end += observation.last_position.distance_to(actor.global_position)
			observation.last_position = actor.global_position
		var attempt: float = world.world_events.attempt_remaining
		if attempt > previous_attempt + delta * 0.5:
			var actor_states: Array = []
			for index in range(3):
				actor_states.append({"index": index, "position": positions[index], "state": world.world_events._state(index), "moving": not world.agents[index].route.is_empty(), "sleeping": world.agents[index].sleeping})
			attempt_samples.append({"at": snappedf(elapsed, 0.01), "next": attempt, "started": id, "actors": actor_states, "day_phase": world.day_night.phase})
		previous_attempt = attempt
		largest_ambient_count = maxi(largest_ambient_count, world.ambient_villagers.actors.size())
		for actor in world.ambient_villagers.actors:
			ambient_animations[String(actor.sprite.animation)] = true
			if actor.visible and actor.directional_frames_available:
				visible_ambient[actor] = true
		if elapsed >= next_diagnostic:
			next_diagnostic += 1.0
			_diagnose_events(elapsed)
	_check(largest_ambient_count == 2 and world.ambient_villagers.actors.size() == 2, "two background residents spawn naturally on the base map")
	_check(world.ambient_villagers.pending_spawns.is_empty(), "startup residents naturally acquire safe spawn points")
	for actor in world.ambient_villagers.actors:
		# A resident may be hidden at exactly 120 seconds while inside a venue.
		_check(visible_ambient.has(actor), "natural resident was visible with directional frames during observation")
		var frames: SpriteFrames = actor.sprite.sprite_frames
		for direction in actor.DIRECTIONS:
			_check(frames.has_animation("walk_" + direction) and frames.get_frame_count("walk_" + direction) == 4 and frames.has_animation("idle_" + direction) and frames.get_frame_count("idle_" + direction) == 1, "connected four-frame walk and single idle: " + direction)
		print("STARTUP AMBIENT name=%s position=%s route=%s observing=%s yield=%s circuits=%s" % [actor.name, actor.position, actor.route.size(), actor.observing, actor.yield_target, world.ambient_villagers.circuits.get(actor, [])])
	for index in range(3):
		_check(distances[index] >= 20.0, "free protagonist %d naturally travels at least 20 pixels" % index)
		print("STARTUP CORE index=%d travelled=%.2f final=%s route=%d roaming=%s state=%s" % [index, distances[index], positions[index], world.agents[index].route.size(), world.cast.waiting_roam.get(index, {}), world.world_events._state(index)])
	print("STARTUP OBSERVATION seconds=%.3f agents=%d records=%d ambient_animations=%s attempts=%s" % [elapsed, initial_agent_count, initial_records.size(), ambient_animations.keys(), attempt_samples])
	print("STARTUP NATURAL EVENTS counts=%s transitions=%s active_at_end=%s" % [event_counts, transitions, world.world_events.active.get("id", "")])
	print("STARTUP EVENT RETURNS %s" % [return_observations])
	print("STARTUP EVENT DIAGNOSTICS %s" % event_diagnostics)
	print("STARTUP OPPORTUNITIES %s" % [opportunities])
	print("STARTUP VILLAGE LOG %s" % [world.debug_overlay.village_events])
	print("WORLD LIFE STARTUP %s: untouched production startup, %.3f simulated seconds, empty-key ownership, uncontrolled protagonists, natural movement/spawns, eight-direction connections, registry/core count, natural event diagnostics; zero starts alone is not a failure; GUI/actual Provider NOT_TESTED" % ["PASS" if failures == 0 else "FAIL", elapsed])
	main.free()
	quit(1 if failures else 0)


func _diagnose_events(elapsed: float) -> void:
	var events = world.world_events
	for event in events.catalog.events:
		var result: Dictionary = event_diagnostics[event.id]
		result.samples += 1
		# Diagnostics follow the first candidate only; actor-less mob events report missing_actor.
		var index: int = events._index(String(event.actor[0] if event.actor is Array else event.actor))
		var sleep: bool = event.get("requires_sleep", false)
		var moving: bool = event.has("actor_motion_octants")
		if index < 0 or not events._eligible(index, sleep):
			if index >= 0:
				var state: Dictionary = events._state(index)
				var reasons: Array[String] = []
				for flag in ["controlled", "hidden", "busy", "requires_action"]:
					if state[flag]: reasons.append(flag)
				if not state.visible: reasons.append("not_visible")
				if state.activity != "idle" or state.task != "idle": reasons.append("not_idle")
				if not state.pending_activity.is_empty(): reasons.append("pending_activity")
				if sleep and not world.agents[index].sleeping: reasons.append("not_sleeping")
				_count_block(result, "eligibility:" + str(reasons))
			else:
				_count_block(result, "missing_actor")
			continue
		result.eligible += 1
		var actor = world.agents[index]
		if not events._place_allowed(actor, event, sleep, moving):
			var reasons: Array[String] = _place_blockers(actor.global_position, sleep, moving)
			var in_zone := false
			for zone in event.zones:
				if world.ZONE_INFO.has(zone) and world.ZONE_INFO[zone].bounds.has_point(actor.global_position): in_zone = true
			if not in_zone: reasons.append("outside_event_zones")
			_count_block(result, "place:" + str(reasons))
			continue
		result.place += 1
		var indices: Array = [index]
		var witness: bool = not event.get("witness_any", false) and event.witnesses.is_empty()
		for other_index in range(world.agents.size()):
			if other_index == index or not events._eligible(other_index):
				continue
			var other = world.agents[other_index]
			if not event.get("witness_any", false) and not event.witnesses.has(other.behavior_profile.character_id):
				continue
			var distance: float = actor.global_position.distance_to(other.global_position)
			if distance < float(event.min_distance) or distance > float(event.max_distance) or (event.get("witness_passing", "") == "required" and other.route.is_empty()):
				continue
			if events._place_allowed(other, event, sleep, event.has("witness_passing") and not other.route.is_empty()):
				witness = true
				indices.append(other_index)
				break
		if not witness and event.get("mob_observer", "") == "fallback":
			for observer in world.ambient_villagers.actors:
				var distance: float = actor.global_position.distance_to(observer.global_position)
				if observer.visible and observer.yield_target == Vector2.INF and distance >= float(event.min_distance) and distance <= float(event.max_distance) and events._place_allowed(observer, event):
					witness = true
		if not witness:
			var distances: Array = []
			for other_index in range(world.agents.size()):
				var other = world.agents[other_index]
				if event.witnesses.has(other.behavior_profile.character_id):
					distances.append({"character": other.behavior_profile.character_id, "eligible": events._eligible(other_index), "distance": snappedf(actor.global_position.distance_to(other.global_position), 1.0)})
			_count_block(result, "witness:" + str(distances))
			continue
		result.witness += 1
		if (event.has("phase") and not Rules.in_phase(event.phase, world.day_night.phase)) or events.daily_used.get(event.id, "") == Rules.day_key(event, events.game_day, events.local_date.call()) and events.daily_used.has(event.id):
			_count_block(result, "outside_phase_or_used")
			continue
		if moving and not events._motion_allowed(actor, event.actor_motion_octants):
			_count_block(result, "not_front_carry_motion")
			continue
		if event.get("forbid_food_visible", false) and world.controllers[index].action_point != null and world.controllers[index].action_point.food_visible:
			continue
		result.time_motion += 1
		if not events._assets_ready(event, indices):
			continue
		result.assets += 1
		result.ready_without_scheduler += 1
		opportunities.append({"at": snappedf(elapsed, 0.01), "id": event.id, "global_cooldown": events.global_cooldown, "event_cooldown": events.cooldowns.get(event.id, 0.0), "active": events.active.get("id", "")})


func _place_blockers(point: Vector2, sleep_existing: bool, moving: bool) -> Array[String]:
	var reasons: Array[String] = []
	for info in world.ZONE_INFO.values():
		for entry: Vector2 in info.get("entryPoints", []):
			if point.distance_to(entry) < 68.0 and not reasons.has("entry"): reasons.append("entry")
		for name in ["requestBoard", "rewardCounter"]:
			if info.has(name) and point.distance_to(info[name].position) < 96.0 and not reasons.has("counter"): reasons.append("counter")
		if not sleep_existing:
			for position: Vector2 in info.get("interactionPositions", []):
				if point.distance_to(position) < 46.0 and not reasons.has("slot"): reasons.append("slot")
	if not moving:
		for path in world.paths:
			for segment in range(path.size() - 1):
				if Rules.segment_distance(point, path[segment], path[segment + 1]) < 32.0 and not reasons.has("road"): reasons.append("road")
	return reasons


func _count_block(result: Dictionary, reason: String) -> void:
	result.blocked[reason] = int(result.blocked.get(reason, 0)) + 1


func _invariant(condition: bool, message: String) -> void:
	if not condition and not invariant_failures.has(message):
		invariant_failures[message] = true
		_check(false, message)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("WORLD LIFE STARTUP FAIL: " + message)
