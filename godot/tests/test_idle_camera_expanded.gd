extends SceneTree

const Controller := preload("res://scripts/idle_game/idle_camera_controller.gd")
const MapModes := preload("res://scripts/idle_game/idle_map_modes.gd")
const Overlay := preload("res://scripts/idle_game/idle_camera_overlay.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE CAMERA EXPANDED FAIL: " + message)


func _run() -> void:
	var camera := Camera2D.new()
	root.add_child(camera)
	var a := Node2D.new()
	var b := Node2D.new()
	root.add_child(a)
	root.add_child(b)
	a.position = Vector2(400, 300)
	b.position = Vector2(1000, 500)
	var controller := Controller.new()
	root.add_child(controller)
	controller.configure(camera, MapModes.BASE_BOUNDS, [a, b])
	_check(not controller.toggle_tour() and not controller.toggle_group(), "empty live group cannot start")
	controller.set_live_indices([0, 1])
	_check(controller.toggle_tour(), "tour starts with live actors")
	var first := camera.global_position
	controller.tick(10.1)
	_check(camera.global_position != first, "tour advances")
	controller.set_live_indices([])
	controller.tick(0.1)
	_check(controller.mode == "" and camera.global_position == MapModes.BASE_BOUNDS.get_center(), "ended sessions restore view")
	controller.set_live_indices([0, 1])
	_check(controller.toggle_group(), "group frames live actors")
	b.hide()
	controller.tick(0.1)
	_check(controller.mode == "", "hidden actor is excluded from group")
	b.show()
	_check(controller.emphasize_social([0, 1], 1.0), "social focus starts")
	controller.tick(1.1)
	_check(controller.mode == "" and camera.global_position == MapModes.BASE_BOUNDS.get_center(), "social focus restores view")
	controller.toggle_tour()
	controller.move_to(Vector2(1000, 400))
	_check(controller.mode == "" and camera.global_position.x > 720.0, "manual minimap movement cancels tour")
	var resident := preload("res://scripts/idle_game/idle_resident.gd").new()
	root.add_child(resident)
	resident.position = Vector2(100, 222)
	resident.body_bounds = Rect2(-35, -80, 70, 80)
	var view := Rect2(0, 0, 200, 200)
	_check(Overlay._on_screen(resident, view), "a visible face needs no offscreen number")
	resident.position.y = 284
	_check(not Overlay._on_screen(resident, view), "show a number once the last pixel leaves")
	var occupied: Array[Rect2] = [resident.sprite_bounds().grow(12)]
	occupied[0].position.y = 140
	var bottom := Overlay._edge_marker(Vector2(100, 320), view.size, occupied)
	_check(bottom.y == 178 and not occupied[0].has_point(bottom), "a different offscreen resident cannot cover a visible face")
	occupied.append(Rect2(bottom, Vector2.ZERO).grow(22))
	_check(Overlay._edge_marker(Vector2(100, 321), view.size, occupied) != bottom, "separate neighboring numbers")
	resident.free()
	var overlay := Overlay.new()
	root.add_child(overlay)
	var hud := Control.new()
	root.add_child(hud)
	var prop := Button.new()
	prop.position = Vector2(60, 158)
	prop.size = Vector2(80, 40)
	hud.add_child(prop)
	overlay.configure(controller, hud)
	var blockers: Array[Rect2] = []
	for rect in overlay.hud_rects():
		blockers.append(rect.grow(12))
	var marker := Overlay._edge_marker(Vector2(100, 320), view.size, blockers)
	_check(marker.is_finite() and not prop.get_global_rect().grow(10).has_point(marker), "numbers clear visible prop buttons")
	_check(overlay.hud_rects().has(overlay.minimap.get_global_rect()), "numbers and labels reserve the current minimap")
	prop.hide()
	_check(not overlay.hud_rects().has(prop.get_global_rect()), "hidden controls free the marker lane")
	hud.queue_free()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = overlay.minimap.size * 0.5
	overlay.minimap._gui_input(click)
	_check(camera.global_position.is_equal_approx(MapModes.BASE_BOUNDS.get_center()), "minimap center maps to world center")
	var terrain := preload("res://scripts/idle_game/idle_open_ground.gd")
	controller.bounds = terrain.WORLD.BOUNDS
	var training_area: Dictionary = terrain.map_features("full").areas.filter(
		func(area: Dictionary) -> bool: return area.id == "training")[0]
	var training_center := Vector2(training_area.center)
	var east_point: Vector2 = training_center / controller.bounds.size * overlay.minimap.size
	_check(overlay.minimap._get_tooltip(east_point).begins_with("토벌장"), "eastern training ground can be identified on the minimap")
	click.position = east_point
	overlay.minimap._gui_input(click)
	_check(is_equal_approx(camera.global_position.x, training_center.x), "clicking the eastern region takes the camera there")
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = Vector2(80, 65)
	overlay.minimap._gui_input(motion)
	_check(camera.global_position.x < training_center.x, "dragging on the minimap pans the camera")
	overlay.map_controls.get_child(2).pressed.emit()
	var whole_zoom := camera.zoom.x
	overlay.map_controls.get_child(1).pressed.emit()
	_check(camera.zoom.x > whole_zoom, "visible plus control zooms in")
	overlay.map_controls.get_child(2).pressed.emit()
	_check(is_equal_approx(camera.zoom.x, whole_zoom), "visible full-map control resets zoom")

	for mode: String in ["base", "east", "full"]:
		controller.bounds = MapModes.BASE_BOUNDS if mode == "base" else MapModes.EAST_BOUNDS if mode == "east" else terrain.WORLD.BOUNDS
		for area: Dictionary in terrain.map_features(mode).areas:
			var point: Vector2 = (area.center - controller.bounds.position) / controller.bounds.size * overlay.minimap.size
			var tooltip: String = overlay.minimap._get_tooltip(point)
			_check(tooltip.begins_with(area.title) and String(area.purpose) in tooltip,
				"minimap explains the real destination and purpose: " + mode + "/" + String(area.id))
	overlay.queue_free()
	controller.queue_free()
	camera.queue_free()
	a.queue_free()
	b.queue_free()
	await process_frame
	if failures == 0:
		print("IDLE CAMERA EXPANDED PASS")
	quit(1 if failures else 0)
