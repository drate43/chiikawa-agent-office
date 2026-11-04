extends Node

# Diary and other observers hear every staged start; participants are character ids.
signal world_event_started(event_id: String, participants: Array, text: String)

const Rules := preload("res://scripts/rules/world_event_rules.gd")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const EventPerformance := preload("res://scripts/event_performance.gd")
const Variants := preload("res://scripts/rules/event_variant_rules.gd")
var world
var catalog := {}
var active := {}
var cooldowns := {}
var global_cooldown := 0.0
var attempt_remaining := 45.0
var last_event := ""
var recent: Array = [] # last five starts, oldest first: {"id", "lead"}
var lead_started := {} # lead -> clock at its last start
var clock := 0.0
var game_day := 0
var daily_used := {} # capped event id -> Rules.day_key of its last start
var weather_used := {} # weather event id -> Rules.weather_key of its last start (once per shower)
var local_date := func() -> String: return Time.get_date_string_from_system() # tests inject a fake clock
var previous_day_phase := 0.0
var random := RandomNumberGenerator.new()
var variant_roll := func() -> float: return random.randf() # tests inject a fixed roll
var last_variant := {} # event id -> ending variant id of its last start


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
	return active.get("observers", []).has(actor)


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
		if world.ZONE_INFO.has(zone):
			var info: Dictionary = world.ZONE_INFO[zone]
			if info.bounds.has_point(position) or info.get("leisurePoints", []).any(func(point: Vector2): return position.distance_to(point) <= 24.0):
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
		# Sleep events only observe an existing reservation; never reserve or release it.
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
	if event.asset_status == "assets_pending":
		return false
	if not event.get("visual_optional", false) and (indices.is_empty() or not event.visuals.has(world.agents[indices[0]].behavior_profile.character_id)):
		return false
	for index in indices:
		var actor = world.agents[index]
		var character: String = actor.behavior_profile.character_id
		if event.visuals.has(character) and not _visual_ready(actor, event.visuals[character]):
			return false
	if event.has("performance") and EventPerformance.invalid(event).is_empty():
		if event.has("creature") and not FileAccess.file_exists(event.creature.sheet.path):
			return false
		for step in event.performance.steps:
			if step.do == "clip":
				for slot in EventPerformance.slots(step.who):
					if slot < indices.size() and not _visual_ready(world.agents[indices[slot]], step.visual):
						return false
	return true


func _visual_ready(actor, visual: Dictionary) -> bool:
	if visual.has("sheet"):
		return FileAccess.file_exists(visual.sheet.path)
	return actor.sprite.sprite_frames.has_animation(_animation(actor, visual))


func _motion_allowed(actor, octants: Array) -> bool:
	# Match mock_agent's movement octants, using the actual navigation/yield velocity.
	# A southward route alone does not prove the next navigation step faces south.
	if actor.route_index >= actor.route.size() or actor.velocity.length_squared() <= 1.0:
		return false
	var octant := posmod(roundi(wrapf(actor.velocity.angle(), 0.0, TAU) / (PI / 4.0)), 8)
	return octants.any(func(value): return int(value) == octant) # JSON numbers are floats.


func _primary(event: Dictionary) -> int:
	var sleep: bool = event.get("requires_sleep", false)
	var octants: Array = event.get("actor_motion_octants", [])
	for character in (event.actor if event.actor is Array else [event.actor]):
		var index := _index(character)
		if not _eligible(index, sleep):
			continue
		var actor = world.agents[index]
		var point = world.controllers[index].action_point
		if not _place_allowed(actor, event, sleep, not octants.is_empty()):
			continue
		if (not octants.is_empty() and not _motion_allowed(actor, octants)) or (event.get("require_stationary", false) and not actor.route.is_empty()):
			continue
		if event.has("staff_anchor") and not _near_staff(actor.global_position, event):
			continue
		if (event.get("require_unassigned", false) and _state(index).assigned) or (event.get("forbid_food_visible", false) and point != null and point.food_visible):
			continue
		return index
	return -1


# Shop fronts are the layout's staff positions (read only), the same source leisure points avoid.
func _staff_position(id: String) -> Vector2:
	for staff in world.LAYOUT.staff:
		if staff.id == id:
			return staff.position
	return Vector2.INF


func _near_staff(position: Vector2, event: Dictionary) -> bool:
	var staff := _staff_position(event.staff_anchor)
	return staff != Vector2.INF and position.distance_to(staff) >= float(event.staff_distance[0]) and position.distance_to(staff) <= float(event.staff_distance[1])


func _claim_mob(origin: Vector2, event: Dictionary) -> Node2D:
	if world.ambient_villagers == null:
		return null
	var observer: Node2D = world.ambient_villagers.claim_observer(origin, float(event.max_distance))
	if observer != null and (origin.distance_to(observer.global_position) < float(event.min_distance) or not _place_allowed(observer, event)):
		world.ambient_villagers.release_observer(observer)
		return null
	return observer


# Two background residents already close together; both stop and face each other.
func _claim_mob_pair(event: Dictionary) -> Array:
	if world.ambient_villagers == null:
		return []
	var mobs: Array = world.ambient_villagers.actors
	var usable := func(mob): return mob.is_visible_in_tree() and not mob.observing and mob.yield_target == Vector2.INF and _place_allowed(mob, event)
	for first in mobs:
		for second in mobs:
			if mobs.find(second) <= mobs.find(first):
				continue
			var distance: float = first.global_position.distance_to(second.global_position)
			if distance < float(event.min_distance) or distance > float(event.max_distance) or not usable.call(first) or not usable.call(second):
				continue
			var claimed: Array = []
			for mob in [first, second]:
				var observer: Node2D = world.ambient_villagers.claim_observer(mob.global_position, 0.5, 2)
				if observer != null:
					claimed.append(observer)
			if claimed.size() == 2 and claimed.has(first) and claimed.has(second):
				first.observer_origin = second.global_position
				second.observer_origin = first.global_position
				return claimed
			_release(claimed)
	return []


func _flower_mob(origin: Vector2, event: Dictionary) -> Node2D:
	if world.ambient_villagers == null:
		return null
	for mob in world.ambient_villagers.actors:
		var distance: float = origin.distance_to(mob.global_position)
		# Only watch a reaction that outlasts the event; the resident is never claimed or stopped.
		if mob.is_visible_in_tree() and mob.interacting and not mob.observing and mob.interaction_kind == "flower_bush" and mob.pause_remaining >= float(event.duration_seconds) and distance >= float(event.min_distance) and distance <= float(event.max_distance):
			return mob
	return null


func _worker(primary: int, event: Dictionary) -> int:
	for index in range(world.agents.size()):
		var other = world.agents[index]
		var distance: float = world.agents[primary].global_position.distance_to(other.global_position)
		if index != primary and other.visible and Rules.working(world.controllers[index].agent_activity) and (not event.has("worker_activity") or world.controllers[index].agent_activity == String(event.worker_activity)) and distance >= float(event.min_distance) and distance <= float(event.max_distance):
			return index
	return -1


func _release(observers: Array) -> void:
	for observer in observers:
		if is_instance_valid(observer):
			world.ambient_villagers.release_observer(observer)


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
	if event.is_empty() or not event.get("enabled", true):
		return false
	var day_key := Rules.day_key(event, game_day, local_date.call())
	if (event.has("phase") and not Rules.in_phase(event.phase, world.day_night.phase)) or (not day_key.is_empty() and daily_used.get(event_id, "") == day_key):
		return false
	if not Rules.restoration_open(event, _restoration_ids(), _restoration_index()):
		return false
	var weather_key := Rules.weather_key(event, world.weather.rain_serial if _raining() else 0)
	if not Rules.weather_open(event, _raining()) or (not weather_key.is_empty() and weather_used.get(event_id, "") == weather_key):
		return false
	if event.has("zone_quiet") and _zone_busy(String(event.zone_quiet)):
		return false
	var sleep: bool = event.get("requires_sleep", false)
	var octants: Array = event.get("actor_motion_octants", [])
	var passing: String = event.get("witness_passing", "")
	var mob_mode: String = event.get("mob_observer", "")
	var indices: Array = []
	var observers: Array = []
	var look_target: Node2D
	var worker := -1
	if event.actor is String and event.actor == "mob":
		observers = _claim_mob_pair(event)
		if observers.is_empty():
			return false
	else:
		var primary := _primary(event)
		if primary < 0:
			return false
		indices.append(primary)
		var actor = world.agents[primary]
		var any_witness: bool = event.get("witness_any", false)
		if any_witness or not event.witnesses.is_empty():
			for index in range(world.agents.size()):
				if index == primary or not _eligible(index, sleep):
					continue
				var other = world.agents[index]
				if not any_witness and not event.witnesses.has(other.behavior_profile.character_id):
					continue
				if (passing == "required" and other.route.is_empty()) or (event.get("require_stationary", false) and not other.route.is_empty()):
					continue
				var distance: float = actor.global_position.distance_to(other.global_position)
				if distance < float(event.min_distance) or distance > float(event.max_distance) or not _place_allowed(other, event, sleep, not passing.is_empty() and not other.route.is_empty()):
					continue
				indices.append(index)
				break
			if indices.size() == 1 and mob_mode != "fallback":
				return false
		if mob_mode in ["required", "optional"] or (mob_mode == "fallback" and indices.size() == 1):
			var observer := _claim_mob(actor.global_position, event)
			if observer != null:
				observers.append(observer)
			elif mob_mode != "optional":
				return false
		match String(event.get("look_at", "")):
			"mob_interacting":
				look_target = _flower_mob(actor.global_position, event)
				if look_target == null:
					return false
			"worker":
				worker = _worker(primary, event)
				if worker < 0:
					return false
	# One ending per start, never the last one again; an invalid variant is skipped (rules/event_variant_rules.gd).
	var variant := {}
	var staged := event
	if event.has("performance") and EventPerformance.invalid(event).is_empty():
		# A variant with "lead" plays only when that character leads (V30 usagi_rush).
		var lead_id: String = String(world.agents[indices[0]].behavior_profile.character_id) if not indices.is_empty() else ""
		var only_for := {}
		for entry in event.performance.get("variants", []):
			if entry is Dictionary and entry.has("lead"):
				only_for[entry.get("id")] = String(entry.lead)
		var usable: Array = Variants.candidates(event.performance).filter(func(candidate): return EventPerformance.invalid(_with_steps(event, candidate.steps)).is_empty() and only_for.get(candidate.id, lead_id) == lead_id)
		variant = Variants.pick(usable, String(last_variant.get(event_id, "")), float(variant_roll.call()))
		staged = _with_steps(event, variant.steps)
	if not _assets_ready(staged, indices):
		_release(observers)
		return false
	# Invalid steps or a world without a navigation mesh keep the legacy glance (rule ①).
	var performance: RefCounted
	if staged.has("performance") and EventPerformance.invalid(staged).is_empty() and "navigation_region" in world:
		var stage_points := _stage_points(staged, indices, observers)
		if stage_points == [Vector2.INF] and staged.has("stage"): # its venue/zone is not on this map: play where the lead stands
			staged = _with_steps(staged, staged.performance.steps.filter(func(step): return step.get("target") != "stage"))
		# The first stage spot every walk reaches; none free (a guest at the door, someone standing there) waits.
		for point in stage_points:
			staged.stage_point = point
			performance = EventPerformance.new(self)
			if performance.prepare(staged, indices.map(func(index): return world.agents[index]), observers, world.agents[worker] if worker >= 0 else look_target):
				break
			performance = null
		if performance == null:
			_release(observers)
			return false
	var characters: Array = []
	for index in indices:
		characters.append(String(world.agents[index].behavior_profile.character_id))
	if indices.is_empty():
		characters = ["mob", "mob"]
	active = {"id": event_id, "event": event, "elapsed": 0.0, "phase": "anticipation", "participants": [], "observers": observers, "look_target": look_target,
		"look_point": _staff_position(event.staff_anchor) if event.get("look_at", "") == "staff" else Vector2.INF,
		"worker": worker, "worker_activity": world.controllers[worker].agent_activity if worker >= 0 else "", "expanded_map": world.expanded_map, "world_size": world.world_size,
		"characters": characters, "shared_village_log": indices.is_empty() or world.actor_keys[indices[0]].is_empty()}
	if worker >= 0:
		active.look_target = world.agents[worker]
	for index in indices:
		var participant_actor = world.agents[index]
		var controller = world.controllers[index]
		var participant := {"index": index, "actor": participant_actor, "controller": controller, "controller_processing": controller.is_processing(), "overlay": null, "sprite_visible": participant_actor.sprite.visible, "route": participant_actor.route.duplicate(), "route_index": participant_actor.route_index, "velocity": participant_actor.velocity}
		if not sleep:
			world.cast.stop_waiting_roam(index)
			controller.clear_assignment()
			controller.set_process(false)
			participant_actor.velocity = Vector2.ZERO
			# Passing characters keep their chosen route; no invented destination or return route.
			var moving_primary: bool = not octants.is_empty() and index == indices[0]
			if moving_primary or (not passing.is_empty() and index != indices[0]):
				participant_actor.route = participant.route
				participant_actor.route_index = participant.route_index
				if moving_primary:
					participant_actor.velocity = participant.velocity
		participant["state"] = _state(index)
		participant["action_point"] = controller.action_point
		active.participants.append(participant)
	if not octants.is_empty():
		active.phase = "action"
		for participant in active.participants:
			_show_visual(participant, event.visuals.get(participant.actor.behavior_profile.character_id, {}))
	if not day_key.is_empty():
		daily_used[event_id] = day_key
	if not weather_key.is_empty():
		weather_used[event_id] = weather_key
	if event.get("rare", false) and not indices.is_empty():
		_mark(active.participants[0], String(catalog.rare_mark))
	if performance != null:
		active.performance = performance
		performance.begin(active)
	# Diagnostic only: the F2 log names the ending; the diary keeps the title.
	var variant_note := ""
	if not variant.is_empty():
		last_variant[event_id] = variant.id
		active.variant = variant.id
		if event.performance.has("variants"):
			variant_note = "변주 " + String(variant.id)
	cooldowns[event_id] = float(event.cooldown_seconds)
	var lead := Rules.lead(event)
	recent.append({"id": event_id, "lead": lead})
	if recent.size() > 5:
		recent.pop_front()
	lead_started[lead] = clock
	# Every event shows in the F2 village list; one led by a session's character also stays in that session's own timeline.
	world.debug_overlay.log_village_event(event_id, event.title, active.characters, "시작", variant_note)
	if not active.shared_village_log:
		world.debug_overlay.log_staged(world.actor_keys[indices[0]], event.title + " (게임 연출)" + ("" if variant_note.is_empty() else " · " + variant_note))
	world_event_started.emit(event_id, characters, event.title)
	return true


# Read only: stage ids and the reached stage of the shared shelter; a world without it (test stubs) has none.
func _restoration_ids() -> Array:
	return world.restoration.stages.map(func(stage): return String(stage.id)) if world.get("restoration") != null else []


func _restoration_index() -> int:
	return world.restoration.stage_index() if world.get("restoration") != null else -1


# Read only: a world without the weather layer (test stubs) is dry.
func _raining() -> bool:
	return world.get("weather") != null and world.weather.raining


# Real work in a zone_quiet zone (read only): any reserved slot there, or any controller doing or about to do its work.
func _zone_busy(zone: String) -> bool:
	var reserved: Array = world.interactions.get(zone, []).map(func(slot): return slot.reserved_by)
	var activities: Array = []
	for controller in world.controllers:
		activities.append(controller.agent_activity)
		activities.append(controller.pending_activity)
	return Rules.zone_busy(zone, reserved, activities, world.LAYOUT.activity_zones)


# Free stage spots in preference order; [Vector2.INF] when the event has no stage or its venue/zone is unavailable.
# Reads venue_visits / ZONE_INFO only. A spot keeps the walk-spot rules (mesh, booth+20, slots, staff) and, like a venue
# door, nobody but this scene within 96 px; a venue guest still walking to its door defers the start.
func _stage_points(event: Dictionary, indices: Array, observers: Array) -> Array:
	if not event.has("stage"):
		return [Vector2.INF]
	var spots: Array
	if event.stage.has("zone"): # a zone stage reads ZONE_INFO only; a zone missing from this map plays in place
		if not world.ZONE_INFO.has(event.stage.zone):
			return [Vector2.INF]
		spots = Rules.zone_stage_spots(event.stage, world.ZONE_INFO[event.stage.zone].bounds)
	else:
		var venue = world.venue_visits.venue(String(event.stage.venue)) if world.get("venue_visits") != null else null
		if venue == null or not venue.available():
			return [Vector2.INF]
		if (venue.guests.values() + venue.mob_guests.values()).any(func(guest): return guest.phase == "walk"):
			return []
		spots = Rules.stage_spots(event.stage, venue.entrance())
	var scene: Array = indices.map(func(index): return world.agents[index]) + observers
	var others: Array = world.agents + world.resident_manager.orca_residents.values() + (world.ambient_villagers.actors if world.ambient_villagers != null else [])
	var check := EventPerformance.new(self)
	return spots.filter(func(spot: Vector2): return check._spot_free(spot, true) and not others.any(func(other): return is_instance_valid(other) and not scene.has(other) and other.is_visible_in_tree() and other.global_position.distance_to(spot) < Rules.STAGE_DOOR_GAP))


func _with_steps(event: Dictionary, steps: Array) -> Dictionary:
	var staged := event.duplicate()
	staged.performance = {"steps": steps}
	return staged


# Reuses the per-actor social cue label (the "♪ 인사" bubble); cleared by time or at the end.
func _mark(participant: Dictionary, text: String) -> void:
	_clear_marks(active)
	if text.is_empty():
		return
	world.social_effects[participant.index].text = text
	world.social_effects[participant.index].set_meta("event_cue", text)
	participant.mark = text
	active.mark_until = active.elapsed + float(catalog.reaction_mark_seconds)


func _clear_marks(scene: Dictionary) -> void:
	for participant in scene.get("participants", []):
		var label: Label = world.social_effects[participant.index] if participant.index < world.social_effects.size() else null
		if participant.has("mark") and label != null and label.text == participant.mark:
			label.text = ""
			label.set_meta("event_cue", false)
		participant.erase("mark")


func _hide_visual(participant: Dictionary) -> void:
	if is_instance_valid(participant.get("overlay")):
		participant.overlay.queue_free()
		participant.actor.sprite.visible = participant.sprite_visible
	participant.overlay = null


func _show_visual(participant: Dictionary, visual: Dictionary) -> void:
	if visual.is_empty():
		return
	var actor = participant.actor
	var overlay: AnimatedSprite2D
	if visual.has("sheet"):
		overlay = sheet_sprite(visual.sheet, false)
	else:
		overlay = AnimatedSprite2D.new()
		var factor: float = actor.display_scale
		var animation := _animation(actor, visual)
		overlay.sprite_frames = actor.sprite.sprite_frames
		if actor.clips.display_scales.has(animation):
			factor = float(actor.clips.display_scales[animation])
		elif actor.clips.body_heights.has(animation):
			factor = FrameGeometry.TARGET_BODY_HEIGHT / float(actor.clips.body_heights[animation])
		overlay.position = FrameGeometry.SPRITE_OFFSET * factor + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
		overlay.scale = Vector2.ONE * factor
		overlay.play(animation)
	actor.add_child(overlay)
	actor.sprite.visible = false
	participant.overlay = overlay


# A one-row sheet ({path, columns, cell_size, fps, scale, foot_pivot}) as a sprite whose foot pivot sits on its
# parent's origin. Event overlays play it once; the event creature (event_performance.gd) loops it.
static func sheet_sprite(sheet: Dictionary, loop: bool) -> AnimatedSprite2D:
	var overlay := AnimatedSprite2D.new()
	var texture := ImageTexture.create_from_image(Image.load_from_file(sheet.path))
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", float(sheet.fps))
	frames.set_animation_loop("default", loop)
	# cell_size is a square side, or [width, height] for a one-frame prop picture (event creature props).
	var cell := Vector2(float(sheet.cell_size[0]), float(sheet.cell_size[1])) if sheet.cell_size is Array else Vector2.ONE * float(sheet.cell_size)
	for index in range(int(sheet.columns)):
		var frame := AtlasTexture.new()
		frame.atlas = texture
		frame.region = Rect2(index * cell.x, 0, cell.x, cell.y)
		frames.add_frame("default", frame)
	overlay.sprite_frames = frames
	var factor := float(sheet.get("scale", 1.0))
	overlay.position = (cell * 0.5 - Vector2(float(sheet.foot_pivot[0]), float(sheet.foot_pivot[1]))) * factor + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
	overlay.scale = Vector2.ONE * factor
	overlay.play("default")
	return overlay


func _process(delta: float) -> void:
	var phase: float = world.day_night.phase
	if phase < previous_day_phase:
		game_day += 1
	previous_day_phase = phase
	clock += delta
	global_cooldown = maxf(0.0, global_cooldown - delta)
	for id in cooldowns:
		cooldowns[id] = maxf(0.0, float(cooldowns[id]) - delta)
	if active.is_empty():
		attempt_remaining -= delta
		if attempt_remaining <= 0.0:
			# A missed eligibility window retries soon; successful events keep the quiet interval.
			attempt_remaining = float(catalog.retry_seconds)
			for id in Rules.attempt_order(catalog.events, recent, lead_started, random):
				if try_start(id):
					attempt_remaining = random.randf_range(float(catalog.attempt_seconds[0]), float(catalog.attempt_seconds[1]))
					break
		return
	if active.expanded_map != world.expanded_map or active.world_size != world.world_size or world.pending_existing_map:
		cancel_all("map_changed")
		return
	var event: Dictionary = active.event
	if event.has("zone_quiet") and _zone_busy(String(event.zone_quiet)):
		cancel_all("zone_work") # checked before the participants: a lead called to work is zone work too
		return
	if not Rules.weather_open(event, _raining()):
		cancel_all("weather_ended")
		return
	for participant in active.participants:
		if not is_instance_valid(participant.actor) or participant.index >= world.agents.size() or world.agents[participant.index] != participant.actor:
			cancel_all("actor_replaced")
			return
		if _state(participant.index) != participant.state or not _eligible(participant.index, event.get("requires_sleep", false)) or world.controllers[participant.index].action_point != participant.action_point:
			cancel_all("observed_state_changed")
			return
		# A performance's own walk is not the drift this guard is for.
		if event.get("require_stationary", false) and not participant.actor.route.is_empty() and not (active.has("performance") and active.performance.is_walking(participant.actor)):
			cancel_all("participant_moved")
			return
	if event.has("actor_motion_octants") and not _motion_allowed(active.participants[0].actor, event.actor_motion_octants):
		cancel_all("unsupported_carry_direction")
		return
	for observer in active.observers:
		if not is_instance_valid(observer) or not observer.visible:
			cancel_all("observer_unavailable")
			return
	var target = active.look_target
	if target != null and (not is_instance_valid(target) or not target.visible):
		cancel_all("look_target_unavailable")
		return
	if event.get("look_at", "") == "mob_interacting" and (not target.interacting or target.observing or target.velocity.length_squared() > 1.0):
		cancel_all("subject_moved")
		return
	if active.worker >= 0 and (active.worker >= world.agents.size() or world.agents[active.worker] != target or world.controllers[active.worker].agent_activity != active.worker_activity):
		cancel_all("worker_changed")
		return
	active.elapsed += delta
	var duration: float = event.duration_seconds
	var performed := ""
	if active.has("performance"):
		performed = active.performance.tick(delta)
		if performed == "timeout":
			cancel_all("performance_walk_timeout")
			return
	elif active.phase == "anticipation" and active.elapsed >= 0.7:
		active.phase = "action"
		for participant in active.participants:
			_show_visual(participant, event.visuals.get(participant.actor.behavior_profile.character_id, {}))
		# A glance only: the actor turns toward its subject without walking or emoting.
		if target != null:
			active.participants[0].actor.face_toward(target.global_position)
		elif active.look_point != Vector2.INF:
			active.participants[0].actor.face_toward(active.look_point)
	elif active.phase == "action" and active.elapsed >= duration * 0.65:
		active.phase = "response"
		# Front-only supplied art stays front-only; the witness uses its existing facing poses.
		if active.participants.size() == 2:
			active.participants[1].actor.face_toward(active.participants[0].actor.global_position)
		# The responder (witness, else the lead) shows its mark only now, after the glance.
		if not active.participants.is_empty():
			_mark(active.participants[-1], String(event.get("reaction_mark", catalog.reaction_mark)))
	if active.elapsed >= float(active.get("mark_until", INF)):
		active.erase("mark_until")
		_clear_marks(active)
	# duration_seconds caps a performance; finishing its steps ends it sooner.
	if active.elapsed >= duration or performed == "done":
		_finish(true, "completed")


func _finish(resume: bool, reason: String, changed_actor: Node2D = null) -> void:
	if active.is_empty():
		return
	var previous := active
	active = {}
	if previous.has("performance"):
		previous.performance.stop() # routes cleared first so the resume below sees an empty route
	_clear_marks(previous)
	last_event = previous.id
	global_cooldown = float(catalog.global_cooldown_seconds)
	_release(previous.observers)
	var sleep: bool = previous.event.get("requires_sleep", false)
	for participant in previous.participants:
		if not is_instance_valid(participant.actor):
			continue
		_hide_visual(participant)
		if not sleep and is_instance_valid(participant.controller):
			participant.controller.set_process(participant.controller_processing)
			var same_actor: bool = participant.index < world.agents.size() and world.agents[participant.index] == participant.actor
			var unchanged_companion: bool = not resume and reason in ["activity_changed", "observed_state_changed"] and previous.participants.size() == 2 and participant.actor != changed_actor and same_actor and not world.pending_existing_map and previous.expanded_map == world.expanded_map and previous.world_size == world.world_size and _state(participant.index) == participant.state and participant.controller.action_point == participant.action_point
			# A walk that never arrived is the performance's own miss, not a real change: stroll on.
			if (resume or unchanged_companion or reason == "performance_walk_timeout") and same_actor and _eligible(participant.index) and participant.actor.route.is_empty():
				world.cast.start_waiting_roam(participant.index)
	world.debug_overlay.log_village_event(previous.id, previous.event.title, previous.characters, "종료" if resume else "중단", "" if resume else reason)
	if not previous.shared_village_log:
		var key: String = previous.participants[0].state.key
		world.debug_overlay.log_staged(key, previous.event.title + (" 종료 (게임 연출)" if resume else " 중단 (게임 연출): " + reason))
