extends SceneTree

const Controller := preload("res://scripts/idle_game/idle_camera_controller.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE CAMERA FAIL: " + message)


func _key(code: Key, pressed := true) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	return event


func _run() -> void:
	var camera := Camera2D.new()
	root.add_child(camera)
	var actor := Node2D.new()
	root.add_child(actor)
	var controller := Controller.new()
	root.add_child(controller)
	var bounds := Rect2(0, 0, 1440, 810)
	controller.configure(camera, bounds, [actor])
	var original_zoom := camera.zoom.x
	_check(camera.global_position == bounds.get_center(), "initial full view centers the map")
	for i in 50:
		controller.handle_input(_key(KEY_PLUS))
	_check(is_equal_approx(camera.zoom.x, original_zoom * 3.0), "zoom is capped")
	controller.handle_input(_key(KEY_RIGHT))
	controller.tick(100.0)
	controller.handle_input(_key(KEY_RIGHT, false))
	var half_width := camera.get_viewport_rect().size.x / camera.zoom.x / 2.0
	_check(is_equal_approx(camera.global_position.x, bounds.end.x - half_width), "keyboard pan stays in bounds")
	actor.global_position = Vector2(900, 450)
	_check(controller.follow_actor(0), "resident can be followed")
	actor.global_position = Vector2(800, 400)
	controller.tick(0.1)
	_check(camera.global_position.is_equal_approx(actor.global_position), "follow tracks moving resident")
	controller.handle_input(_key(KEY_LEFT))
	_check(controller.follow_index == -1, "manual pan stops following")
	controller.handle_input(_key(KEY_LEFT, false))
	controller.handle_input(_key(KEY_0))
	_check(camera.global_position == bounds.get_center() and is_equal_approx(camera.zoom.x, original_zoom), "zero restores full view")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	controller.handle_input(wheel)
	_check(is_equal_approx(camera.zoom.x, original_zoom), "wheel cannot zoom out past full view")
	var neighborhood := Rect2(360, 205, 720, 400)
	controller.frame_area(neighborhood)
	_check(camera.global_position.is_equal_approx(neighborhood.get_center()) and camera.zoom.x > original_zoom,
		"neighborhood framing keeps both nearby scenes in view")
	var framed_zoom := camera.zoom
	controller.frame_area(Rect2(390, 210, 560, 380), true)
	_check(camera.zoom.is_equal_approx(framed_zoom), "user zoom survives neighborhood recentering")
	controller.handle_input(_key(KEY_0))
	_check(camera.global_position == bounds.get_center() and is_equal_approx(camera.zoom.x, original_zoom),
		"whole-map view remains available after neighborhood framing")
	controller.queue_free()
	actor.queue_free()
	camera.queue_free()
	if failures == 0:
		print("IDLE CAMERA CONTROLS PASS")
	quit(1 if failures else 0)
