extends Node

const ZOOM_STEP := 1.12
const MAX_ZOOM_MULTIPLIER := 3.0
const PAN_SPEED := 500.0

var camera: Camera2D
var bounds: Rect2
var actors: Array
var follow_index := -1
var full_zoom := 1.0
var framed_area := Rect2()
var dragging := false
var held_keys := {}
var live_indices: Array = []
var mode := ""
var mode_before := {}
var tour_index := 0
var tour_elapsed := 0.0
var social_indices: Array = []
var social_remaining := 0.0


func configure(target_camera: Camera2D, world_bounds: Rect2, residents: Array) -> void:
	camera = target_camera
	bounds = world_bounds
	actors = residents
	var viewport := camera.get_viewport()
	if not viewport.size_changed.is_connected(_on_viewport_resized):
		viewport.size_changed.connect(_on_viewport_resized)
	show_all()


func show_all() -> void:
	framed_area = Rect2()
	mode = ""
	mode_before.clear()
	follow_index = -1
	held_keys.clear()
	dragging = false
	full_zoom = _minimum_zoom()
	camera.zoom = Vector2.ONE * full_zoom
	camera.global_position = bounds.get_center()
	camera.force_update_scroll()


# Frame a neighborhood without changing the meaning of zoom and full-map controls.
func frame_area(area: Rect2, keep_zoom: bool = false) -> void:
	var visible_area := bounds.intersection(area)
	if not visible_area.has_area():
		return
	_cancel_mode(false)
	follow_index = -1
	held_keys.clear()
	dragging = false
	framed_area = visible_area if not keep_zoom else Rect2()
	if not keep_zoom:
		var viewport_size := camera.get_viewport_rect().size
		var fitted := minf(viewport_size.x / visible_area.size.x, viewport_size.y / visible_area.size.y)
		camera.zoom = Vector2.ONE * clampf(fitted, full_zoom, full_zoom * MAX_ZOOM_MULTIPLIER)
	camera.global_position = visible_area.get_center()
	_clamp_position()


func _minimum_zoom() -> float:
	var viewport_size := camera.get_viewport_rect().size
	return maxf(viewport_size.x / bounds.size.x, viewport_size.y / bounds.size.y)


func _on_viewport_resized() -> void:
	var minimum := _minimum_zoom()
	if minimum <= 0.0 or full_zoom <= 0.0:
		return
	var factor := minimum / full_zoom
	full_zoom = minimum
	if framed_area.has_area() and mode.is_empty():
		frame_area(framed_area)
		return
	camera.zoom *= factor
	if not mode_before.is_empty():
		mode_before.zoom *= factor
	if mode in ["group", "tour", "social"] or follow_index >= 0:
		tick(0.0)
	_clamp_position()


func follow_actor(index: int, minimum_multiplier := 1.0) -> bool:
	if index < 0 or index >= actors.size() or not is_instance_valid(actors[index]):
		return false
	_cancel_mode(false)
	framed_area = Rect2()
	# A close view requested from the album must preserve a closer manual zoom.
	var minimum := full_zoom * clampf(minimum_multiplier, 1.0, MAX_ZOOM_MULTIPLIER)
	if camera.zoom.x < minimum:
		camera.zoom = Vector2.ONE * minimum
	follow_index = index
	_update_follow()
	return true


func handle_input(event: InputEvent) -> bool:
	if event is InputEventKey:
		if event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			if event.pressed:
				_cancel_mode(false)
				framed_area = Rect2()
				held_keys[event.keycode] = true
				follow_index = -1
			else:
				held_keys.erase(event.keycode)
			return true
		if event.pressed and not event.echo:
			if event.keycode in [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD]:
				_set_zoom(camera.zoom.x * ZOOM_STEP)
				return true
			if event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
				_set_zoom(camera.zoom.x / ZOOM_STEP)
				return true
			if event.keycode in [KEY_0, KEY_KP_0]:
				show_all()
				return true
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = event.pressed
			if dragging:
				framed_area = Rect2()
				_cancel_mode(false)
				follow_index = -1
			return true
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(camera.zoom.x * ZOOM_STEP)
			return true
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(camera.zoom.x / ZOOM_STEP)
			return true
	if event is InputEventMouseMotion and dragging:
		camera.global_position -= event.relative / camera.zoom.x
		_clamp_position()
		return true
	return false


func tick(delta: float) -> void:
	var direction := Vector2(
		int(held_keys.has(KEY_RIGHT)) - int(held_keys.has(KEY_LEFT)),
		int(held_keys.has(KEY_DOWN)) - int(held_keys.has(KEY_UP))
	)
	if direction != Vector2.ZERO:
		camera.global_position += direction.normalized() * PAN_SPEED * delta / camera.zoom.x
		_clamp_position()
	elif mode == "tour":
		var valid := _valid_indices(live_indices)
		if valid.is_empty():
			_cancel_mode(true)
		else:
			tour_elapsed += delta
			if tour_elapsed >= 10.0:
				tour_elapsed = 0.0
				tour_index = (tour_index + 1) % valid.size()
			tour_index %= valid.size()
			camera.global_position = actors[valid[tour_index]].global_position
			_clamp_position()
	elif mode == "group":
		var valid := _valid_indices(live_indices)
		if valid.size() < 2:
			_cancel_mode(true)
		else:
			_frame_indices(valid)
	elif mode == "social":
		social_remaining -= delta
		var valid := _valid_indices(social_indices)
		if social_remaining <= 0.0 or valid.size() < 2:
			_cancel_mode(true)
		else:
			_frame_indices(valid)
	elif follow_index >= 0:
		_update_follow()


func _set_zoom(value: float) -> void:
	framed_area = Rect2()
	_cancel_mode(false)
	camera.zoom = Vector2.ONE * clampf(value, full_zoom, full_zoom * MAX_ZOOM_MULTIPLIER)
	_clamp_position()


func _update_follow() -> void:
	if follow_index >= actors.size() or not is_instance_valid(actors[follow_index]):
		follow_index = -1
		return
	camera.global_position = actors[follow_index].global_position
	_clamp_position()


func _clamp_position() -> void:
	var half_view := camera.get_viewport_rect().size / camera.zoom / 2.0
	var center := bounds.get_center()
	var min_pos := bounds.position + half_view
	var max_pos := bounds.end - half_view
	camera.global_position = Vector2(
		clampf(camera.global_position.x, min_pos.x, max_pos.x) if min_pos.x <= max_pos.x else center.x,
		clampf(camera.global_position.y, min_pos.y, max_pos.y) if min_pos.y <= max_pos.y else center.y
	)
	camera.force_update_scroll()


func set_live_indices(indices: Array) -> void:
	live_indices = indices.duplicate()


func toggle_tour() -> bool:
	if mode == "tour":
		_cancel_mode(true)
		return false
	if _valid_indices(live_indices).is_empty():
		return false
	_start_mode("tour")
	tour_index = 0
	tour_elapsed = 0.0
	camera.zoom = Vector2.ONE * minf(full_zoom * 2.0, full_zoom * MAX_ZOOM_MULTIPLIER)
	tick(0.0)
	return true


func toggle_group() -> bool:
	if mode == "group":
		_cancel_mode(true)
		return false
	if _valid_indices(live_indices).size() < 2:
		return false
	_start_mode("group")
	tick(0.0)
	return true


func emphasize_social(indices: Array, seconds: float) -> bool:
	if mode != "" or follow_index >= 0 or seconds <= 0.0 or _valid_indices(indices).size() < 2:
		return false
	_start_mode("social")
	social_indices = indices.duplicate()
	social_remaining = seconds
	tick(0.0)
	return true


func move_to(world_position: Vector2) -> void:
	framed_area = Rect2()
	_cancel_mode(false)
	follow_index = -1
	camera.global_position = world_position
	_clamp_position()


func _start_mode(next_mode: String) -> void:
	if mode != "":
		_cancel_mode(true)
	mode_before = {"position": camera.global_position, "zoom": camera.zoom, "follow": follow_index}
	mode = next_mode
	follow_index = -1
	held_keys.clear()
	dragging = false


func _cancel_mode(restore: bool) -> void:
	if mode == "":
		return
	if restore and not mode_before.is_empty():
		camera.global_position = mode_before.position
		camera.zoom = mode_before.zoom
		follow_index = int(mode_before.follow)
		_clamp_position()
	mode = ""
	mode_before.clear()


func _valid_indices(indices: Array) -> Array:
	var valid: Array = []
	for index in indices:
		if index is int and index >= 0 and index < actors.size() and is_instance_valid(actors[index]) and actors[index].is_visible_in_tree() and index not in valid:
			valid.append(index)
	return valid


func _frame_indices(indices: Array) -> void:
	var first: Vector2 = actors[indices[0]].global_position
	var min_point := first
	var max_point := first
	for index in indices:
		var point: Vector2 = actors[index].global_position
		min_point = min_point.min(point)
		max_point = max_point.max(point)
	var span := max_point - min_point + Vector2(300, 240)
	var size := camera.get_viewport_rect().size
	var fitted := minf(size.x / span.x, size.y / span.y)
	camera.zoom = Vector2.ONE * clampf(fitted, full_zoom, full_zoom * MAX_ZOOM_MULTIPLIER)
	camera.global_position = (min_point + max_point) / 2.0
	_clamp_position()
