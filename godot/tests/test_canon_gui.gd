extends SceneTree

const InspectorPanel = preload("res://addons/character_canon_inspector/inspector_panel.gd")
const CanonData = preload("res://addons/character_canon_inspector/canon_data.gd")
const SAMPLE := "res://assets/samples/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1500, 900)
	var panel: Control = InspectorPanel.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel._open_image(SAMPLE + "sample_reference.png", "reference")
	panel._open_image(SAMPLE + "sample_walk_8dir.png", "sheet")
	panel.direction_choice.select(4)
	panel.frame_choice.value = 2
	panel._refresh_frame()
	var slider: HSlider = panel.find_children("*", "HSlider", true, false)[0]
	for opacity in [0, 50, 100]:
		slider.value = opacity
		await process_frame
		await process_frame
		var image := root.get_texture().get_image()
		var error := image.save_png("/private/tmp/canon_gui_alpha%d.png" % opacity)
		if error != OK:
			quit(1)
			return
	slider.value = 50
	var contact_sheet := Image.create_empty(384 * 4, 384 * 8, false, Image.FORMAT_RGBA8)
	for direction in range(8):
		panel.direction_choice.select(direction)
		for frame in range(4):
			panel.frame_choice.value = frame
			panel._refresh_frame()
			await process_frame
			await process_frame
			var rendered := root.get_texture().get_image()
			var cell := rendered.get_region(Rect2i(179, 253, 384, 384))
			contact_sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(frame * 384, direction * 384))
	if contact_sheet.save_png("/private/tmp/canon_gui_32frames.png") != OK:
		quit(1)
		return
	panel.direction_choice.select(4)
	panel.frame_choice.value = 0
	panel._refresh_frame()
	panel._toggle_playback()
	await create_timer(0.4).timeout
	var played_frame := int(panel.frame_choice.value)
	panel._toggle_playback()
	await create_timer(0.25).timeout
	if played_frame == 0 or int(panel.frame_choice.value) != played_frame:
		push_error("GUI playback did not advance and pause")
		quit(1)
		return
	print("GUI playback advanced and paused at frame %d" % played_frame)
	panel.frame_choice.value = 2
	panel._refresh_frame()
	var spins := panel.find_children("*", "SpinBox", true, false)
	spins[0].value = 12
	spins[1].value = -8
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	panel.viewer.call("_gui_input", wheel)
	await process_frame
	await process_frame
	if root.get_texture().get_image().save_png("/private/tmp/canon_gui_shift_zoom.png") != OK:
		quit(1)
		return
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	panel.viewer.call("_gui_input", wheel)
	if not is_equal_approx(panel.viewer.zoom, 3.0):
		push_error("GUI wheel zoom-out failed")
		quit(1)
		return
	var part := "귀 모양과 위치"
	var review_controls: Dictionary = panel.part_controls[part]
	review_controls.status.select(2)
	review_controls.memo.text = "GUI smoke"
	panel._store_review(part)
	panel._file_selected("/private/tmp/canon_gui_review.json", "save")
	panel.record = CanonData.new_record()
	panel._file_selected("/private/tmp/canon_gui_review.json", "load")
	if panel.part_controls[part].memo.text != "GUI smoke" or panel.part_controls[part].status.selected != 2:
		push_error("GUI review JSON restore failed")
		quit(1)
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("/private/tmp/canon_gui_review.png")
	var edited_sheet := Image.new()
	if edited_sheet.load(ProjectSettings.globalize_path(SAMPLE + "sample_walk_8dir.png")) != OK:
		quit(1)
		return
	var temp_sheet := "/private/tmp/canon_gui_temp_sheet.png"
	edited_sheet.save_png(temp_sheet)
	panel._open_image(temp_sheet, "sheet")
	panel._reset_review()
	panel.record.manual_approved = true
	edited_sheet.set_pixel(0, 0, Color.RED)
	edited_sheet.save_png(temp_sheet)
	panel._check_image_changes()
	if not panel.record.stale or panel.record.manual_approved or not panel.status_label.text.begins_with("STALE"):
		push_error("GUI stale state failed")
		quit(1)
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("/private/tmp/canon_gui_stale.png")
	print("GUI review save/restore and stale state passed")
	panel._show_dialog("reference")
	await process_frame
	await process_frame
	var dialog_image := root.get_texture().get_image()
	var dialog_error := dialog_image.save_png("/private/tmp/canon_gui_dialog.png")
	print("GUI captures saved: %s" % dialog_error)
	quit(0 if dialog_error == OK else 1)
