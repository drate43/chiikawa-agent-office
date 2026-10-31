extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(3):
		await process_frame
	var panel: Control = world.control_panel.controls_host
	var handle = world.control_panel.floating_handles[panel]
	var start: Vector2 = panel.position
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.global_position = handle.global_position + Vector2(8, 8)
	handle._gui_input(press)
	var motion := InputEventMouseMotion.new()
	motion.global_position = press.global_position + Vector2(-80, 10)
	handle._input(motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.global_position = motion.global_position
	handle._gui_input(release)
	if not handle.user_moved or panel.position.x > start.x - 70.0:
		_fail("Controls panel did not move")
		return
	world.control_panel.resize_ui()
	if panel.position.x > start.x - 70.0:
		_fail("Resize discarded the dragged position")
		return
	for target in [panel, world.monitor_panel, world.overview_panel, world.attention_panel, world.minimap, world.control_panel.controls_help, world.debug_overlay.panel]:
		target.show()
		var target_handle = world.control_panel.floating_handles[target]
		target_handle._process(0.0)
		target_handle.collapse_button.pressed.emit()
		if target.visible or not target_handle.collapsed:
			_fail("Panel did not collapse: " + target.name)
			return
		target_handle.collapse_button.pressed.emit()
		if not target.visible or target_handle.collapsed:
			_fail("Panel did not expand: " + target.name)
			return
	print("FLOATING PANELS PASS: drag, resize, and independent collapse/expand for seven panels")
	quit(0)


func _fail(message: String) -> void:
	push_error("FLOATING PANELS FAIL: " + message)
	quit(1)
