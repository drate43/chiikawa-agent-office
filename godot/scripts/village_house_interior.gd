extends Node2D

const HOUSES_PATH := "res://data/house_interiors.json"

# Resident lodging still belongs to one existing cottage: its resident remains at the doorstep.
# Hamlet homes (data/house_interiors.json) are read-only room views: the floor sleep spot shows the owner only while
# venue_visits keeps it napping inside (home_sleep); nothing here changes session or actor state.
var world: Node2D
var occupant_key := ""
var rest_tween: Tween
var room: Control
var caption: Label
var back_button: Button
var camera_before := {}
var previous_focus: WeakRef
var manual_actors: Array = []
var room_kind := "resident"
var houses := {} # id -> house_interiors.json entry + texture
var house_sleeper := -1 # agent index of the nap mark the hut was opened from

func _ready() -> void:
	for house in JSON.parse_string(FileAccess.get_file_as_string(HOUSES_PATH)).houses:
		house.texture = load(String(house.image))
		houses[house.id] = house
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	room = Control.new()
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(room)
	room.draw.connect(_draw_room)
	caption = Label.new()
	caption.position = Vector2(50, 35)
	caption.add_theme_color_override("font_color", Color("#4c433b"))
	room.add_child(caption)
	back_button = Button.new()
	back_button.text = "마을로 돌아가기 · Esc"
	back_button.position = Vector2(50, 530)
	back_button.pressed.connect(close)
	room.add_child(back_button)
	room.hide()

func door_position() -> Vector2:
	return world.DISTRICT_CANDIDATE.zones.outer_living + world.DISTRICT_CANDIDATE.zone_info.outer_living.homeOffsets[0] + Vector2(0, 60)

func owns(key: String) -> bool:
	return not key.is_empty() and occupant_key == key

func eligible(key: String) -> bool:
	if not world.expanded_map or world.pending_existing_map or not world.resident_manager.orca_residents.has(key):
		return false
	var actor = world.resident_manager.orca_residents[key]
	var record: Dictionary = world.registry.records.get(key, {})
	return actor.home_index == 0 and record.get("worldRole") == "resident" and record.get("connectionStatus") == "connected" and record.get("lifecycle") == "running" and record.get("currentActivity") == "idle" and not record.get("orcaRequiresAction", false) and record.get("lastEvent") != "session_end"

func try_enter(actor: Node2D) -> bool:
	var found = world.resident_manager.orca_residents.find_key(actor)
	if found == null:
		return false
	var key: String = found
	if owns(key):
		return true
	if not occupant_key.is_empty() or not eligible(key) or not actor.passage_phase.is_empty() or not actor.route.is_empty() or actor.foraging_enabled or actor.greeting_active or world.riverside.owns(key) or world.district_rest.owns(key) or actor.position.distance_to(door_position()) > 0.1:
		return false
	actor.set_strolling(false)
	actor.stroll_when_arrived = false
	occupant_key = key
	actor.hide()
	# Existing resident RestSpot expression (riverside_life.gd), explicit Idle only.
	rest_tween = create_tween().set_loops()
	rest_tween.tween_property(actor, "body_offset", Vector2(0, 2), 0.55).set_trans(Tween.TRANS_SINE)
	rest_tween.tween_property(actor, "body_offset", Vector2.ZERO, 0.55).set_trans(Tween.TRANS_SINE)
	return true

func exit(key: String) -> void:
	if not owns(key):
		return
	if rest_tween != null:
		rest_tween.kill()
	rest_tween = null
	if world.resident_manager.orca_residents.has(key):
		var actor = world.resident_manager.orca_residents[key]
		actor.body_offset = Vector2.ZERO
		actor.show()
	occupant_key = ""

func open() -> void:
	if not world.expanded_map or world.pending_existing_map or room.visible:
		return
	room_kind = "resident"
	_open_room()


func open_house(id: String, sleeper: int = -1) -> void:
	if room.visible or not houses.has(id):
		return
	room_kind = id
	house_sleeper = sleeper
	_open_room()


# The sleeper's own home when it has a picture, otherwise the shared hut (the entry without owners).
func open_sleeper(index: int) -> void:
	var character := _character(index)
	var own := houses.values().filter(func(house): return house.owners.has(character))
	var hut := houses.values().filter(func(house): return house.owners.is_empty())
	if not own.is_empty():
		open_house(own[0].id)
	elif not hut.is_empty():
		open_house(hut[0].id, index)


# Painted home (VillageArt rect named by map_rect) under the world point, or "".
func house_at(point: Vector2) -> String:
	var art := world.get_node("VillageArt")
	for house in houses.values():
		if not String(house.map_rect).is_empty() and art.call(String(house.map_rect)).has_point(point):
			return house.id
	return ""


# Agent napping in the open house: the hut's own sleeper, or an owner venue_visits keeps inside.
func sleeper_index() -> int:
	if not houses.has(room_kind):
		return -1
	if house_sleeper >= 0:
		return house_sleeper if world.venue_visits.home_sleeper(_character(house_sleeper)) == house_sleeper else -1
	for character in houses[room_kind].owners:
		var index: int = world.venue_visits.home_sleeper(character)
		if index >= 0:
			return index
	return -1


func _character(index: int) -> String:
	var actor = world.agents[index]
	return String(actor.behavior_profile.character_id) if actor.behavior_profile != null else String(world.actor_keys[index])


func _display_name(index: int) -> String:
	var actor = world.agents[index]
	return String(actor.behavior_profile.display_name) if actor.behavior_profile != null else _character(index)


# Venues (data/venues.json) share this room view (camera, focus, Esc); scripts/venue_visits.gd draws it.
func open_venue(id: String) -> void:
	var venue = world.venue_visits.venue(id)
	if room.visible or venue == null or not venue.available():
		return
	room_kind = venue.data.interior.room_kind
	_open_room()


func _open_room() -> void:
	camera_before = {"position": world.camera.position, "zoom": world.camera.zoom}
	if world.camera_director.focus_tween != null and world.camera_director.focus_tween.is_running():
		world.camera_director.focus_tween.pause()
		camera_before["paused_focus"] = true
	var focus := get_viewport().gui_get_focus_owner()
	previous_focus = weakref(focus) if focus != null else null
	manual_actors.clear()
	for actor in world.agents:
		if actor.controlled:
			manual_actors.append(actor)
			actor.controlled = false
	if is_instance_valid(world.explorer.actor):
		world.explorer.actor.manual_input_suspended = true
	world.camera_director.drag_camera = false
	# A venue picture can have dark corners behind the caption (caption_color).
	var venue = world.venue_visits.venue_for_room(room_kind)
	var caption_color := String(venue.data.interior.caption_color) if venue != null else String(houses[room_kind].caption_color) if houses.has(room_kind) else "#4c433b"
	caption.add_theme_color_override("font_color", Color(caption_color))
	room.show()
	back_button.grab_focus()

func close() -> void:
	if not room.visible:
		return
	room.hide()
	back_button.release_focus()
	if previous_focus != null and is_instance_valid(previous_focus.get_ref()):
		previous_focus.get_ref().grab_focus()
	for actor in manual_actors:
		var index: int = world.agents.find(actor)
		if is_instance_valid(actor) and index >= 0 and not world.orca_slots.values().has(index) and not world.live_sessions.values().has(index):
			actor.controlled = true
	manual_actors.clear()
	if is_instance_valid(world.explorer.actor):
		world.explorer.actor.manual_input_suspended = false
	world.camera.position = camera_before.position
	world.camera.zoom = camera_before.zoom
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	if camera_before.get("paused_focus", false) and world.camera_director.focus_tween != null:
		world.camera_director.focus_tween.play()
	camera_before.clear()

func _process(_delta: float) -> void:
	if not occupant_key.is_empty() and (not world.resident_manager.orca_residents.has(occupant_key) or not eligible(occupant_key)):
		exit(occupant_key)
	if room_kind == "resident" and (not world.expanded_map or world.pending_existing_map):
		close()
	queue_redraw()
	if room.visible:
		var venue = world.venue_visits.venue_for_room(room_kind)
		if houses.has(room_kind):
			var sleeper := sleeper_index()
			caption.text = String(houses[room_kind].caption) + "\n" + ("%s · 쿨쿨 자는 중" % _display_name(sleeper) if sleeper >= 0 else "지금은 아무도 없어요.")
		elif venue != null:
			var count: int = venue.seated_count()
			caption.text = String(venue.data.interior.caption) + "\n" + ("손님 %d명" % count if count > 0 else "지금은 손님이 없어요.")
		else:
			caption.text = "첫 번째 집 · 실내\n명시적 Idle · 휴식 (게임)" if not occupant_key.is_empty() else "첫 번째 집 · 실내\n지금은 빈집입니다."
		room.queue_redraw()

func _draw() -> void:
	if world.expanded_map and not world.pending_existing_map:
		var door := door_position()
		draw_rect(Rect2(door + Vector2(-16, -15), Vector2(32, 15)), Color("#e9c598"))
		draw_string(ThemeDB.fallback_font, door + Vector2(-32, 22), "집 보기", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#594333"))

func _draw_room() -> void:
	var venue = world.venue_visits.venue_for_room(room_kind)
	if venue != null:
		venue.draw_interior(room)
		return
	if houses.has(room_kind):
		_draw_house(houses[room_kind])
		return
	room.draw_rect(Rect2(Vector2.ZERO, room.size), Color("#efe5cc"))
	room.draw_rect(Rect2(100, 115, 700, 365), Color("#c69c73"))
	room.draw_rect(Rect2(112, 128, 676, 340), Color("#eed6ab"))
	for y in range(150, 468, 40):
		room.draw_line(Vector2(112, y), Vector2(788, y), Color("#d9bb8e"), 2)
	# Built-in shapes: window, table, cup, cushion and the indoor side of the door.
	room.draw_rect(Rect2(600, 145, 100, 75), Color("#92b6c4"))
	room.draw_line(Vector2(650, 145), Vector2(650, 220), Color("#fff3d9"), 6)
	room.draw_rect(Rect2(240, 290, 145, 70), Color("#a97d58"))
	room.draw_circle(Vector2(340, 310), 11, Color("#fff4da"))
	room.draw_style_box(_cushion_style(), Rect2(490, 333, 110, 50))
	room.draw_rect(Rect2(425, 434, 50, 34), Color("#926c50"))
	if world.resident_manager.orca_residents.has(occupant_key):
		var actor = world.resident_manager.orca_residents[occupant_key]
		if actor.candidate_texture != null:
			room.draw_texture(actor.candidate_texture, Vector2(464, 228) + actor.body_offset, actor.sprite.self_modulate) # 160 px frame, foot pivot (80,130) on the cushion
		else:
			room.draw_circle(Vector2(544, 330) + actor.body_offset, 20, Color("#82999f"))

func _cushion_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#b7cda4")
	style.set_corner_radius_all(18)
	return style


# Picture letterboxed in the room (aspect kept); the sleeper's sleeping clip with its feet on the floor sleep_spot (no bed).
func _draw_house(house: Dictionary) -> void:
	room.draw_rect(Rect2(Vector2.ZERO, room.size), Color(String(house.background)))
	var image := Vector2(float(house.image_size[0]), float(house.image_size[1]))
	var scale := minf(room.size.x / image.x, room.size.y / image.y)
	var origin := (room.size - image * scale) * 0.5
	room.draw_texture_rect(house.texture, Rect2(origin, image * scale), false)
	var index := sleeper_index()
	if index < 0:
		return
	var actor = world.agents[index]
	var animation: String = actor.clips.animation_for("sleeping", "S") if actor.clips != null else ""
	if animation.is_empty():
		return
	var frames: SpriteFrames = actor.clips.frames
	var frame := int(Time.get_ticks_msec() / 1000.0 * frames.get_animation_speed(animation)) % frames.get_frame_count(animation)
	var texture := frames.get_frame_texture(animation, frame)
	# display_scale keeps the characters' relative sizes, as in the village and the ramen room.
	var size: Vector2 = texture.get_size() * float(actor.clips.display_scales.get(animation, 1.0)) * float(house.sleeper_scale) * scale
	var feet := origin + Vector2(float(house.sleep_spot[0]), float(house.sleep_spot[1])) * scale
	room.draw_set_transform(feet, 0.0, Vector2(-1.0 if house.flip else 1.0, 1.0))
	room.draw_texture_rect(texture, Rect2(-Vector2(0.5, 114.0 / 128.0) * size, size), false) # foot pivot (64, 114) of the 128 px clips
	room.draw_set_transform(Vector2.ZERO)
