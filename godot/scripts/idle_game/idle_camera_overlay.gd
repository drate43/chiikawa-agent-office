extends Control

var controller: Node
var minimap: Control
var map_controls := HBoxContainer.new()
signal zoom_changed


class Minimap extends Control:
	const Terrain := preload("res://scripts/idle_game/idle_open_ground.gd")
	const MapModes := preload("res://scripts/idle_game/idle_map_modes.gd")
	var controller: Node

	func _draw() -> void:
		if controller == null:
			return
		var bounds: Rect2 = controller.bounds
		if not bounds.has_area():
			return
		var ratio := size / bounds.size
		draw_set_transform(-bounds.position * ratio, 0.0, ratio)
		Terrain.draw_ground(self, _map_mode(), bounds, null, {}, {})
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


func configure(camera_controller: Node) -> void:
	controller = camera_controller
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
	map_controls.position = Vector2(4, 4)
	map_controls.add_theme_constant_override("separation", 3)
	var commands := [
		["−", "지도 축소", func() -> void: _zoom_by_key(KEY_MINUS)],
		["+", "지도 확대", func() -> void: _zoom_by_key(KEY_PLUS)],
		["전체", "전체 지도 보기", func() -> void: _zoom_by_key(KEY_0)],
	]
	for command: Array in commands:
		var button := Button.new()
		button.text = command[0]
		button.tooltip_text = command[1]
		button.custom_minimum_size = Vector2(28, 26)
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


func _draw() -> void:
	if controller == null:
		return
	var camera: Camera2D = controller.camera
	var view_size := camera.get_viewport_rect().size
	var view_rect := Rect2(Vector2.ZERO, view_size)
	for index in controller.actors.size():
		var actor = controller.actors[index]
		if not is_instance_valid(actor) or not actor.is_visible_in_tree():
			continue
		var screen: Vector2 = (actor.global_position - camera.global_position) * camera.zoom + view_size / 2.0
		if view_rect.has_point(screen):
			continue
		var edge := screen.clamp(Vector2(22, 22), view_size - Vector2(22, 22))
		draw_circle(edge, 10.0, Color.SKY_BLUE if index in controller.live_indices else Color.LIGHT_GOLDENROD)
		draw_string(ThemeDB.fallback_font, edge + Vector2(-4, 4), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.BLACK)
