extends Node

# Venue visits (game-only staging): a strolling cast member (cast_director.waiting_roam, not working)
# sometimes walks to a venue booth door. mode enter: disappears inside, plays its venue clip on a painted seat
# for a while and comes back out at the door; the interior is the venue picture shown by the house interior
# room (village_house_interior.gd, room_kind from the venue). mode browse: stays visible at the shop front,
# facing the stall with a small hop while the staff waves, then strolls on. Any real state change, event,
# scene, greeting or nap takes the guest back at once (release); a browsing guest stays visible, so an event
# may pick it and wins. Places: data/venues.json, one entry per venue; decisions and
# validation: rules/venue_visit_rules.gd. Mobs are out of scope (their booth avoidance stays as it is).
# set_process(false) stops every venue (one _process drives them all).
const Rules := preload("res://scripts/rules/venue_visit_rules.gd")
const BehaviorStyles := preload("res://scripts/behavior_styles.gd")
const DATA_PATH := "res://data/venues.json"

var world
var venues: Array = [] # Venue, in data order
var clock := 0.0 # game seconds, so cooldowns follow the same time as stays and walks
var random := RandomNumberGenerator.new()


func _ready() -> void:
	random.randomize()
	load_venues(JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)).venues)


# Adds the runnable definitions; an invalid or not yet implemented one is reported and skipped.
func load_venues(definitions: Array) -> void:
	for definition in definitions:
		var problem := Rules.validate(definition)
		if not problem.is_empty():
			push_error("venue %s skipped: %s" % [definition.get("id", "?"), problem])
			continue
		venues.append(Venue.new(self, definition))


func venue(id: String) -> Venue:
	for candidate in venues:
		if candidate.data.id == id:
			return candidate
	return null


func venue_for_room(room_kind: String) -> Venue:
	for candidate in venues:
		if candidate.data.get("interior", {}).get("room_kind", "") == room_kind:
			return candidate
	return null


# Available venue whose booth contains the world point, or null.
func venue_at(point: Vector2) -> Venue:
	for candidate in venues:
		if candidate.data.has("interior") and candidate.available() and candidate.booth_rect().has_point(point):
			return candidate
	return null


func has_guest(index: int) -> bool:
	return venues.any(func(candidate): return candidate.guests.has(index))


func seated(index: int) -> bool:
	return venues.any(func(candidate): return candidate.seated(index))


func release(index: int) -> void:
	for candidate in venues:
		candidate.release(index)


func _process(delta: float) -> void:
	clock += delta
	for candidate in venues:
		candidate.tick(delta)


class Venue extends RefCounted:
	const Rules := preload("res://scripts/rules/venue_visit_rules.gd")
	const ARRIVE_DISTANCE := 24.0

	var visits: Node
	var world
	var data: Dictionary
	var texture: Texture2D
	var guests := {} # agent index -> {phase: "walk" | "seated" (enter, hidden) | "browse" (visible), seat, remaining, clip_time}
	var last_visit_s := {} # agent index -> seconds
	var last_depart_s := -INF
	var check_remaining: float

	func _init(owner_visits: Node, definition: Dictionary) -> void:
		visits = owner_visits
		world = owner_visits.world
		data = definition
		if data.has("interior"):
			texture = load(String(data.interior.texture))
		check_remaining = float(data.check_seconds)

	func entrance() -> Vector2:
		return Vector2(float(data.entrance[0]), float(data.entrance[1]))

	func available() -> bool:
		var scenery = world.get_node_or_null("DistrictScenery")
		return scenery != null and scenery.active_booths.has(String(data.booth_key))

	func booth_rect() -> Rect2:
		var scenery = world.get_node_or_null("DistrictScenery")
		if scenery != null:
			for booth in scenery.booths:
				if booth.staff == data.booth_key:
					return booth.rect
		return Rect2()

	func seated(index: int) -> bool:
		return guests.get(index, {}).get("phase", "") == "seated"

	func seated_count() -> int:
		return guests.values().filter(func(guest): return guest.phase == "seated").size()

	# Same presence test cast_director uses for waiting_roam.
	func _present(index: int) -> bool:
		return index >= 0 and index < world.agents.size() and (world.cast._is_fixed_protagonist(index) or world.live_sessions.values().has(index) or world.orca_slots.values().has(index))

	func _free(index: int) -> bool:
		var actor: CharacterBody2D = world.agents[index]
		return _present(index) and world.cast._greeter_free(index) and not world.controllers[index].long_rest and not actor.sleeping and not actor.controlled and world.cast.reward_greeting.get("index", -1) != index

	func tick(delta: float) -> void:
		for index_value in guests.keys():
			var index: int = index_value
			var guest: Dictionary = guests[index]
			var actor: CharacterBody2D = world.agents[index] if index < world.agents.size() else null
			# Taken over: real state change, event, scene, greeting, nap, roam restarted by someone else, shown by someone else.
			if actor == null or not available() or not _free(index) or world.cast.waiting_roam.has(index) or actor.visible != (guest.phase != "seated") or (guest.phase == "browse" and not actor.route.is_empty()):
				release(index)
				continue
			guest.remaining -= delta
			if guest.phase == "walk":
				if not actor.route.is_empty() and actor.route[-1] != entrance():
					release(index) # someone else gave it a new route
				elif actor.route.is_empty():
					if actor.global_position.distance_to(entrance()) <= ARRIVE_DISTANCE:
						_arrive(index)
					else:
						_leave(index, "입구에 못 감")
				elif guest.remaining <= 0.0:
					_leave(index, "가는 길 시간 초과")
			else:
				guest.clip_time += delta
				if guest.remaining <= 0.0:
					_leave(index, "")
		check_remaining -= delta
		if check_remaining <= 0.0:
			check_remaining = float(data.check_seconds)
			try_depart()

	# One roll: picks the least recent visitor among paused strollers and sends it to the door.
	func try_depart(force: bool = false) -> int:
		if not available() or not Rules.has_room(data, guests.size(), Rules.spots(data)):
			return -1
		for guest in guests.values():
			if guest.phase == "walk":
				return -1
		var now: float = visits.clock
		var candidates := []
		for index_value in world.cast.waiting_roam:
			var index: int = index_value
			var actor: CharacterBody2D = world.agents[index]
			if visits.has_guest(index) or world.cast.waiting_roam[index].moving or not actor.visible or not actor.reaction_kind.is_empty() or not _free(index):
				continue
			if not force and not Rules.should_depart(data, now - last_depart_s, now - float(last_visit_s.get(index, -INF)), visits.random.randf()):
				continue
			# The door must be free like any roam clearing: no one within 96 px, off paths, outside booth+20, on the mesh.
			if not world.cast._roam_clearing_available(entrance(), index):
				continue
			candidates.append({"index": index, "last_visit_s": last_visit_s.get(index, -INF)})
		var index := Rules.pick_guest(candidates)
		if index < 0:
			return -1
		var taken := guests.values().map(func(guest): return guest.seat)
		var seat := Rules.pick_seat(taken, Rules.spots(data), visits.random.randf())
		var actor: CharacterBody2D = world.agents[index]
		world.cast.stop_waiting_roam(index)
		var route: PackedVector2Array = world.path_graph.get_point_path(world.path_graph.get_closest_point(actor.global_position), world.path_graph.get_closest_point(entrance()))
		route.append(entrance())
		world.controllers[index].clear_assignment()
		actor.assign_task("idle", route)
		guests[index] = {"phase": "walk", "seat": seat, "remaining": float(data.walk_timeout_seconds), "clip_time": 0.0}
		last_depart_s = now
		last_visit_s[index] = now
		world.debug_overlay.log_village_event(data.f2_id, "%s에 감" % data.label, [_character(index)], "출발")
		return index

	# At the door: enter hides inside on a seat; browse stands there facing the stall with one small hop.
	func _arrive(index: int) -> void:
		var actor: CharacterBody2D = world.agents[index]
		actor.route.clear()
		actor.velocity = Vector2.ZERO
		actor.face_toward(booth_rect().get_center())
		guests[index].remaining = Rules.stay_seconds(data, visits.random.randf())
		if world.staff_npcs.figures.has(String(data.staff_id)):
			world.staff_npcs.gesture(String(data.staff_id))
		if data.mode == "browse":
			guests[index].phase = "browse"
			# Same lift hop as the social greet (cast_director._reward_greeting_wave); no bubble, so no tag issue.
			var style: String = world.controllers[index].style
			var tween: Tween = world.create_tween()
			tween.tween_property(actor, "social_lift", float(BehaviorStyles.value(style, "social_lift")), float(BehaviorStyles.value(style, "social_lift_seconds")))
			tween.tween_property(actor, "social_lift", 0.0, 0.25)
			world.debug_overlay.log_village_event(data.f2_id, "%s 앞에서 구경" % data.label, [_character(index)], "구경")
			return
		_set_inside(actor, true)
		guests[index].phase = "seated"
		world.debug_overlay.log_village_event(data.f2_id, "%s에 들어감" % data.label, [_character(index)], "착석", "자리 %d" % (int(guests[index].seat) + 1))

	# Natural end (or a walk that could not reach the door): back out at the door and stroll on.
	func _leave(index: int, reason: String) -> void:
		var phase: String = guests[index].phase
		guests.erase(index)
		_set_inside(world.agents[index], false)
		world.debug_overlay.log_village_event(data.f2_id, ("%s에서 나옴" if phase == "seated" else "%s 구경 끝" if phase == "browse" else "%s 방문 취소") % data.label, [_character(index)], "종료" if reason.is_empty() else "중단", reason)
		world.cast.start_waiting_roam(index)

	# Someone else took the actor: show it again at the door (where it stood) and leave its control to that owner.
	func release(index: int) -> void:
		if not guests.has(index):
			return
		var was_seated := seated(index)
		guests.erase(index)
		if index < world.agents.size():
			if was_seated:
				_set_inside(world.agents[index], false, _present(index))
			world.debug_overlay.log_village_event(data.f2_id, "%s 방문 해제" % data.label, [_character(index)], "중단", "다른 상태가 맡음")

	func _set_inside(actor: CharacterBody2D, inside: bool, present: bool = true) -> void:
		actor.visible = present and not inside
		actor.set_physics_process(actor.visible)
		actor.get_node("CollisionShape2D").set_deferred("disabled", not actor.visible)

	func _character(index: int) -> String:
		var actor: CharacterBody2D = world.agents[index]
		return String(actor.behavior_profile.character_id) if actor.behavior_profile != null else world.actor_keys[index]

	# Venue clip of the guest; the character's variant (clip_variant) first when it has one.
	func guest_animation(actor: CharacterBody2D) -> String:
		if actor.clips == null:
			return ""
		return actor.clips.animation_for(String(data.clip), "S", String(data.clip_variant).replace("{character}", _character(world.agents.find(actor))))

	# Picture fitted inside the room (aspect kept), letterboxed.
	func picture_rect(room_size: Vector2) -> Rect2:
		var image := Vector2(float(data.interior.image_size[0]), float(data.interior.image_size[1]))
		var scale := minf(room_size.x / image.x, room_size.y / image.y)
		return Rect2((room_size - image * scale) * 0.5, image * scale)

	func seat_position(seat: int, room_size: Vector2) -> Vector2:
		var fitted := picture_rect(room_size)
		var scale := fitted.size.x / float(data.interior.image_size[0])
		var point: Array = data.interior.seats[seat]
		return fitted.position + Vector2(float(point[0]), float(point[1]) + float(data.interior.seat_drop)) * scale

	func draw_interior(room: Control) -> void:
		room.draw_rect(Rect2(Vector2.ZERO, room.size), Color(String(data.interior.background)))
		var fitted := picture_rect(room.size)
		var scale := fitted.size.x / float(data.interior.image_size[0])
		room.draw_texture_rect(texture, fitted, false)
		for index in guests:
			if guests[index].phase != "seated":
				continue
			var actor: CharacterBody2D = world.agents[index]
			var animation := guest_animation(actor)
			if animation.is_empty():
				continue
			var frames: SpriteFrames = actor.clips.frames
			var frame := int(float(guests[index].clip_time) * frames.get_animation_speed(animation)) % frames.get_frame_count(animation)
			var frame_texture := frames.get_frame_texture(animation, frame)
			# display_scale keeps the characters' relative sizes (Chiikawa smaller than Hachiware), as in the village.
			var size := frame_texture.get_size() * float(actor.clips.display_scales.get(animation, 1.0)) * float(data.interior.guest_scale) * scale
			# Foot pivot of the 128 px v1 clips is (64, 114): the seat point sits under the feet.
			var pivot := Vector2(0.5, 114.0 / 128.0) * size
			room.draw_texture_rect(frame_texture, Rect2(seat_position(int(guests[index].seat), room.size) - pivot, size), false)
		# The front (counter) from the same picture goes over the guests, as in v1's ramen-counter layer.
		var front := Rect2(float(data.interior.front_rect[0]), float(data.interior.front_rect[1]), float(data.interior.front_rect[2]), float(data.interior.front_rect[3]))
		room.draw_texture_rect_region(texture, Rect2(fitted.position + front.position * scale, front.size * scale), front)
