extends PanelContainer

# Keep furniture, residents and counter occlusion in one room coordinate system.
const ROOM_SIZE := Vector2(504, 300)
const RoomPoses := preload("res://scripts/idle_game/idle_room_poses.gd")
var stage := Control.new()
var details := ScrollContainer.new()
var details_button := Button.new()
var close_button := Button.new()
const MAX_ZOOM := 3.0
const ZOOM_LEVELS := [1.0, 1.5, 2.25, MAX_ZOOM]
const BOOTH_CENTER := Vector2(252, 122)
const BOOTH_SCALE := 2.0
const FACILITY_PLATES := {
	"bookshop_visit": preload("res://assets/candidates/v2_interior_models/bookshop_visit.png"),
	"labor": preload("res://assets/candidates/v2_interior_models/labor.png"),
	"pochette": preload("res://assets/candidates/v2_interior_models/pochette.png"),
}
# Align the visible sleeping pose with its bedding after scaling and mirroring.
const BED_SCALE := 0.88
const NIGHT_ROOMS := {
	"chiikawa": {"plate": preload("res://assets/candidates/v2_interior_models/chiikawa_room_night.png"), "sleep_origin": Vector2(175, 233)},
	"hachiware": {"plate": preload("res://assets/candidates/v2_interior_models/hachiware_room_night.png"), "sleep_origin": Vector2(322, 192)},
	"usagi": {"plate": preload("res://assets/candidates/v2_interior_models/usagi_room_night.png"), "sleep_origin": Vector2(233, 209)},
	"shisa": {"plate": preload("res://assets/candidates/v2_interior_models/shisa_room_night.png"), "sleep_origin": Vector2(207.5, 209)},
	"kani": {"plate": preload("res://assets/candidates/v2_interior_models/kani_room_night.png"), "sleep_origin": Vector2(374, 226.5)},
	"rakko": {"plate": preload("res://assets/candidates/v2_interior_models/rakko_room_night.png"), "sleep_origin": Vector2(302, 235)},
	"kurimanju": {"plate": preload("res://assets/candidates/v2_interior_models/kurimanju_room_night.png"), "sleep_origin": Vector2(185, 222)},
	"momonga": {"plate": preload("res://assets/candidates/v2_interior_models/momonga_room_night.png"), "sleep_origin": Vector2(255.5, 229)},
}
const MESSAGE_RESOLUTION := 3.0
const MESSAGE_FONT_SIZE := 36
var zoom_in := Button.new()
var zoom_out := Button.new()
var fit_button := Button.new()
var village_work := Label.new()
var zoom := 1.0
var room_center := ROOM_SIZE * 0.5
var image: TextureRect
var clerk_clip := Control.new()
var clerk := Sprite2D.new()
var outdoor_guest := Sprite2D.new()
var guest_shadow := Polygon2D.new()
var bookseller := Sprite2D.new()
var seller_shadow := Polygon2D.new()
var sale_book := Sprite2D.new()


func facility_plate(id: String) -> Texture2D:
	return FACILITY_PLATES.get(id)


# The two staffed stalls are drawn at twice their world size by build_v2_shop_views.mjs.
# Keep the live pose, the counter mask and the absence of an outdoor actor in sync.
func sync_desk(hub: RefCounted, window: Control, worker: Node2D, seated: Sprite2D) -> void:
	var shop = FACILITY_PLATES.find_key(image.texture)
	clerk_clip.visible = (shop == "labor" and window.visible and worker.sprite != null
		or shop == "pochette" and seated.visible)
	if not clerk_clip.visible:
		return
	var booth: Rect2 = hub.booth_rect(shop)
	var mask := booth
	if shop == "labor":
		mask = window.get_rect()
		clerk.texture = worker.sprite.sprite_frames.get_frame_texture("idle_S", 0)
		clerk.transform = worker.transform * worker.sprite.transform
	else:
		clerk.texture = seated.texture
		clerk.transform = seated.transform
		clerk.position -= booth.position
	clerk_clip.position = BOOTH_CENTER + (mask.position - booth.get_center()) * BOOTH_SCALE
	clerk_clip.size = mask.size


# Keep the shopper on the same side of the display, in front of the folded clothes.
func place_shopper(view: AnimatedSprite2D, source: Node2D, booth: Rect2) -> void:
	var offset_x: float = source.position.x - booth.get_center().x
	view.position = Vector2(BOOTH_CENTER.x + offset_x * BOOTH_SCALE, 238)
	view.scale = Vector2.ONE * 0.89
	view.animation = source.sprite.animation
	view.flip_h = source.sprite.flip_h


# Mirror the current visitor's frame and foot pivot at the outdoor service point.
func sync_outdoor_guest(activity: String, residents: Array, actors: Array, stall: Sprite2D) -> void:
	bookseller.hide()
	seller_shadow.hide()
	sale_book.hide()
	if activity == stall.SHOP:
		var left := Vector2(204, 265)
		var right := Vector2(299, 245)
		if stall.seller != null:
			_mirror_visitor(bookseller, seller_shadow, stall.seller, right)
		if stall.customer != null:
			_mirror_visitor(outdoor_guest, guest_shadow, stall.customer, left)
		else:
			outdoor_guest.hide()
			guest_shadow.hide()
		if stall.visible:
			sale_book.texture = stall.texture
			sale_book.scale = stall.scale * 1.2
			sale_book.position = stall.handoff_point(right, left, 1.2)
			sale_book.show()
		return
	var desk := image.texture == FACILITY_PLATES.labor
	if desk or not activity.is_empty():
		for index in residents.size():
			var state: Dictionary = residents[index]
			if desk:
				if state.phase not in ["labor_receipt", "labor_handoff"]:
					continue
			elif state.phase != "act" or state.action != activity:
				continue
			var actor: Node2D = actors[index]
			var point := Vector2(307, 267) if desk else Vector2(337, 271)
			if activity == "exam_study":
				point = Vector2(179, 253)
			_mirror_visitor(outdoor_guest, guest_shadow, actor, point)
			return
	guest_shadow.hide()
	outdoor_guest.hide()


func _mirror_visitor(view: Sprite2D, shadow: Polygon2D, actor: Node2D, point: Vector2) -> void:
	var placement := Transform2D(0, Vector2.ONE * 1.2, 0, point)
	RoomPoses.mirror(view, actor, placement * actor.sprite.transform)
	shadow.position = point
	shadow.show()
	view.show()


func _step_zoom(direction: int, anchor: Vector2) -> void:
	var index := ZOOM_LEVELS.find(zoom)
	_zoom_at(ZOOM_LEVELS[clampi(index + direction, 0, ZOOM_LEVELS.size() - 1)], anchor)


func _zoom_in_from_toolbar() -> void:
	var from_full := is_equal_approx(zoom, 1.0)
	_step_zoom(1, stage.size * 0.5)
	if from_full:
		match FACILITY_PLATES.find_key(image.texture):
			"pochette":
				room_center = Vector2(252, 155)
			"labor":
				room_center = Vector2(244, 109)
			"bookshop_visit":
				room_center = Vector2(252, 139)
		_fit_room()


func configure(selector: OptionButton, caption: Label, room: TextureRect, status: Label,
		cancel: Button, tickets: OptionButton, requests: Control) -> void:
	image = room
	var column := VBoxContainer.new()
	add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selector.fit_to_longest_item = false
	selector.clip_text = true
	header.add_child(selector)
	details_button.text = "정보 · 요청"
	details_button.toggle_mode = true
	header.add_child(details_button)
	close_button.text = "마을로"
	close_button.tooltip_text = "장소 닫기 (Esc)"
	close_button.pressed.connect(hide)
	header.add_child(close_button)
	caption.clip_text = true
	caption.add_theme_color_override("font_color", Color("#45343d"))
	var toolbar := HBoxContainer.new()
	column.add_child(toolbar)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(caption)
	zoom_out.text = "−"
	zoom_out.tooltip_text = "축소"
	zoom_in.text = "+"
	zoom_in.tooltip_text = "확대 · 확대 후 그림을 끌어 이동"
	fit_button.text = "전체 보기"
	for button: Button in [zoom_out, zoom_in, fit_button]:
		button.custom_minimum_size.x = 35
		toolbar.add_child(button)
	zoom_out.pressed.connect(func() -> void: _step_zoom(-1, stage.size * 0.5))
	zoom_in.pressed.connect(_zoom_in_from_toolbar)
	fit_button.pressed.connect(show_full_room)
	selector.item_selected.connect(func(_index: int) -> void: show_full_room())
	village_work.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	village_work.add_theme_font_size_override("font_size", 14)
	village_work.add_theme_color_override("font_color", Color("#143c65"))
	village_work.hide()
	column.add_child(village_work)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	stage.mouse_force_pass_scroll_events = false
	stage.gui_input.connect(_stage_input)
	stage.clip_contents = true
	column.add_child(stage)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.size = ROOM_SIZE
	stage.add_child(image)
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clerk_clip.clip_contents = true
	clerk_clip.scale = Vector2.ONE * BOOTH_SCALE
	clerk_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clerk_clip.hide()
	image.add_child(clerk_clip)
	clerk_clip.add_child(clerk)
	clerk.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var ground := PackedVector2Array()
	for i in 32:
		ground.append(Vector2.from_angle(TAU * i / 32) * Vector2(29, 5))
	for shadow: Polygon2D in [guest_shadow, seller_shadow]:
		shadow.polygon = ground
		shadow.color = Color("#7c60302e")
		shadow.hide()
		image.add_child(shadow)
	for visitor: Sprite2D in [outdoor_guest, bookseller, sale_book]:
		image.add_child(visitor)
		visitor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		visitor.hide()
	stage.resized.connect(_fit_room)
	show_full_room()
	details.custom_minimum_size.y = 125
	column.add_child(details)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_child(info)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color", Color("#45343d"))
	info.add_child(status)
	info.add_child(tickets)
	info.add_child(requests)
	info.add_child(cancel)
	details.hide()
	details_button.toggled.connect(details.set_visible)
	visibility_changed.connect(func() -> void:
		if visible:
			close_button.grab_focus()
		else:
			details_button.button_pressed = false)


func show_full_room() -> void:
	zoom = 1.0
	room_center = ROOM_SIZE * 0.5
	_fit_room()


func _zoom_at(requested: float, anchor: Vector2) -> void:
	var target := clampf(requested, 1.0, MAX_ZOOM)
	if is_equal_approx(target, zoom):
		return
	var room_point := (anchor - image.position) / image.scale
	zoom = target
	var ratio := _room_ratio()
	room_center = room_point - (anchor - stage.size * 0.5) / ratio
	_fit_room()


func _room_ratio() -> float:
	return minf(stage.size.x / ROOM_SIZE.x, stage.size.y / ROOM_SIZE.y) * zoom


func _fit_room() -> void:
	fit_button.text = "전체 보기 · %d%%" % roundi(zoom * 100)
	zoom_out.disabled = is_equal_approx(zoom, 1.0)
	fit_button.disabled = zoom_out.disabled
	zoom_in.disabled = is_equal_approx(zoom, MAX_ZOOM)
	stage.mouse_default_cursor_shape = Control.CURSOR_DRAG if zoom > 1.0 else Control.CURSOR_ARROW
	var ratio := _room_ratio()
	if ratio <= 0:
		return
	var half_view := stage.size / (2.0 * ratio)
	var center_limit := (ROOM_SIZE * 0.5 - half_view).max(Vector2.ZERO)
	room_center = room_center.clamp(ROOM_SIZE * 0.5 - center_limit, ROOM_SIZE * 0.5 + center_limit)
	image.scale = Vector2.ONE * ratio
	image.position = stage.size * 0.5 - room_center * ratio


func _stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_step_zoom(1, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_step_zoom(-1, event.position)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and zoom > 1:
		room_center -= event.relative / image.scale
		_fit_room()
	stage.accept_event()


func place(available: Vector2, minimap: Rect2, hud_scale: float) -> void:
	# Use native text sizes even when the outdoor HUD scales down.
	scale = Vector2.ONE / hud_scale
	var margin := 10.0
	var viewport_area := Rect2(Vector2.ZERO, available).grow(-margin)
	var beside := viewport_area
	beside.size.x = maxf(0, minimap.position.x - 2 * margin)
	var above := viewport_area
	if minimap.get_center().y > available.y * 0.5:
		above.size.y = maxf(0, minimap.position.y - 2 * margin)
	else:
		above.position.y = minimap.end.y + margin
		above.size.y = maxf(0, viewport_area.end.y - above.position.y)
	var area := beside if _stage_capacity(beside.size) > _stage_capacity(above.size) else above
	var width := minf(area.size.x, 1180)
	var height := minf(area.size.y, 780)
	# Very narrow windows keep the header reachable by scaling the complete panel.
	var panel_scale := minf(1, width / 320.0)
	scale *= panel_scale
	size = Vector2(width, height) / panel_scale
	position = (area.get_center() - size * panel_scale * 0.5) / hud_scale


func update_work_badges(residents: Array) -> void:
	if not visible:
		return
	var badges := PackedStringArray()
	for resident: Node2D in residents:
		var badge: Label = resident.session_badge_label
		if resident.is_visible_in_tree() and badge.visible and not badge.text.is_empty():
			badges.append("%s · %s" % [resident.name_label.text, badge.text])
	village_work.visible = not badges.is_empty()
	village_work.text = "마을 업무   " + "   /   ".join(badges)


func _stage_capacity(area: Vector2) -> float:
	return minf(area.x / ROOM_SIZE.x, (area.y - 100) / ROOM_SIZE.y)


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()


func attach_messages(view: AnimatedSprite2D, source: Node2D) -> void:
	var note := Label.new()
	note.name = "RoomMessage"
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.z_index = 12
	note.add_theme_font_size_override("font_size", MESSAGE_FONT_SIZE)
	note.add_theme_color_override("font_color", Color("#463928"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fff6df")
	style.set_corner_radius_all(15)
	style.content_margin_left = 15
	style.content_margin_right = 15
	note.add_theme_stylebox_override("normal", style)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	view.add_child(note)
	note.scale = Vector2.ONE / (view.scale * MESSAGE_RESOLUTION)
	note.set_meta("source", source)
	refresh_message(view)


func refresh_message(view: AnimatedSprite2D) -> void:
	var note := view.get_node_or_null("RoomMessage") as Label
	if note == null:
		return
	var source: Node2D = note.get_meta("source")
	var lines := PackedStringArray()
	for label: Label in [source.session_badge_label, source.cue_label]:
		if label.visible and not label.text.is_empty():
			lines.append(label.text)
	note.visible = not lines.is_empty()
	if not note.visible:
		return
	var message := "\n".join(lines)
	if note.text != message:
		var font := note.get_theme_font("font")
		var width := 0.0
		for line: String in lines:
			width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, MESSAGE_FONT_SIZE).x + 12 * MESSAGE_RESOLUTION)
		var max_width := ROOM_SIZE.x * 0.65 * MESSAGE_RESOLUTION
		note.size.x = minf(width, max_width)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if width > max_width else TextServer.AUTOWRAP_OFF
		note.text = message
		note.size.y = note.get_combined_minimum_size().y
	var frame := view.sprite_frames.get_frame_texture(view.animation, view.frame)
	var top := view.position.y - frame.get_height() * view.scale.y / 2
	var note_size := note.size / MESSAGE_RESOLUTION
	var origin := Vector2(view.position.x - note_size.x / 2, top - note_size.y - 2)
	origin = origin.clamp(Vector2.ZERO, (ROOM_SIZE - note_size).max(Vector2.ZERO))
	note.position = (origin - view.position) / view.scale
