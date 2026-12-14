extends Control

const VillageUI := preload("res://scripts/idle_game/idle_ui_theme.gd")

var controller: Node
var hud: Control
var minimap: Minimap
var map_controls := HBoxContainer.new()
signal zoom_changed


class Minimap extends Control:
	const Terrain := preload("res://scripts/idle_game/idle_open_ground.gd")
	const MapModes := preload("res://scripts/idle_game/idle_map_modes.gd")
	var controller: Node
	var worn_tracks: Array[Dictionary] = []
	var frame := VillageUI.toolbar()

	func _draw() -> void:
		if controller == null:
			return
		var bounds: Rect2 = controller.bounds
		if not bounds.has_area():
			return
		draw_style_box(frame, Rect2(Vector2.ZERO, size).grow(5.0))
		var ratio := size / bounds.size
		draw_set_transform(-bounds.position * ratio, 0.0, ratio)
		Terrain.draw_ground(self, _map_mode(), bounds, null, {}, {}, null, {}, worn_tracks)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.12, 0.14, 0.18))
		for area: Dictionary in Terrain.map_features(_map_mode()).areas:
			var marker := (Vector2(area.center) - bounds.position) * ratio
			draw_circle(marker, 2.6, Color("#514334"))
			draw_circle(marker, 1.6, Color("#f5ddb1"))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.85, 0.8), false, 1.0)
		for index in controller.actors.size():
			var actor = controller.actors[index]
			if not is_instance_valid(actor) or not actor.is_visible_in_tree():
				continue
			var point: Vector2 = (actor.global_position - controller.bounds.position) / controller.bounds.size * size
			draw_circle(point, 5.0, Color("#40372f"))
			draw_circle(point, 3.5, Color.SKY_BLUE if index in controller.live_indices else Color.LIGHT_GOLDENROD)
		var camera: Camera2D = controller.camera
		var half_view: Vector2 = camera.get_viewport_rect().size / camera.zoom / 2.0
		var top_left: Vector2 = (camera.global_position - half_view - controller.bounds.position) / controller.bounds.size * size
		var view_size: Vector2 = half_view * 2.0 / controller.bounds.size * size
		var visible_rect := Rect2(top_left, view_size).intersection(Rect2(Vector2.ZERO, size))
		draw_rect(visible_rect, Color.WHITE, false, 1.0)

	func _map_mode() -> String:
		if controller.bounds == Terrain.WORLD.BOUNDS:
			return "full"
		return "east" if controller.bounds == MapModes.EAST_BOUNDS else "base"

	func _get_tooltip(at_position: Vector2) -> String:
		if controller == null:
			return "클릭하거나 드래그해서 지도 이동"
		var selected := {}
		var nearest := 15.0
		for area: Dictionary in Terrain.map_features(_map_mode()).areas:
			var point: Vector2 = (Vector2(area.center) - controller.bounds.position) / controller.bounds.size * size
			var distance: float = point.distance_to(at_position)
			if distance < nearest:
				nearest = distance
				selected = area
		if selected.is_empty():
			return "클릭하거나 드래그해서 지도 이동"
		return "%s · %s\n클릭해서 보기" % [selected.title, selected.purpose]

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_move_camera(event.position)
		elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_move_camera(event.position)

	func _move_camera(point: Vector2) -> void:
		if controller == null or not controller.bounds.has_area() or size.x <= 0.0 or size.y <= 0.0:
			return
		var fraction := (point / size).clamp(Vector2.ZERO, Vector2.ONE)
		controller.move_to(controller.bounds.position + fraction * controller.bounds.size)
		accept_event()
		queue_redraw()


func configure(camera_controller: Node, hud_root: Control = null) -> void:
	controller = camera_controller
	hud = hud_root
	if hud != null:
		theme = hud.theme
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	minimap = Minimap.new()
	minimap.controller = controller
	minimap.size = Vector2(200, 112.5)
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.position = Vector2(-220, 15)
	minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(minimap)
	minimap.add_child(map_controls)
	map_controls.position = Vector2(5, 78)
	map_controls.add_theme_constant_override("separation", 3)
	var commands := [
		["−", "지도 축소", func() -> void: _zoom_by_key(KEY_MINUS)],
		["+", "지도 확대", func() -> void: _zoom_by_key(KEY_PLUS)],
		["전체", "전체 지도 보기", func() -> void: _zoom_by_key(KEY_0)],
	]
	for command: Array in commands:
		var button := Button.new()
		button.text = command[0]
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.tooltip_text = command[1]
		button.custom_minimum_size = Vector2(30, 28)
		button.pressed.connect(command[2])
		map_controls.add_child(button)


func _zoom_by_key(key: Key) -> void:
	var input := InputEventKey.new()
	input.keycode = key
	input.pressed = true
	controller.handle_input(input)
	zoom_changed.emit()
	minimap.queue_redraw()


func refresh() -> void:
	queue_redraw()
	minimap.queue_redraw()


func hud_rects() -> Array[Rect2]:
	var bounds: Array[Rect2] = []
	if minimap.is_visible_in_tree():
		bounds.append(minimap.get_global_rect())
	if hud != null:
		for item in hud.get_children():
			if item is Button or item is Panel or item is PanelContainer or (item is Label and not item.text.is_empty()):
				if item.is_visible_in_tree():
					bounds.append(item.get_global_rect())
	return bounds


static func _on_screen(actor: Node2D, view: Rect2) -> bool:
	return view.has_point(actor.global_position) or (actor.has_method("sprite_bounds") and view.intersects(actor.sprite_bounds()))


static func _edge_marker(screen: Vector2, view_size: Vector2, occupied: Array[Rect2]) -> Vector2:
	var margin := Vector2(22, 22)
	var edge := screen.clamp(margin, view_size - margin)
	var axis := Vector2.RIGHT if edge.y != screen.y else Vector2.DOWN
	for step in ceili(view_size.dot(axis) / 24.0):
		for side in [1, -1]:
			var point: Vector2 = edge + axis * step * 24.0 * side
			if point != point.clamp(margin, view_size - margin):
				continue
			if not occupied.any(func(rect: Rect2): return rect.has_point(point)):
				return point
	return Vector2.INF


func _draw() -> void:
	if controller == null:
		return
	var camera: Camera2D = controller.camera
	var view_size := camera.get_viewport_rect().size
	var world_size := view_size / camera.zoom
	var view_rect := Rect2(camera.global_position - world_size * 0.5, world_size)
	var occupied: Array[Rect2] = []
	for rect in hud_rects():
		occupied.append(rect.grow(12.0))
	for actor in controller.actors:
		if is_instance_valid(actor) and actor.is_visible_in_tree() and actor.has_method("sprite_bounds"):
			var box: Rect2 = actor.sprite_bounds()
			if view_rect.intersects(box):
				occupied.append(Rect2((box.position - view_rect.position) * camera.zoom, box.size * camera.zoom).grow(12))
	for index in controller.actors.size():
		var actor = controller.actors[index]
		if not is_instance_valid(actor) or not actor.is_visible_in_tree() or _on_screen(actor, view_rect):
			continue
		var screen: Vector2 = (actor.global_position - camera.global_position) * camera.zoom + view_size / 2.0
		var edge := _edge_marker(screen, view_size, occupied)
		if not edge.is_finite():
			continue
		occupied.append(Rect2(edge, Vector2.ZERO).grow(22))
		draw_circle(edge, 10.0, Color.SKY_BLUE if index in controller.live_indices else Color.LIGHT_GOLDENROD)
		draw_string(ThemeDB.fallback_font, edge + Vector2(-4, 4), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.BLACK)
