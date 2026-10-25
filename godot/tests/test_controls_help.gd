extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(8):
		await process_frame
	world.control_panel.resize_ui()
	if not _expect(not world.control_panel.controls_help.visible and "F1" in world.status_label.text, "Help must start closed with an F1 hint"):
		return
	world.input_router.select_agent(1)
	var panel = world.monitor_panel
	panel.view_mode.grab_focus()
	var selected: String = panel.selected_key
	var zoom: Vector2 = world.camera.zoom
	await _press(KEY_F1)
	if not _expect(world.control_panel.controls_help.visible and root.gui_get_focus_owner() == null, "F1 did not open from a focused UI control"):
		return
	await _press(KEY_F1, true)
	if not _expect(world.control_panel.controls_help.visible, "Held F1 toggled repeatedly"):
		return
	for _frame in range(3):
		await process_frame
	var help_rect: Rect2 = world.control_panel.controls_help.get_global_rect()
	var guide: Label = world.control_panel.controls_help.find_child("Guide", true, false)
	print("CONTROLS HELP geometry: panel=%s guide=%s minimum=%s" % [help_rect, guide.size, guide.get_minimum_size()])
	if not _expect(Rect2(Vector2.ZERO, Vector2(root.size)).encloses(help_rect) and not help_rect.intersects(panel.get_global_rect()), "Help is clipped or covers the monitor at 900x600"):
		return
	if not _expect(guide.size.y >= guide.get_minimum_size().y and "Mock Agent 1" in guide.text and "Quick Focus" in guide.text, "Guide text is clipped or lacks the actual controls"):
		return
	await _wheel(help_rect.get_center())
	if not _expect(world.camera.zoom == zoom, "Wheel leaked from help into camera zoom"):
		return
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw()
		var screenshot := "/private/tmp/chiikawa-controls-help-900x600.png"
		if not _expect(root.get_texture().get_image().save_png(screenshot) == OK, "Help screenshot failed"):
			return
		print("CONTROLS HELP screenshot: " + screenshot)
	await _press(KEY_F1)
	if not _expect(not world.control_panel.controls_help.visible and root.gui_get_focus_owner() == panel.view_mode, "Close did not restore previous UI focus"):
		return
	if not _expect(panel.selected_key == selected and world.camera.zoom == zoom and panel.visible, "Help changed selection, zoom, or monitor visibility"):
		return
	panel.view_mode.release_focus()
	await _press(KEY_H)
	await _press(KEY_F1)
	if not _expect(world.village_view_mode and world.control_panel.controls_help.visible and not panel.visible, "F1 did not work in H viewing mode"):
		return
	world.camera.zoom = Vector2.ONE * 1.3
	await _press(KEY_0)
	if not _expect(world.camera.zoom == Vector2.ONE and world.control_panel.controls_help.visible, "0 reset regressed with help open"):
		return
	await _press(KEY_H)
	if not _expect(not world.village_view_mode and panel.visible and world.control_panel.controls_help.visible, "H restore regressed with help open"):
		return
	await _press(KEY_F1)
	# H can hide the saved focus owner while help is open; closing must not focus hidden UI.
	panel.view_mode.grab_focus()
	await _press(KEY_F1)
	await _press(KEY_H)
	await _press(KEY_F1)
	if not _expect(root.gui_get_focus_owner() == null and world.village_view_mode, "Close restored focus into a hidden monitor"):
		return
	await _press(KEY_H)
	world.mock_demo.start_mock_village_demo()
	await _press(KEY_F1)
	await _press(KEY_ESCAPE)
	if not _expect(world.mock_demo.mock_demo_phase.is_empty() and world.control_panel.controls_help.visible, "Help stole ESC from the Mock demo"):
		return
	await _press(KEY_F1)
	# A saved control can be removed by a UI refresh while help is open.
	var temporary := Button.new()
	panel.add_child(temporary)
	temporary.grab_focus()
	await _press(KEY_F1)
	temporary.queue_free()
	await process_frame
	await _press(KEY_F1)
	if not _expect(not world.control_panel.controls_help.visible and root.gui_get_focus_owner() == null, "Closing after a freed focus owner failed"):
		return
	print("CONTROLS HELP PASS: F1 toggle/echo/UI focus/restore, H, 0, ESC, mouse isolation, 900x600 layout")
	quit(0)


func _press(code: int, echo_key: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.echo = echo_key
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	event.echo = false
	root.push_input(event, true)


func _wheel(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_WHEEL_UP
	event.pressed = true
	root.push_input(event, true)
	await process_frame


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error("CONTROLS HELP FAIL: " + message)
	quit(1)
	return false
