extends SceneTree

const CanonData = preload("res://addons/character_canon_inspector/canon_data.gd")
const InspectorPanel = preload("res://addons/character_canon_inspector/inspector_panel.gd")
const SAMPLE := "res://assets/samples/"
const TEMP_JSON := "res://tests/.canon_test_record.json"
const TEMP_PNG := "res://tests/.canon_test_image.png"
const TEMP_BAD_JSON := "res://tests/.canon_test_bad.json"

var failures := 0


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var reference: Dictionary = CanonData.load_png(SAMPLE + "sample_reference.png", false)
	var sheet: Dictionary = CanonData.load_png(SAMPLE + "sample_walk_8dir.png", true)
	_check(reference.ok, "reference PNG loads")
	_check(sheet.ok, "RGBA 512×1024 sheet loads")
	_check(not CanonData.load_png(SAMPLE + "invalid_sheet.png", true).ok, "invalid sheet size rejected")
	_check(not CanonData.load_png(SAMPLE + "missing.png", true).ok, "missing PNG rejected")
	if sheet.ok:
		var hashes := {}
		for direction in range(8):
			for frame in range(4):
				var cell: Image = CanonData.frame_image(sheet.image, direction, frame)
				_check(cell != null and cell.get_size() == Vector2i(128, 128), "frame %s:%d extracted" % [direction, frame])
				hashes[cell.get_data().hex_encode().sha256_text()] = true
		_check(hashes.size() == 32, "32 distinguishable frames")
		_check(CanonData.frame_image(sheet.image, 8, 0) == null, "invalid direction rejected")
		_check(CanonData.frame_image(sheet.image, 0, 4) == null, "invalid frame rejected")
	var record: Dictionary = CanonData.new_record()
	record.reference_path = SAMPLE + "sample_reference.png"
	record.reference_hash = reference.hash
	record.sheet_path = SAMPLE + "sample_walk_8dir.png"
	record.sheet_hash = sheet.hash
	record.official_reference_exists = false
	record.manual_approved = true
	record.reviews[CanonData.review_key(2, 3)] = {"귀 모양과 위치": {"status": "fix", "memo": "test note"}}
	_check(CanonData.save_record(TEMP_JSON, record) == OK, "JSON saves")
	var restored: Dictionary = CanonData.load_record(TEMP_JSON)
	_check(restored.ok, "JSON restores")
	if restored.ok:
		_check(restored.record.reviews["E:3"]["귀 모양과 위치"].memo == "test note", "review and memo retained")
		_check(not restored.record.official_reference_exists and restored.record.manual_approved, "evidence and approval independent")
		_check(not restored.record.stale, "unchanged images fresh")
	var changed: Image = sheet.image.duplicate()
	changed.save_png(TEMP_PNG)
	record.sheet_path = TEMP_PNG
	record.sheet_hash = FileAccess.get_sha256(TEMP_PNG)
	changed.set_pixel(0, 0, Color.RED)
	changed.save_png(TEMP_PNG)
	_check(CanonData.update_stale(record), "changed image hash marks stale")
	_check(not record.manual_approved, "stale image revokes approval")
	var bad_file := FileAccess.open(TEMP_BAD_JSON, FileAccess.WRITE)
	bad_file.store_string("{broken")
	bad_file.close()
	_check(not CanonData.load_record(TEMP_BAD_JSON).ok, "invalid JSON rejected")
	bad_file = FileAccess.open(TEMP_BAD_JSON, FileAccess.WRITE)
	bad_file.store_string('{"version":1,"reviews":{}}')
	bad_file.close()
	_check(not CanonData.load_record(TEMP_BAD_JSON).ok, "incomplete JSON rejected")
	await _test_panel(reference, sheet)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_JSON))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_PNG))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_BAD_JSON))
	print("Canon tests: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)


func _test_panel(reference: Dictionary, sheet: Dictionary) -> void:
	if not reference.ok or not sheet.ok:
		return
	var panel: Control = InspectorPanel.new()
	panel.size = Vector2(1500, 900)
	root.add_child(panel)
	await process_frame
	var review_scroll: Control = panel.get_child(1)
	_check(review_scroll.size.x >= 500.0, "review controls have usable width")
	panel._open_image(SAMPLE + "sample_reference.png", "reference")
	panel._open_image(SAMPLE + "sample_walk_8dir.png", "sheet")
	_check(panel.viewer.reference_texture != null and panel.viewer.sprite_texture != null, "comparison textures renderable")
	var sliders := panel.find_children("*", "HSlider", true, false)
	_check(sliders.size() == 1, "opacity control exists")
	if sliders.size() == 1:
		for opacity in [0, 50, 100]:
			sliders[0].value = opacity
			_check(is_equal_approx(panel.viewer.opacity, opacity / 100.0), "overlay opacity %d%%" % opacity)
	var spins := panel.find_children("*", "SpinBox", true, false)
	_check(spins.size() == 3, "offset and frame controls exist")
	if spins.size() == 3:
		spins[0].value = 12
		spins[1].value = -8
		_check(panel.viewer.sprite_offset == Vector2(12, -8), "sprite X/Y offset changes")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	panel.viewer.call("_gui_input", wheel)
	_check(panel.viewer.zoom > 3.0, "mouse wheel zooms viewer")
	panel.direction_choice.select(6)
	panel.frame_choice.value = 3
	panel._refresh_frame()
	_check(panel.viewer.sprite_texture.get_size() == Vector2(128, 128), "UI direction and frame selection")
	panel._advance_frame()
	_check(int(panel.frame_choice.value) == 0, "four-frame playback wraps")
	panel._toggle_playback()
	_check(not panel.playback_timer.is_stopped(), "playback starts")
	panel._toggle_playback()
	_check(panel.playback_timer.is_stopped(), "playback pauses")
	var controls: Dictionary = panel.part_controls["귀 모양과 위치"]
	controls.status.select(2)
	controls.memo.text = "ear offset"
	panel._store_review("귀 모양과 위치")
	_check(panel.record.reviews["W:0"]["귀 모양과 위치"].status == "fix", "UI stores part status")
	_check(panel.record.reviews["W:0"]["귀 모양과 위치"].memo == "ear offset", "UI stores part memo")
	panel._file_selected(TEMP_JSON, "save")
	_check(FileAccess.file_exists(TEMP_JSON), "panel saves review JSON")
	panel.record = CanonData.new_record()
	panel._file_selected(TEMP_JSON, "load")
	_check(panel.record.reviews["W:0"]["귀 모양과 위치"].memo == "ear offset", "panel restores review JSON")
	sheet.image.save_png(TEMP_PNG)
	panel._open_image(TEMP_PNG, "sheet")
	panel._reset_review()
	panel.record.manual_approved = true
	var changed: Image = sheet.image.duplicate()
	changed.set_pixel(0, 0, Color.RED)
	changed.save_png(TEMP_PNG)
	panel._check_image_changes()
	_check(panel.record.stale and not panel.record.manual_approved, "panel detects changed sprite and revokes approval")
	panel.queue_free()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: " + label)
	else:
		failures += 1
		push_error("FAIL: " + label)
