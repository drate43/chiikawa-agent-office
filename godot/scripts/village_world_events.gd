extends Node

const Rules := preload("res://scripts/rules/world_event_rules.gd")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
var world
var catalog := {}
var active := {}
var cooldowns := {}
var global_cooldown := 0.0
var attempt_remaining := 45.0
var last_event := ""
var game_day := 0
var morning_used_day := -1
var previous_day_phase := 0.0
var random := RandomNumberGenerator.new()


func _ready() -> void:
	set_process(false)


func configure(p_world) -> void:
	world = p_world
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	attempt_remaining = float(catalog.first_attempt_seconds)
	previous_day_phase = world.day_night.phase
	random.randomize()
	set_process(false)


func has_actor(actor: Node2D) -> bool:
	for participant in active.get("participants", []):
		if participant.actor == actor:
			return true
	return active.get("observer") == actor


func cancel_actor(actor: Node2D, reason: String) -> void:
	if has_actor(actor):
		_finish(false, reason, actor)


func cancel_all(reason: String) -> void:
	_finish(false, reason)


func _state(index: int) -> Dictionary:
	var actor = world.agents[index]
	var controller = world.controllers[index]
	var key: String = world.actor_keys[index]
	var record: Dictionary = world.registry.records.get(key, {})
	var live_slot: int = world.live_sessions.get(key, -1)
	var orca_slot: int = world.orca_slots.get(key, -1)
	var assigned: bool = world.live_sessions.values().has(index) or world.orca_slots.values().has(index)
	var busy: bool = not controller.manager_visit_activity.is_empty() or world.cast.active_manager_visits.has(index) or world.cast.requested_manager_visits.has(index) or actor.social_destination != Vector2.INF or not actor.reaction_kind.is_empty() or not actor.unique_action.is_empty() or world.riverside.owns(key) or world.district_rest.owns(key)
	return {"key": key, "assigned": assigned, "live_slot": live_slot, "orca_slot": orca_slot,
		"provider": record.get("provider", ""), "activity": controller.agent_activity,
		"observed_activity": record.get("currentActivity", ""), "pending_activity": controller.pending_activity,
		"lifecycle": record.get("lifecycle", ""), "connection": record.get("connectionStatus", ""),
		"connected": record.get("connected", false), "last_event": record.get("lastEvent", ""),
		"requires_action": record.get("orcaRequiresAction", false) or record.get("requiresAction", false),
		"assignment_matches": not assigned or live_slot == index or orca_slot == index,
		"confirmed_codex_idle": world._confirmed_live_npc_idle(index),
		"visible": actor.visible, "hidden": world.actor_visibility.is_hidden(key),
		"controlled": actor.controlled, "busy": busy, "task": actor.task_state}


func _eligible(index: int, sleeping_event: bool = false) -> bool:
	if index < 0 or index >= world.agents.size() or not Rules.eligible(_state(index)):
		return false
	var actor = world.agents[index]
	var controller = world.controllers[index]
	if actor.task_state != "idle" or (actor.sleeping and not sleeping_event):
		return false
	if sleeping_event:
		return actor.sleeping and controller._can_sleep()
	return true


func _index(character: String) -> int:
	for index in range(world.agents.size()):
		if world.agents[index].behavior_profile.character_id == character:
			return index
	return -1


func _place_allowed(actor: Node2D, event: Dictionary, sleep_existing: bool = false, moving: bool = false) -> bool:
	var position: Vector2 = actor.global_position
	var in_zone := false
	for zone in event.zones:
		if world.ZONE_INFO.has(zone) and world.ZONE_INFO[zone].bounds.has_point(position):
			in_zone = true
	if not in_zone:
		return false
	for zone in world.ZONE_INFO:
		var info: Dictionary = world.ZONE_INFO[zone]
		for entry in info.get("entryPoints", []):
			if position.distance_to(entry) < 68.0:
				return false
		for name in ["requestBoard", "rewardCounter"]:
			if info.has(name) and position.distance_to(info[name].position) < 96.0:
				return false
		# B only observes an existing reservation; never reserves or releases it.
		if not sleep_existing:
			for point in info.get("interactionPositions", []):
				if position.distance_to(point) < 46.0:
					return false
	if not moving:
		for path in world.paths:
			for segment in range(path.size() - 1):
				if Rules.segment_distance(position, path[segment], path[segment + 1]) < 32.0:
					return false
	return true


func _animation(actor, visual: Dictionary) -> String:
	if visual.has("animation"):
		return String(visual.animation)
	if visual.has("variant"):
		return "clip_%s_S" % String(visual.variant)
	return actor.clips.animation_for(String(visual.get("behavior", "")), "S")


func _assets_ready(event: Dictionary, indices: Array) -> bool:
	if event.asset_status == "assets_pending" or (event.id != "B" and not event.visuals.has(event.actor)):
		return false
	for index in indices:
		var actor = world.agents[index]
		var character: String = actor.behavior_profile.character_id
		if not event.visuals.has(character):
			continue
		var visual: Dictionary = event.visuals[character]
		if visual.has("sheet"):
			if not FileAccess.file_exists(visual.sheet.path):
				return false
		elif not actor.sprite.sprite_frames.has_animation(_animation(actor, visual)):
			return false
	return true


func _front_carry_motion(actor) -> bool:
	# Match mock_agent's movement octants, using the actual navigation/yield velocity.
	# A southward route alone does not prove the next navigation step faces south.
	if actor.route_index >= actor.route.size() or actor.velocity.length_squared() <= 1.0:
		return false
	var octant := posmod(roundi(wrapf(actor.velocity.angle(), 0.0, TAU) / (PI / 4.0)), 8)
	return octant in [1, 2, 3] # SE, S, SW; the supplied carrying sheet is front-only.


# This entry point observes the same real state and cooldowns as automatic selection.
func try_start(event_id: String) -> bool:
	if not active.is_empty() or global_cooldown > 0.0 or float(cooldowns.get(event_id, 0.0)) > 0.0 or event_id == last_event or world.pending_existing_map:
		return false
	if not world.social_director.social_scene.is_empty() or not world.resident_manager.resident_greeting.is_empty() or not world.guest_visitors.momonga_encounter.is_empty() or not world.mock_demo.mock_demo_phase.is_empty():
		return false
	var event := {}
	for entry in catalog.events:
		if entry.id == event_id:
			event = entry
	if event.is_empty():
		return false
	var primary := _index(event.actor)
	if not _eligible(primary, event_id == "B"):
		return false
	var actor = world.agents[primary]
	if not _place_allowed(actor, event, event_id == "B", event_id == "F"):
		return false
	if event_id == "G" and (not Rules.morning(world.day_night.phase) or morning_used_day == game_day):
		return false
	if event_id == "F" and not _front_carry_motion(actor):
		return false
	if event_id == "H" and world.controllers[primary].action_point != null and world.controllers[primary].action_point.food_visible:
		return false
	var indices: Array = [primary]
	var observer: Node2D
	if event_id == "A" or not event.witnesses.is_empty():
		for index in range(world.agents.size()):
			if index == primary or not _eligible(index):
				continue
			var other = world.agents[index]
			if event_id != "A" and not event.witnesses.has(other.behavior_profile.character_id):
				continue
			if event_id == "D" and other.route.is_empty():
				continue
			var distance: float = actor.global_position.distance_to(other.global_position)
			if distance < float(event.min_distance) or distance > float(event.max_distance) or not _place_allowed(other, event, false, event_id in ["D", "E"] and not other.route.is_empty()):
				continue
			indices.append(index)
			break
		if indices.size() == 1 and event_id == "A" and world.ambient_villagers != null:
			observer = world.ambient_villagers.claim_observer(actor.global_position, float(event.max_distance))
			if observer != null and (actor.global_position.distance_to(observer.global_position) < float(event.min_distance) or not _place_allowed(observer, event)):
				world.ambient_villagers.release_observer(observer)
				observer = null
		if indices.size() == 1 and observer == null:
			return false
	if not _assets_ready(event, indices):
		if observer != null:
			world.ambient_villagers.release_observer(observer)
		return false
	var characters: Array = []
	for index in indices:
		characters.append(String(world.agents[index].behavior_profile.character_id))
	active = {"id": event_id, "event": event, "elapsed": 0.0, "phase": "anticipation", "participants": [], "observer": observer, "expanded_map": world.expanded_map, "world_size": world.world_size,
		"characters": characters, "shared_village_log": world.actor_keys[primary].is_empty()}
	for index in indices:
		var participant_actor = world.agents[index]
		var controller = world.controllers[index]
		var participant := {"index": index, "actor": participant_actor, "controller": controller, "controller_processing": controller.is_processing(), "overlay": null, "sprite_visible": participant_actor.sprite.visible, "route": participant_actor.route.duplicate(), "route_index": participant_actor.route_index, "velocity": participant_actor.velocity}
		if event_id != "B":
			world.cast.stop_waiting_roam(index)
			controller.clear_assignment()
			controller.set_process(false)
			participant_actor.velocity = Vector2.ZERO
			# Passing characters keep their chosen route; no invented destination or return route.
			if (event_id == "F" and index == primary) or (event_id in ["D", "E"] and index != primary):
				participant_actor.route = participant.route
				participant_actor.route_index = participant.route_index
				if event_id == "F":
					participant_actor.velocity = participant.velocity
		participant["state"] = _state(index)
		participant["action_point"] = controller.action_point
		active.participants.append(participant)
	if event_id == "F":
		active.phase = "action"
		for participant in active.participants:
			_show_visual(participant, event)
	if event_id == "G":
		morning_used_day = game_day
	cooldowns[event_id] = float(event.cooldown_seconds)
	if active.shared_village_log:
		world.debug_overlay.log_village_event(event_id, event.title, active.characters, "시작")
	else:
		world.debug_overlay.log_staged(world.actor_keys[primary], event.title + " (게임 연출)")
	return true


func _show_visual(participant: Dictionary, event: Dictionary) -> void:
	var actor = participant.actor
	var character: String = actor.behavior_profile.character_id
	if not event.visuals.has(character):
		return
	var visual: Dictionary = event.visuals[character]
	var overlay := AnimatedSprite2D.new()
	var factor: float = actor.display_scale
	if visual.has("sheet"):
		var sheet: Dictionary = visual.sheet
		var texture := ImageTexture.create_from_image(Image.load_from_file(sheet.path))
		var frames := SpriteFrames.new()
		frames.set_animation_speed("default", float(sheet.fps))
		frames.set_animation_loop("default", false)
		var cell: int = int(sheet.cell_size)
		for index in range(int(sheet.columns)):
			var frame := AtlasTexture.new()
			frame.atlas = texture
			frame.region = Rect2(index * cell, 0, cell, cell)
			frames.add_frame("default", frame)
		overlay.sprite_frames = frames
		factor = float(sheet.get("scale", 1.0))
		overlay.position = (Vector2(cell * 0.5, cell * 0.5) - Vector2(float(sheet.foot_pivot[0]), float(sheet.foot_pivot[1]))) * factor + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
		overlay.play("default")
	else:
		var animation := _animation(actor, visual)
		overlay.sprite_frames = actor.sprite.sprite_frames
		if actor.clips.display_scales.has(animation):
			factor = float(actor.clips.display_scales[animation])
		elif actor.clips.body_heights.has(animation):
			factor = FrameGeometry.TARGET_BODY_HEIGHT / float(actor.clips.body_heights[animation])
		overlay.position = FrameGeometry.SPRITE_OFFSET * factor + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
		overlay.play(animation)
	overlay.scale = Vector2.ONE * factor
	actor.add_child(overlay)
	actor.sprite.visible = false
	participant.overlay = overlay


func _process(delta: float) -> void:
	var phase: float = world.day_night.phase
	if phase < previous_day_phase:
		game_day += 1
	previous_day_phase = phase
	global_cooldown = maxf(0.0, global_cooldown - delta)
	for id in cooldowns:
		cooldowns[id] = maxf(0.0, float(cooldowns[id]) - delta)
	if active.is_empty():
		attempt_remaining -= delta
		if attempt_remaining <= 0.0:
			# A missed eligibility window retries soon; successful events keep the quiet interval.
			attempt_remaining = float(catalog.retry_seconds)
			var events: Array = catalog.events.duplicate()
			events.shuffle()
			for event in events:
				if try_start(event.id):
					attempt_remaining = random.randf_range(float(catalog.attempt_seconds[0]), float(catalog.attempt_seconds[1]))
					break
		return
	if active.expanded_map != world.expanded_map or active.world_size != world.world_size or world.pending_existing_map:
		cancel_all("map_changed")
		return
	for participant in active.participants:
		if not is_instance_valid(participant.actor) or participant.index >= world.agents.size() or world.agents[participant.index] != participant.actor:
			cancel_all("actor_replaced")
			return
		if _state(participant.index) != participant.state or not _eligible(participant.index, active.id == "B") or world.controllers[participant.index].action_point != participant.action_point:
			cancel_all("observed_state_changed")
			return
	if active.id == "F" and not _front_carry_motion(active.participants[0].actor):
		cancel_all("unsupported_carry_direction")
		return
	if active.observer != null and (not is_instance_valid(active.observer) or not active.observer.visible):
		cancel_all("observer_unavailable")
		return
	active.elapsed += delta
	var duration: float = active.event.duration_seconds
	if active.phase == "anticipation" and active.elapsed >= 0.7:
		active.phase = "action"
		for participant in active.participants:
			_show_visual(participant, active.event)
	elif active.phase == "action" and active.elapsed >= duration * 0.65:
		active.phase = "response"
		# Front-only supplied art stays front-only; the witness uses its existing facing poses.
		if active.participants.size() == 2:
			active.participants[1].actor.face_toward(active.participants[0].actor.global_position)
	if active.elapsed >= duration:
		_finish(true, "completed")


func _finish(resume: bool, reason: String, changed_actor: Node2D = null) -> void:
	if active.is_empty():
		return
	var previous := active
	active = {}
	last_event = previous.id
	global_cooldown = float(catalog.global_cooldown_seconds)
	if is_instance_valid(previous.observer):
		world.ambient_villagers.release_observer(previous.observer)
	for participant in previous.participants:
		if not is_instance_valid(participant.actor):
			continue
		if is_instance_valid(participant.overlay):
			participant.overlay.queue_free()
			participant.actor.sprite.visible = participant.sprite_visible
		if previous.id != "B" and is_instance_valid(participant.controller):
			participant.controller.set_process(participant.controller_processing)
			var same_actor: bool = participant.index < world.agents.size() and world.agents[participant.index] == participant.actor
			var unchanged_companion: bool = not resume and reason in ["activity_changed", "observed_state_changed"] and previous.participants.size() == 2 and participant.actor != changed_actor and same_actor and not world.pending_existing_map and previous.expanded_map == world.expanded_map and previous.world_size == world.world_size and _state(participant.index) == participant.state and participant.controller.action_point == participant.action_point
			if (resume or unchanged_companion) and same_actor and _eligible(participant.index) and participant.actor.route.is_empty():
				world.cast.start_waiting_roam(participant.index)
	if previous.shared_village_log:
		world.debug_overlay.log_village_event(previous.id, previous.event.title, previous.characters, "종료" if resume else "중단", "" if resume else reason)
	else:
		var key: String = previous.participants[0].state.key
		world.debug_overlay.log_staged(key, previous.event.title + (" 종료 (게임 연출)" if resume else " 중단 (게임 연출): " + reason))
