extends Control

const HUD_DOCK_RULES := preload("res://scripts/rules/hud_dock_rules.gd")
const MAP_TOP := 43.0
const BUTTON_SIZE := 32.0
const BUTTON_GAP := 4.0
var world
var dragging := false
var ui_collapsed := false
# Folded to its bar and buttons until hovered (audit ④ F); headless stays open so tests see the map.
var hover_fold := DisplayServer.get_name() != "headless"
var expanded := not hover_fold
var zoom_in_button: Button
var zoom_out_button: Button
var button_column: VBoxContainer


func _ready() -> void:
	name = "VillageMinimap"
	# Height fits the taller (2048×1152) map aspect; the wider expanded map leaves a few px under it.
	size = Vector2(280, MAP_TOP + (280.0 - 20.0 - BUTTON_SIZE - 6.0) * 1152.0 / 2048.0 + 10.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	# Buttons right of map_rect so map clicks and button clicks never overlap.
	button_column = VBoxContainer.new()
	button_column.position = Vector2(size.x - 10.0 - BUTTON_SIZE, MAP_TOP)
	button_column.add_theme_constant_override("separation", int(BUTTON_GAP))
	add_child(button_column)
	zoom_in_button = _zoom_button("ZoomInButton", "+", "확대 (휠 위 · 핀치 아웃)", func() -> void: world.camera_director.zoom_by(world.camera_director.ZOOM_STEP))
	zoom_out_button = _zoom_button("ZoomOutButton", "−", "축소 (휠 아래 · 핀치 인)", func() -> void: world.camera_director.zoom_by(1.0 / world.camera_director.ZOOM_STEP))
	_zoom_button("ZoomFitButton", "전체", "전체 지도 화면에 맞추기 (F)", world.camera_director.fit_world).add_theme_font_size_override("font_size", 11)


func _zoom_button(button_name: String, label: String, tooltip: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = label
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(BUTTON_SIZE, BUTTON_SIZE)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	button_column.add_child(button)
	return button


func _process(_delta: float) -> void:
	visible = not ui_collapsed and world.mock_demo.mock_demo_phase.is_empty() and not world.control_panel.controls_help.visible
	if visible and hover_fold:
		# Visible parts while folded: the title bar strip and the button column.
		var triggers := [Rect2(Vector2.ZERO, Vector2(size.x, MAP_TOP - 10.0)), button_column.get_rect().grow(4.0)]
		expanded = HUD_DOCK_RULES.minimap_expanded(expanded, get_local_mouse_position(), triggers, Rect2(Vector2.ZERO, size))
	if visible:
		var limits: Vector2 = world.camera_director.zoom_limits()
		zoom_in_button.disabled = world.camera.zoom.x >= limits.y - 0.001
		zoom_out_button.disabled = world.camera.zoom.x <= limits.x + 0.001
		queue_redraw()


func _input(event: InputEvent) -> void:
	# modulate.a 0: auto-hidden by control_panel.tick_hud, so clicks belong to the map behind it.
	if not visible or not expanded or modulate.a <= 0.0 or world == null or world.house_interior.room.visible:
		dragging = false
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = map_rect().has_point(event.position - get_global_rect().position)
			if dragging:
				move_camera_to(event.position)
		else:
			if dragging:
				get_viewport().set_input_as_handled()
			dragging = false
	elif event is InputEventMouseMotion and dragging:
		move_camera_to(event.position)


func move_camera_to(screen_position: Vector2) -> void:
	var rect := map_rect()
	var fraction := (screen_position - get_global_rect().position - rect.position) / rect.size
	var target := fraction.clamp(Vector2.ZERO, Vector2.ONE) * Vector2(world.world_size)
	world.camera_director.focus_map_point(target)
	get_viewport().set_input_as_handled()


func map_rect() -> Rect2:
	var width := size.x - 20.0 - BUTTON_SIZE - 6.0
	return Rect2(Vector2(10, MAP_TOP), Vector2(width, width * world.world_size.y / float(world.world_size.x)))


func world_to_map(point: Vector2) -> Vector2:
	return map_rect().position + point / Vector2(world.world_size) * map_rect().size


func camera_world_rect() -> Rect2:
	# Canvas transform includes the camera's actual zoom, limits and smoothing.
	var inverse := get_viewport().get_canvas_transform().affine_inverse()
	var screen := get_viewport_rect()
	var corners := [screen.position, Vector2(screen.end.x, screen.position.y), screen.end, Vector2(screen.position.x, screen.end.y)]
	var bounds := Rect2(inverse * corners[0], Vector2.ZERO)
	for corner in corners:
		bounds = bounds.expand(inverse * corner)
	return bounds.intersection(Rect2(Vector2.ZERO, Vector2(world.world_size)))


func actor_points(residents: bool = false, hidden: bool = false) -> PackedVector2Array:
	var points := PackedVector2Array()
	var actors: Array = world.resident_manager.orca_residents.values() if residents else world.agents
	var bounds := Rect2(Vector2.ZERO, Vector2(world.world_size))
	for actor in actors:
		if is_instance_valid(actor) and not actor.is_queued_for_deletion() and actor.is_inside_tree() and world.actor_visibility.is_actor_hidden(actor) == hidden and (hidden or actor.is_visible_in_tree()) and bounds.has_point(actor.global_position):
			points.append(world_to_map(actor.global_position))
	return points


func _draw() -> void:
	if world == null:
		return
	var font := ThemeDB.fallback_font
	if not expanded:
		# Folded: only a backing for the button column under the title bar.
		draw_style_box(_panel_style(), Rect2(Vector2(button_column.position.x - 6.0, 0.0), Vector2(size.x - button_column.position.x + 6.0, button_column.get_rect().end.y + 6.0)))
		return
	draw_style_box(_panel_style(), Rect2(Vector2.ZERO, size))
	draw_rect(map_rect(), Color("#d5e3bd"))
	var zone_colors := {
		"forest": Color("#72996d"), "battle": Color("#9ba78b"),
		"meadow": Color("#c8d996"), "study": Color("#e4c899"),
		"exam": Color("#dae6d8"), "hamlet": Color("#e5dbae"),
		"rest": Color("#b7cc9d"), "riverside": Color("#a7c8c4"),
		"outer_living": Color("#e2d6b0"),
	}
	for zone_name in world.ZONE_INFO:
		var zone: Dictionary = world.ZONE_INFO[zone_name]
		var bounds: Rect2 = zone.bounds.intersection(Rect2(Vector2.ZERO, Vector2(world.world_size)))
		draw_rect(Rect2(world_to_map(bounds.position), bounds.size / Vector2(world.world_size) * map_rect().size), zone_colors.get(zone_name, Color("#a1bd89")))
	var road_roles: Array[String] = world.world_builder.visible_path_roles()
	var roads: Array[PackedVector2Array] = world.world_builder.visible_paths()
	for index in range(roads.size()):
		var points := PackedVector2Array()
		for point in roads[index]:
			points.append(world_to_map(point))
		var main_road := index < road_roles.size() and road_roles[index] == "main"
		draw_polyline(points, Color("#fcf0ce" if main_road else "#e8dbb9"), 2.8 if main_road else 1.5, true)
	for point in actor_points():
		draw_circle(point, 2.5, Color("#336ba8"))
	if is_instance_valid(world.explorer.actor):
		draw_circle(world_to_map(world.explorer.actor.global_position), 4.0, Color("#237bb5"))
		draw_arc(world_to_map(world.explorer.actor.global_position), 5.0, 0.0, TAU, 16, Color.WHITE, 1.0)
	for point in actor_points(true):
		draw_circle(point, 2.0, Color("#ae5878"))
	# Hidden agents stay on the map, dimmed.
	for point in actor_points(false, true):
		draw_circle(point, 2.5, Color("#336ba8", 0.3))
	for point in actor_points(true, true):
		draw_circle(point, 2.0, Color("#ae5878", 0.3))
	var bounds := camera_world_rect()
	if bounds.has_area():
		draw_rect(Rect2(world_to_map(bounds.position), bounds.size / Vector2(world.world_size) * map_rect().size), Color("#fffdf1"), false, 1.5)
	draw_rect(map_rect(), Color("#64835c"), false, 1.0)
	# Legend as a hover tooltip strip on top of the map (the map ignores the mouse, so no Godot tooltip).
	if map_rect().has_point(get_local_mouse_position()):
		var strip := Rect2(map_rect().position + Vector2(2, 2), Vector2(map_rect().size.x - 4.0, 16))
		draw_rect(strip, Color("#fff9eb", 0.92))
		draw_circle(strip.position + Vector2(6, 8), 2.5, Color("#336ba8"))
		draw_string(font, strip.position + Vector2(12, 12), "캐릭터", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#304e35"))
		draw_circle(strip.position + Vector2(54, 8), 2.0, Color("#ae5878"))
		draw_string(font, strip.position + Vector2(60, 12), "주민 · 흰 테두리: 화면", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#304e35"))


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fff9eb", 0.94)
	style.border_color = Color("#a8c991")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	return style
