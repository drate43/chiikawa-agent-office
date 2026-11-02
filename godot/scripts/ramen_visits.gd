extends Node

# Ramen shop visits (game-only staging): a strolling cast member (cast_director.waiting_roam, not working)
# sometimes walks to the ramen booth door, disappears inside, eats on a painted stool for 20-40 s and comes
# back out at the door to stroll on. The interior is the v1 ramen picture shown by the house interior room
# (village_house_interior.gd room_kind "ramen"); guests play their own eating clip there. Any real state
# change, event, scene, greeting or nap takes the guest back at once (release). Placement: data/ramen_interior.json.
# Decisions: rules/ramen_visit_rules.gd. Mobs are out of scope (their booth avoidance stays as it is).
const Rules := preload("res://scripts/rules/ramen_visit_rules.gd")
const DATA_PATH := "res://data/ramen_interior.json"
const ARRIVE_DISTANCE := 24.0

var world
var data := {}
var texture: Texture2D
var guests := {} # agent index -> {phase: "walk" | "seated", seat, remaining, clip_time}
var last_visit_s := {} # agent index -> seconds
var last_depart_s := -INF
var check_remaining := Rules.CHECK_SECONDS
var clock := 0.0 # game seconds, so cooldowns follow the same time as stays and walks
var random := RandomNumberGenerator.new()


func _ready() -> void:
	random.randomize()
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	texture = load(String(data.texture))


func entrance() -> Vector2:
	return Vector2(float(data.entrance[0]), float(data.entrance[1]))


func available() -> bool:
	var scenery = world.get_node_or_null("DistrictScenery")
	return scenery != null and scenery.active_booths.has(String(data.booth_staff))


func booth_rect() -> Rect2:
	var scenery = world.get_node_or_null("DistrictScenery")
	if scenery != null:
		for booth in scenery.booths:
			if booth.staff == data.booth_staff:
				return booth.rect
	return Rect2()


func seated(index: int) -> bool:
	return guests.get(index, {}).get("phase", "") == "seated"


func _now() -> float:
	return clock


# Same presence test cast_director uses for waiting_roam.
func _present(index: int) -> bool:
	return index >= 0 and index < world.agents.size() and (world.cast._is_fixed_protagonist(index) or world.live_sessions.values().has(index) or world.orca_slots.values().has(index))


func _free(index: int) -> bool:
	var actor: CharacterBody2D = world.agents[index]
	return _present(index) and world.cast._greeter_free(index) and not world.controllers[index].long_rest and not actor.sleeping and not actor.controlled and world.cast.reward_greeting.get("index", -1) != index


func _process(delta: float) -> void:
	clock += delta
	for index_value in guests.keys():
		var index: int = index_value
		var guest: Dictionary = guests[index]
		var actor: CharacterBody2D = world.agents[index] if index < world.agents.size() else null
		# Taken over: real state change, event, scene, greeting, nap, roam restarted by someone else, shown by someone else.
		if actor == null or not available() or not _free(index) or world.cast.waiting_roam.has(index) or actor.visible != (guest.phase == "walk"):
			release(index)
			continue
		guest.remaining -= delta
		if guest.phase == "walk":
			if not actor.route.is_empty() and actor.route[-1] != entrance():
				release(index) # someone else gave it a new route
			elif actor.route.is_empty():
				if actor.global_position.distance_to(entrance()) <= ARRIVE_DISTANCE:
					_enter(index)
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
		check_remaining = Rules.CHECK_SECONDS
		try_depart()


# One roll: picks the least recent visitor among paused strollers and sends it to the door.
func try_depart(force: bool = false) -> int:
	if not available() or not Rules.has_room(guests.size(), data.stools.size()):
		return -1
	for guest in guests.values():
		if guest.phase == "walk":
			return -1
	var now := _now()
	var candidates := []
	for index_value in world.cast.waiting_roam:
		var index: int = index_value
		var actor: CharacterBody2D = world.agents[index]
		if guests.has(index) or world.cast.waiting_roam[index].moving or not actor.visible or not actor.reaction_kind.is_empty() or not _free(index):
			continue
		if not force and not Rules.should_depart(now - last_depart_s, now - float(last_visit_s.get(index, -INF)), random.randf()):
			continue
		# The door must be free like any roam clearing: no one within 96 px, off paths, outside booth+20, on the mesh.
		if not world.cast._roam_clearing_available(entrance(), index):
			continue
		candidates.append({"index": index, "last_visit_s": last_visit_s.get(index, -INF)})
	var index := Rules.pick_guest(candidates)
	if index < 0:
		return -1
	var taken := guests.values().map(func(guest): return guest.seat)
	var seat := Rules.pick_seat(taken, data.stools.size(), random.randf())
	var actor: CharacterBody2D = world.agents[index]
	world.cast.stop_waiting_roam(index)
	var route: PackedVector2Array = world.path_graph.get_point_path(world.path_graph.get_closest_point(actor.global_position), world.path_graph.get_closest_point(entrance()))
	route.append(entrance())
	world.controllers[index].clear_assignment()
	actor.assign_task("idle", route)
	guests[index] = {"phase": "walk", "seat": seat, "remaining": Rules.WALK_TIMEOUT_SECONDS, "clip_time": 0.0}
	last_depart_s = now
	last_visit_s[index] = now
	world.debug_overlay.log_village_event("ramen_visit", "라멘 가게에 감", [_character(index)], "출발")
	return index


func _enter(index: int) -> void:
	var actor: CharacterBody2D = world.agents[index]
	actor.route.clear()
	actor.velocity = Vector2.ZERO
	actor.face_toward(booth_rect().get_center())
	_set_inside(actor, true)
	guests[index].phase = "seated"
	guests[index].remaining = Rules.stay_seconds(random.randf())
	if world.staff_npcs.figures.has(String(data.booth_staff)):
		world.staff_npcs.gesture(String(data.booth_staff))
	world.debug_overlay.log_village_event("ramen_visit", "라멘 가게에 들어감", [_character(index)], "착석", "자리 %d" % (int(guests[index].seat) + 1))


# Natural end (or a walk that could not reach the door): back out at the door and stroll on.
func _leave(index: int, reason: String) -> void:
	var was_seated := seated(index)
	guests.erase(index)
	_set_inside(world.agents[index], false)
	world.debug_overlay.log_village_event("ramen_visit", "라멘 가게에서 나옴" if was_seated else "라멘 가게 방문 취소", [_character(index)], "종료" if reason.is_empty() else "중단", reason)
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
		world.debug_overlay.log_village_event("ramen_visit", "라멘 가게 방문 해제", [_character(index)], "중단", "다른 상태가 맡음")


func _set_inside(actor: CharacterBody2D, inside: bool, present: bool = true) -> void:
	actor.visible = present and not inside
	actor.set_physics_process(actor.visible)
	actor.get_node("CollisionShape2D").set_deferred("disabled", not actor.visible)


func _character(index: int) -> String:
	var actor: CharacterBody2D = world.agents[index]
	return String(actor.behavior_profile.character_id) if actor.behavior_profile != null else world.actor_keys[index]


# Eating clip of the guest; the v1 ramen variant first when the character has one.
func eating_animation(actor: CharacterBody2D) -> String:
	if actor.clips == null:
		return ""
	return actor.clips.animation_for("eating", "S", _character(world.agents.find(actor)) + "_v1_ramen")


# Picture fitted inside the room (aspect kept), letterboxed.
func picture_rect(room_size: Vector2) -> Rect2:
	var image := Vector2(float(data.image_size[0]), float(data.image_size[1]))
	var scale := minf(room_size.x / image.x, room_size.y / image.y)
	return Rect2((room_size - image * scale) * 0.5, image * scale)


func stool_position(seat: int, room_size: Vector2) -> Vector2:
	var fitted := picture_rect(room_size)
	var scale := fitted.size.x / float(data.image_size[0])
	return fitted.position + Vector2(float(data.stools[seat][0]), float(data.stools[seat][1]) + float(data.seat_drop)) * scale


func draw_interior(room: Control) -> void:
	room.draw_rect(Rect2(Vector2.ZERO, room.size), Color("#2b2420"))
	var fitted := picture_rect(room.size)
	var scale := fitted.size.x / float(data.image_size[0])
	room.draw_texture_rect(texture, fitted, false)
	for index in guests:
		if guests[index].phase != "seated":
			continue
		var actor: CharacterBody2D = world.agents[index]
		var animation := eating_animation(actor)
		if animation.is_empty():
			continue
		var frames: SpriteFrames = actor.clips.frames
		var frame := int(float(guests[index].clip_time) * frames.get_animation_speed(animation)) % frames.get_frame_count(animation)
		var frame_texture := frames.get_frame_texture(animation, frame)
		# display_scale keeps the characters' relative sizes (Chiikawa smaller than Hachiware), as in the village.
		var size := frame_texture.get_size() * float(actor.clips.display_scales.get(animation, 1.0)) * float(data.guest_scale) * scale
		# Foot pivot of the 128 px v1 clips is (64, 114): the seat point sits under the feet.
		var pivot := Vector2(0.5, 114.0 / 128.0) * size
		room.draw_texture_rect(frame_texture, Rect2(stool_position(int(guests[index].seat), room.size) - pivot, size), false)
	# The counter front from the same picture goes over the guests, as in v1's ramen-counter layer.
	var counter := Rect2(float(data.counter_rect[0]), float(data.counter_rect[1]), float(data.counter_rect[2]), float(data.counter_rect[3]))
	room.draw_texture_rect_region(texture, Rect2(fitted.position + counter.position * scale, counter.size * scale), counter)
