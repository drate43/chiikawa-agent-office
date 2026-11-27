extends SceneTree

const CameraController := preload("res://scripts/idle_game/idle_camera_controller.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1440, 810)
	root.add_child(viewport)
	var camera := Camera2D.new()
	viewport.add_child(camera)
	var controller := CameraController.new()
	viewport.add_child(controller)
	var bounds := Rect2(0, 0, 3200, 1575)
	var resident := Node2D.new()
	viewport.add_child(resident)
	resident.position = bounds.end - Vector2(50, 50)
	controller.configure(camera, bounds, [resident])
	controller._set_zoom(controller.full_zoom * 1.5)
	var ok := true
	for size in [Vector2i(640, 980), Vector2i(2100, 600), Vector2i(1440, 810)]:
		viewport.size = size
		await process_frame
		ok = ok and is_equal_approx(camera.zoom.x / controller.full_zoom, 1.5)
		for corner in [Vector2.ZERO, bounds.end]:
			controller.move_to(corner)
			var half := Vector2(size) / (2.0 * camera.zoom.x)
			ok = ok and bounds.grow(0.01).encloses(Rect2(camera.global_position - half, half * 2.0))
		controller.show_all()
		var visible_size := Vector2(size) / camera.zoom.x
		ok = ok and bounds.grow(0.01).encloses(Rect2(camera.global_position - visible_size / 2.0, visible_size))
		controller._set_zoom(controller.full_zoom * 1.5)
	controller.move_to(bounds.end)
	controller.set_live_indices([0])
	ok = ok and controller.toggle_tour()
	viewport.size = Vector2i(700, 900)
	await process_frame
	controller.toggle_tour()
	var restored_size := Vector2(viewport.size) / camera.zoom.x
	ok = ok and is_equal_approx(camera.zoom.x / controller.full_zoom, 1.5)
	ok = ok and bounds.grow(0.01).encloses(Rect2(camera.global_position - restored_size / 2.0, restored_size))
	viewport.free()
	print("IDLE CAMERA RESIZE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
