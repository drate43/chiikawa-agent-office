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
	# Dock: folded right-side panels stack their bars in the top-right corner, then open where they were.
	var control_panel = world.control_panel
	var overview: Control = world.overview_panel
	var dragged: Vector2 = panel.position
	handle.collapse_button.pressed.emit()
	control_panel.floating_handles[overview].collapse_button.pressed.emit()
	for _frame in range(2):
		await process_frame
	var view: Vector2 = world.get_viewport_rect().size
	var overview_bar = control_panel.floating_handles[overview]
	if not handle.get_global_rect().end.x <= view.x - 11.0 or handle.position.y > 20.0 or overview_bar.position.y < handle.position.y + 25.0:
		_fail("Folded bars are not stacked in the top-right dock: %s %s" % [handle.position, overview_bar.position])
		return
	handle.collapse_button.pressed.emit()
	await process_frame
	if not panel.visible or panel.position != dragged or not handle.user_moved:
		_fail("Undocked panel did not reopen at its dragged position: %s" % panel.position)
		return
	var monitor: Control = world.monitor_panel
	monitor.show()
	world.control_panel.resize_ui()
	if monitor.position.y < 16.0 + 30.0:
		_fail("Right panel opens over the dock: %s" % monitor.position)
		return
	# Save and restore through a scratch file (headless never touches the real settings).
	var path := "user://floating_panels_fixture_%d.cfg" % OS.get_process_id()
	control_panel.panel_state_path = path
	control_panel.save_panel_state()
	var saved := ConfigFile.new()
	if saved.load(path) != OK or saved.get_value("panels", overview.name, {}).get("collapsed") != true or saved.get_value("panels", panel.name, {}).get("position") != dragged:
		_fail("Panel state was not saved")
		return
	overview_bar.collapse_button.pressed.emit()
	panel.position = Vector2(30, 40)
	handle.user_moved = false
	var restored: bool = control_panel.restore_panel_state()
	control_panel.panel_state_path = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if not restored or panel.position != dragged or not handle.user_moved or not overview_bar.collapsed:
		_fail("Panel state was not restored")
		return
	print("FLOATING PANELS PASS: drag, resize, independent collapse/expand for seven panels, top-right dock, saved layout")
	quit(0)


func _fail(message: String) -> void:
	push_error("FLOATING PANELS FAIL: " + message)
	quit(1)
