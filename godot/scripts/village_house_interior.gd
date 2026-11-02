extends Node2D

const CHIIKAWA_ROOM_TEXTURE := preload("res://assets/candidates/village_chiikawa_interior_v1/room_shell.png")

# Resident lodging still belongs to one existing cottage: its resident remains at the doorstep.
# The Chiikawa home is a separate read-only room view with no invented occupant state.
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

func _ready() -> void:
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


func open_chiikawa() -> void:
	if room.visible:
		return
	room_kind = "chiikawa"
	_open_room()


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
	caption.add_theme_color_override("font_color", Color(String(venue.data.interior.caption_color)) if venue != null else Color("#4c433b"))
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
		if room_kind == "chiikawa":
			caption.text = "치이카와 집 · 안쪽\n지금은 아무도 없어요."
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
	if room_kind == "chiikawa":
		room.draw_texture_rect(CHIIKAWA_ROOM_TEXTURE, Rect2(Vector2.ZERO, room.size), false)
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
