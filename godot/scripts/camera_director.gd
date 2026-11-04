extends Node

# Owns camera intent only: zoom/drag/follow, Quick Focus, G group camera, T auto tour,
# social moment emphasis and offscreen companion labels. Reads world state, never changes actors.
const CameraMath := preload("res://scripts/rules/camera_math.gd")
const OrcaRules := preload("res://scripts/rules/orca_rules.gd")
const TOUR_DWELL_SECONDS := 10.0
const ZOOM_STEP := 1.12
const ZOOM_MAX := 1.55
# macOS sends trackpad scroll as PanGesture with delta = scroll points * 0.03; ~33 restores 1:1 finger travel.
# Direction follows Godot's 2D editor (camera moves along +delta), which already carries the OS natural-scroll setting.
const PAN_GESTURE_SPEED := 32.0
var world: Node2D
var drag_camera := false
var left_press_pending := false
var left_dragging := false
var left_click_ready := false
var left_press_position := Vector2.ZERO
var follow_selected := false
var focus_tween: Tween
var auto_camera_tour := false
var tour_target_key := ""
var tour_target_slot := -1
var tour_remaining := 0.0
var camera_before_tour := {}
var tour_forced_village_view := false
var group_camera_run_id := ""
var camera_before_group := {}
var group_camera_fits := true
var companion_indicators := {}
var event_indicator: Button
var social_focus_remaining := 0.0
var social_focus_indices: Array[int] = []
var social_focus_returning := false
# Called by the world at its original point in _process (set_process(false) on this node).
func _process(delta: float) -> void:
	var camera: Camera2D = world.camera
	if world.house_interior.room.visible:
		pass
	elif auto_camera_tour:
		update_auto_camera_tour(delta)
	elif not group_camera_run_id.is_empty():
		update_group_camera(delta)
	update_companion_indicators()
	update_event_indicator()
	if not world.house_interior.room.visible and follow_selected and not world.agents.is_empty() and (focus_tween == null or not focus_tween.is_running()):
		camera.global_position = world.resident_manager.orca_residents[world.monitor_panel.selected_key].global_position if world.resident_manager.orca_residents.has(world.monitor_panel.selected_key) else world.agents[world.selected_agent].global_position


# Returns true when the event is a camera input; the world then stops handling it.
func handle_unhandled_input(event: InputEvent) -> bool:
	var camera: Camera2D = world.camera
	var monitor_panel = world.monitor_panel
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if world.control_panel.controls_help.visible or (focus_owner != null and focus_owner != monitor_panel.agent_list):
			return true
		world.explorer.follow_camera = false
		if auto_camera_tour:
			stop_auto_camera_tour(true)
		else:
			camera_before_tour = {"position": camera.global_position, "zoom": camera.zoom, "follow": follow_selected}
			exit_group_camera(false)
			if focus_tween != null:
				focus_tween.kill()
			drag_camera = false
			follow_selected = false
			monitor_panel.follow_button.set_pressed_no_signal(false)
			if not world.village_view_mode:
				world.village_view_mode = true
				tour_forced_village_view = true
				world.control_panel.update_village_panels()
			auto_camera_tour = true
			update_auto_camera_tour(0.0)
		get_viewport().set_input_as_handled()
		return true
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_G:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if world.control_panel.controls_help.visible or (focus_owner != null and focus_owner != monitor_panel.agent_list):
			return true
		world.explorer.follow_camera = false
		stop_auto_camera_tour(false)
		if not group_camera_run_id.is_empty():
			exit_group_camera(true)
		elif monitor_panel.view_mode.selected == 0:
			var record: Dictionary = world.registry.records.get(monitor_panel.selected_key, {})
			var run_id := String(record.get("runId", "")).strip_edges()
			if record.get("provider", "") == "orca" and world.orca_slots.has(monitor_panel.selected_key) and not run_id.is_empty():
				group_camera_run_id = run_id
				if group_camera_indices().size() >= 2:
					camera_before_group = {"position": camera.global_position, "zoom": camera.zoom, "follow": follow_selected}
					if focus_tween != null:
						focus_tween.kill()
					follow_selected = false
					monitor_panel.follow_button.set_pressed_no_signal(false)
					update_group_camera()
				else:
					group_camera_run_id = ""
					world.status_label.text = "그룹 카메라: 같은 Run의 배정 캐릭터가 2명 이상 필요합니다."
			else:
				world.status_label.text = "그룹 카메라: runId가 확인된 배정 Live Orca Worker를 선택하세요."
		get_viewport().set_input_as_handled()
		return true
	if event is InputEventKey and event.pressed and event.keycode == KEY_0:
		stop_auto_camera_tour(false)
		exit_group_camera(false)
		camera.zoom = Vector2.ONE
		get_viewport().set_input_as_handled()
		return true
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if world.control_panel.controls_help.visible or (focus_owner != null and focus_owner != monitor_panel.agent_list):
			return true
		fit_world()
		get_viewport().set_input_as_handled()
		return true
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				left_press_pending = true
				left_dragging = false
				left_click_ready = false
				left_press_position = event.position
				return true
			var was_click := left_press_pending and not left_dragging
			left_press_pending = false
			left_click_ready = was_click
			if left_dragging:
				left_dragging = false
				drag_camera = false
				return true
			return false
		if event.button_index in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			drag_camera = event.pressed
			if drag_camera:
				_begin_manual_drag()
			return true
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_by(ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_STEP)
			return true
	elif event is InputEventGesture and _pointer_over_ui():
		# MOUSE_FILTER_STOP blocks wheel clicks but lets gestures fall through, so panels must swallow them here.
		return true
	elif event is InputEventMagnifyGesture:
		zoom_by(event.factor)
		return true
	elif event is InputEventPanGesture:
		_begin_manual_drag()
		camera.global_position = clamp_to_world(camera.global_position + event.delta * PAN_GESTURE_SPEED / camera.zoom)
		return true
	elif event is InputEventMouseMotion:
		if left_press_pending:
			if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
				left_press_pending = false
				left_dragging = false
				drag_camera = false
				return false
			if not left_dragging and event.position.distance_to(left_press_position) >= 6.0:
				left_dragging = true
				drag_camera = true
				_begin_manual_drag()
		if drag_camera:
			camera.position -= event.relative / camera.zoom
			return true
	return false


func _pointer_over_ui() -> bool:
	var control := get_viewport().gui_get_hovered_control()
	while control != null:
		if control.mouse_filter == Control.MOUSE_FILTER_STOP:
			return true
		control = control.get_parent_control()
	return false


# Wheel, pinch and the minimap +/- buttons share these limits; Follow is kept, tour/group stop.
func zoom_limits() -> Vector2:
	# The floor is the F/전체 fit (whole map with a small margin), so the opening view and fit_world are never below it and the − button works.
	var view := world.get_viewport_rect().size
	var low := minf(view.x / float(world.world_size.x), view.y / float(world.world_size.y)) * 0.96
	return Vector2(low, maxf(low, ZOOM_MAX))


func zoom_by(factor: float) -> void:
	stop_auto_camera_tour(false)
	exit_group_camera(false)
	var limits := zoom_limits()
	world.camera.zoom = Vector2.ONE * clampf(world.camera.zoom.x * factor, limits.x, limits.y)


# F key and the minimap fit button.
func fit_world() -> void:
	world.explorer.follow_camera = false
	stop_auto_camera_tour(false)
	exit_group_camera(false)
	if focus_tween != null:
		focus_tween.kill()
	follow_selected = false
	world.monitor_panel.follow_button.set_pressed_no_signal(false)
	world.camera.position = Vector2(world.world_size) / 2.0
	world.camera.zoom = Vector2.ONE * minf(world.get_viewport_rect().size.x / world.world_size.x, world.get_viewport_rect().size.y / world.world_size.y) * 0.96
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()


func clamp_to_world(target: Vector2) -> Vector2:
	var half_view: Vector2 = world.get_viewport_rect().size / (world.camera.zoom * 2.0)
	var world_size: Vector2 = Vector2(world.world_size)
	return Vector2(
		clampf(target.x, half_view.x, maxf(half_view.x, world_size.x - half_view.x)),
		clampf(target.y, half_view.y, maxf(half_view.y, world_size.y - half_view.y))
	)


func _begin_manual_drag() -> void:
	world.explorer.follow_camera = false
	stop_auto_camera_tour(false)
	exit_group_camera(false)
	if focus_tween != null:
		focus_tween.kill()
	follow_selected = false
	if world.monitor_panel != null:
		world.monitor_panel.follow_button.set_pressed_no_signal(false)


# Quick Focus from the monitor list (also used by [ / ] cycling through the same signal).
func quick_focus(key: String) -> void:
	world.explorer.follow_camera = false
	stop_auto_camera_tour(false)
	exit_group_camera(false)
	# A hidden agent only opens its details; the camera stays where it is.
	if world.actor_visibility.is_hidden(key):
		if focus_tween != null:
			focus_tween.kill()
		follow_selected = false
		world.monitor_panel.follow_button.set_pressed_no_signal(false)
		return
	var index: int = world.actor_keys.find(key)
	if focus_tween != null:
		focus_tween.kill()
	if index >= 0:
		focus_tween = create_tween()
		focus_tween.tween_property(world.camera, "global_position", world.agents[index].global_position, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	elif world.resident_manager.orca_residents.has(key):
		follow_selected = false
		world.monitor_panel.follow_button.set_pressed_no_signal(false)
		focus_tween = create_tween()
		focus_tween.tween_property(world.camera, "global_position", world.resident_manager.orca_residents[key].global_position, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	elif follow_selected:
		follow_selected = false
		world.monitor_panel.follow_button.set_pressed_no_signal(false)


func set_follow(enabled: bool) -> void:
	world.explorer.follow_camera = false
	stop_auto_camera_tour(false)
	exit_group_camera(false)
	follow_selected = enabled


# Direct selection, map switches and similar explicit actions take the camera back.
func release_to_manual() -> void:
	stop_auto_camera_tour(false)
	exit_group_camera(false)
	if focus_tween != null:
		focus_tween.kill()


func focus_map_point(target: Vector2) -> void:
	world.explorer.follow_camera = false
	release_to_manual()
	drag_camera = false
	follow_selected = false
	world.monitor_panel.follow_button.set_pressed_no_signal(false)
	world.camera.global_position = clamp_to_world(target)
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()


# Slot release: the selected Worker loses Follow and its offscreen label disappears.
func forget_slot(key: String) -> void:
	if world.monitor_panel.selected_key == key:
		if not camera_before_group.is_empty():
			camera_before_group.follow = false
		if focus_tween != null:
			focus_tween.kill()
		follow_selected = false
		world.monitor_panel.follow_button.set_pressed_no_signal(false)
	if companion_indicators.has(key):
		companion_indicators[key].free()
		companion_indicators.erase(key)


func tour_worker_keys() -> Array[String]:
	var keys: Array[String] = []
	if world.orca_connection == "connected":
		# Current snapshot membership, not retained history or Provider Session IDs.
		for run in world.orca_runs:
			if typeof(run) != TYPE_DICTIONARY:
				continue
			for worker in run.get("workers", []):
				if typeof(worker) != TYPE_DICTIONARY:
					continue
				var key := "orca:" + String(worker.get("dispatchId", ""))
				if not world.orca_slots.has(key) or keys.has(key) or world.actor_visibility.is_hidden(key):
					continue
				var index: int = world.orca_slots[key]
				var record: Dictionary = world.registry.records.get(key, {})
				if index >= 0 and index < world.agents.size() and world.actor_keys[index] == key and record.get("provider", "") == "orca" and OrcaRules.is_active(record):
					keys.append(key)
	for key in world.live_sessions:
		if world.actor_visibility.is_hidden(key):
			continue
		var index: int = world.live_sessions[key]
		var record: Dictionary = world.registry.records.get(key, {})
		if index >= 0 and index < world.agents.size() and world.actor_keys[index] == key and record.get("provider", "") in ["claude", "codex"] and OrcaRules.is_active(record) and record.get("lastEvent", "") != "session_end":
			keys.append(key)
	keys.sort_custom(func(a: String, b: String) -> bool: return world.actor_keys.find(a) < world.actor_keys.find(b))
	return keys


func stop_auto_camera_tour(restore: bool) -> void:
	if not auto_camera_tour:
		return
	auto_camera_tour = false
	tour_target_key = ""
	tour_target_slot = -1
	tour_remaining = 0.0
	if tour_forced_village_view:
		world.village_view_mode = false
		world.control_panel.update_village_panels()
	tour_forced_village_view = false
	if restore and not camera_before_tour.is_empty():
		world.camera.global_position = camera_before_tour.position
		world.camera.zoom = camera_before_tour.zoom
		follow_selected = camera_before_tour.follow
		world.monitor_panel.follow_button.set_pressed_no_signal(follow_selected)
	camera_before_tour.clear()
	world.status_label.text = "자동 투어 종료 · T: 다시 시작"


func update_auto_camera_tour(delta: float) -> void:
	var camera: Camera2D = world.camera
	var keys := tour_worker_keys()
	if keys.is_empty():
		tour_target_key = ""
		tour_remaining = 0.0
		world.status_label.text = "자동 투어: 배정 Live 에이전트 대기 중 · T: 이전 카메라 복원"
		return
	if not keys.has(tour_target_key):
		tour_target_key = keys[0]
		for key in keys:
			if world.actor_keys.find(key) >= tour_target_slot:
				tour_target_key = key
				break
		tour_remaining = TOUR_DWELL_SECONDS
	else:
		tour_remaining -= delta
		if tour_remaining <= 0.0:
			tour_target_key = keys[(keys.find(tour_target_key) + 1) % keys.size()]
			tour_remaining = TOUR_DWELL_SECONDS
	tour_target_slot = world.actor_keys.find(tour_target_key)
	var screen := group_world_screen_rect()
	var target_zoom := Vector2.ONE * clampf(camera_before_tour.zoom.x, 0.8, 1.55)
	var target_position: Vector2 = world.agents[tour_target_slot].global_position + Vector2(0, -48) - (screen.get_center() - world.get_viewport_rect().size * 0.5) / target_zoom
	var weight := 1.0 - exp(-5.0 * delta)
	camera.zoom = camera.zoom.lerp(target_zoom, weight)
	camera.global_position = camera.global_position.lerp(target_position, weight)
	world.status_label.text = "자동 투어: %d/%d · %s · T: 이전 카메라 복원" % [keys.find(tour_target_key) + 1, keys.size(), world.agents[tour_target_slot].behavior_profile.display_name]


func group_camera_indices() -> Array[int]:
	var indices: Array[int] = []
	for key in world.orca_slots:
		var index: int = world.orca_slots[key]
		if world.registry.records.get(key, {}).get("runId", "") == group_camera_run_id and index >= 0 and index < world.agents.size() and world.actor_keys[index] == key and not indices.has(index) and not world.actor_visibility.is_hidden(key):
			indices.append(index)
	return indices


func exit_group_camera(restore: bool) -> void:
	for label in companion_indicators.values():
		label.free()
	companion_indicators.clear()
	social_focus_remaining = 0.0
	social_focus_indices.clear()
	social_focus_returning = false
	if group_camera_run_id.is_empty():
		return
	group_camera_run_id = ""
	if restore and not camera_before_group.is_empty():
		world.camera.global_position = camera_before_group.position
		world.camera.zoom = camera_before_group.zoom
		follow_selected = camera_before_group.follow
		world.monitor_panel.follow_button.set_pressed_no_signal(follow_selected)
	camera_before_group.clear()


func update_group_camera(delta: float = 0.0) -> void:
	var camera: Camera2D = world.camera
	var agents: Array = world.agents
	var indices := group_camera_indices()
	if indices.size() < 2:
		exit_group_camera(true)
		world.status_label.text = "그룹 카메라 종료: 같은 Run의 배정 캐릭터가 2명 미만입니다."
		return
	if social_focus_remaining > 0.0:
		for index in social_focus_indices:
			if not indices.has(index) or not world.social_director.social_available(index):
				social_focus_remaining = 0.0
				break
		social_focus_remaining = maxf(0.0, social_focus_remaining - delta)
		if social_focus_remaining > 0.0:
			indices = social_focus_indices.duplicate()
		else:
			social_focus_indices.clear()
	var points := []
	for index in indices:
		points.append(agents[index].global_position)
	var target := CameraMath.group_target(CameraMath.group_bounds(points), group_world_screen_rect(), world.get_viewport_rect().size, indices.size(), social_focus_remaining > 0.0)
	group_camera_fits = target["fits"]
	var target_zoom: Vector2 = target["zoom"]
	var target_position: Vector2 = target["position"]
	if social_focus_returning:
		var weight := 1.0 - exp(-8.0 * delta)
		camera.zoom = camera.zoom.lerp(target_zoom, weight)
		camera.global_position = camera.global_position.lerp(target_position, weight)
		if social_focus_remaining <= 0.0 and camera.global_position.distance_to(target_position) < 0.1 and camera.zoom.distance_to(target_zoom) < 0.001:
			social_focus_returning = false
	else:
		camera.zoom = target_zoom
		camera.global_position = target_position
	world.status_label.text = "그룹 카메라: %d명 · G: 이전 카메라 복원" % indices.size() if group_camera_fits else "그룹 카메라: 최소 배율 0.8에서도 모두 담을 수 없습니다."


func group_world_screen_rect() -> Rect2:
	var monitor_panel = world.monitor_panel
	var overview_panel = world.overview_panel
	var attention_panel = world.attention_panel
	var screen := Rect2(Vector2(16, 88), world.get_viewport_rect().size - Vector2(32, 104))
	if monitor_panel.visible:
		screen.size.x = maxf(1.0, monitor_panel.position.x - 16.0 - screen.position.x)
	elif world.control_panel.controls_host.visible:
		screen.size.x = maxf(1.0, world.control_panel.controls_host.position.x - 16.0 - screen.position.x)
	if overview_panel.visible or attention_panel.visible:
		var left_edge: float = maxf(overview_panel.position.x + overview_panel.size.x if overview_panel.visible else 0.0, attention_panel.position.x + attention_panel.size.x if attention_panel.visible else 0.0) + 16.0
		screen.size.x = maxf(1.0, screen.end.x - left_edge)
		screen.position.x = left_edge
	screen.size = Vector2(maxf(1.0, screen.size.x), maxf(1.0, screen.size.y))
	return screen


func update_companion_indicators() -> void:
	var agents: Array = world.agents
	var eligible := {}
	if not group_camera_run_id.is_empty() and world.monitor_panel.view_mode.selected == 0:
		for index in group_camera_indices():
			var key: String = world.actor_keys[index]
			if world.registry.records.get(key, {}).get("provider", "") == "orca" and world.registry.status(key) not in ["completed", "failed", "interrupted"]:
				eligible[key] = index
	for key in companion_indicators.keys():
		if not eligible.has(key):
			companion_indicators[key].free()
			companion_indicators.erase(key)
	if eligible.is_empty():
		return
	# Use the actual camera transform, including Camera2D's world limits.
	world.camera.force_update_scroll()
	var transform := get_viewport().get_canvas_transform()
	var screen := group_world_screen_rect()
	if screen.size.x <= 20.0 or screen.size.y <= 20.0:
		for key in eligible:
			if companion_indicators.has(key):
				companion_indicators[key].hide()
		return
	var obstacles: Array[Rect2] = []
	for panel in [world.control_panel.controls_help, world.status_label]:
		if panel.is_visible_in_tree():
			obstacles.append(panel.get_global_rect().grow(4.0))
	for bubble in world.agent_badges + world.agent_labels + world.social_effects:
		if is_instance_valid(bubble) and bubble.is_visible_in_tree():
			obstacles.append(bubble.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, bubble.size))
	for key in eligible:
		var index: int = eligible[key]
		var projected: Vector2 = transform * (agents[index].global_position + Vector2(0, -48))
		var showing: bool = companion_indicators.has(key) and companion_indicators[key].visible
		# Retain visibility until ten pixels inside; new indicators need six outside.
		var inside := screen.grow(-10.0 if showing else 6.0).has_point(projected)
		if inside:
			if companion_indicators.has(key):
				companion_indicators[key].hide()
			continue
		if not companion_indicators.has(key):
			var label := Label.new()
			label.name = "OffscreenCompanion%d" % index
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.add_theme_font_size_override("font_size", 14)
			label.add_theme_color_override("font_color", Color("#fff9e6"))
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#273d31", 0.96)
			style.set_corner_radius_all(6)
			style.set_content_margin_all(6)
			label.add_theme_stylebox_override("normal", style)
			world.get_node("../CanvasLayer").add_child(label)
			companion_indicators[key] = label
		var label: Label = companion_indicators[key]
		var direction := projected - screen.get_center()
		var arrows := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
		var arrow: String = arrows[posmod(roundi(direction.angle() / (PI / 4.0)), 8)]
		label.text = "%s %s" % [agents[index].behavior_profile.display_name, arrow]
		label.size = label.get_combined_minimum_size()
		label.show()
		# Pick the nearest edge position that avoids other labels and world bubbles.
		var safe := screen.grow(-6.0)
		var limit := safe.end - label.size
		var ideal := projected.clamp(safe.position, limit)
		var candidates: Array[Vector2] = [Vector2(safe.position.x, ideal.y), Vector2(limit.x, ideal.y), Vector2(ideal.x, safe.position.y), Vector2(ideal.x, limit.y)]
		for y in range(ceili(safe.position.y), floori(limit.y) + 1, 8):
			candidates.append(Vector2(safe.position.x, y))
			candidates.append(Vector2(limit.x, y))
		for x in range(ceili(safe.position.x), floori(limit.x) + 1, 8):
			candidates.append(Vector2(x, safe.position.y))
			candidates.append(Vector2(x, limit.y))
		var best := ideal
		var best_score := INF
		for candidate in candidates:
			var rect := Rect2(candidate, label.size)
			var score := (rect.get_center() - projected).length_squared()
			for obstacle in obstacles:
				if rect.grow(3.0).intersects(obstacle):
					score += 10000000.0
			if score < best_score:
				best_score = score
				best = candidate
		label.position = best
		obstacles.append(label.get_rect())


func update_event_indicator() -> void:
	var active: Dictionary = world.world_events.active
	if world.house_interior.room.visible or active.is_empty():
		if event_indicator != null:
			event_indicator.hide()
		return
	var actor: Node2D
	for participant in active.get("participants", []):
		if is_instance_valid(participant.get("actor")):
			actor = participant.actor
			break
	if actor == null:
		for observer in active.get("observers", []):
			if is_instance_valid(observer) and observer is Node2D:
				actor = observer
				break
	if actor == null:
		if event_indicator != null:
			event_indicator.hide()
		return
	world.camera.force_update_scroll()
	var screen := group_world_screen_rect().grow(-8.0)
	var projected := get_viewport().get_canvas_transform() * actor.global_position
	if screen.size.x < 80.0 or screen.size.y < 40.0 or screen.has_point(projected):
		if event_indicator != null:
			event_indicator.hide()
		return
	if event_indicator == null:
		event_indicator = Button.new()
		event_indicator.name = "OffscreenEvent"
		event_indicator.focus_mode = Control.FOCUS_NONE
		event_indicator.add_theme_font_size_override("font_size", 13)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#624d35", 0.96)
		style.set_corner_radius_all(7)
		style.set_content_margin_all(7)
		event_indicator.add_theme_stylebox_override("normal", style)
		world.get_node("../CanvasLayer").add_child(event_indicator)
		event_indicator.pressed.connect(focus_active_event)
	var direction := projected - screen.get_center()
	var arrows := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
	var arrow: String = arrows[posmod(roundi(direction.angle() / (PI / 4.0)), 8)]
	event_indicator.text = "✦ 사건 %s" % arrow
	event_indicator.tooltip_text = String(active.get("event", {}).get("title", "마을 사건")) + " · 누르면 해당 장소로 이동"
	event_indicator.size = event_indicator.get_combined_minimum_size()
	var limit := screen.end - event_indicator.size
	event_indicator.position = projected.clamp(screen.position, limit)
	event_indicator.show()


func focus_active_event() -> void:
	var active: Dictionary = world.world_events.active
	for participant in active.get("participants", []):
		if is_instance_valid(participant.get("actor")):
			focus_map_point(participant.actor.global_position)
			return
	for observer in active.get("observers", []):
		if is_instance_valid(observer) and observer is Node2D:
			focus_map_point(observer.global_position)
			return


func focus_social_moment(phase: String) -> void:
	var social_scene: Dictionary = world.social_director.social_scene
	# Explicit tour ownership takes priority over social camera emphasis.
	if auto_camera_tour:
		return
	if phase not in ["greet", "encourage"] or social_scene.is_empty():
		return
	var seen: Array = social_scene.get("camera_phases", [])
	if seen.has(phase):
		return
	seen.append(phase)
	social_scene["camera_phases"] = seen
	if group_camera_run_id.is_empty() or social_scene.run_id != group_camera_run_id or social_scene.mock_success or world.orca_connection != "connected":
		return
	var indices: Array = social_scene.indices
	if indices.size() != 2:
		return
	var assigned := group_camera_indices()
	for index in indices:
		if not assigned.has(index) or not world.social_director.social_available(index):
			return
	# Only the existing scene phase starts this timer; snapshots cannot extend it.
	social_focus_indices.assign(indices)
	social_focus_remaining = 1.5
	social_focus_returning = true
