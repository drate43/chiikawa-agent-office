@tool
extends HSplitContainer

const CanonData = preload("res://addons/character_canon_inspector/canon_data.gd")
const OverlayView = preload("res://addons/character_canon_inspector/overlay_view.gd")

var record: Dictionary = CanonData.new_record()
var reference_image: Image
var sheet_image: Image
var loaded_hashes := {"reference": "", "sheet": ""}
var viewer: Control
var direction_choice: OptionButton
var frame_choice: SpinBox
var play_button: Button
var status_label: Label
var reference_label: Label
var sheet_label: Label
var evidence_check: CheckBox
var approval_check: CheckBox
var part_controls := {}
var playback_timer: Timer
var change_timer: Timer
var updating_controls := false


func _ready() -> void:
	_build_viewer_side()
	_build_review_side()
	_build_dialogs()
	playback_timer = Timer.new()
	playback_timer.wait_time = 0.18
	playback_timer.timeout.connect(_advance_frame)
	add_child(playback_timer)
	change_timer = Timer.new()
	change_timer.wait_time = 2.0
	change_timer.timeout.connect(_check_image_changes)
	add_child(change_timer)
	change_timer.start()
	_refresh_state()


func _build_viewer_side() -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(column)
	var toolbar := HBoxContainer.new()
	column.add_child(toolbar)
	var reference_button := Button.new()
	reference_button.text = "원작 Reference PNG"
	reference_button.pressed.connect(func(): _show_dialog("reference"))
	toolbar.add_child(reference_button)
	var sheet_button := Button.new()
	sheet_button.text = "스프라이트 시트 PNG"
	sheet_button.pressed.connect(func(): _show_dialog("sheet"))
	toolbar.add_child(sheet_button)
	reference_label = Label.new()
	column.add_child(reference_label)
	sheet_label = Label.new()
	column.add_child(sheet_label)
	viewer = OverlayView.new()
	viewer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(viewer)
	var controls := HBoxContainer.new()
	column.add_child(controls)
	controls.add_child(_label("겹침"))
	var alpha_slider := HSlider.new()
	alpha_slider.min_value = 0
	alpha_slider.max_value = 100
	alpha_slider.value = 50
	alpha_slider.custom_minimum_size.x = 130
	alpha_slider.value_changed.connect(func(value: float):
		viewer.opacity = value / 100.0
		viewer.queue_redraw())
	controls.add_child(alpha_slider)
	controls.add_child(_label("시트 X"))
	var offset_x := _spin(-128, 128, 0)
	offset_x.value_changed.connect(func(value: float):
		viewer.sprite_offset.x = value
		viewer.queue_redraw())
	controls.add_child(offset_x)
	controls.add_child(_label("Y"))
	var offset_y := _spin(-128, 128, 0)
	offset_y.value_changed.connect(func(value: float):
		viewer.sprite_offset.y = value
		viewer.queue_redraw())
	controls.add_child(offset_y)
	var reset_view := Button.new()
	reset_view.text = "보기 초기화"
	reset_view.pressed.connect(func():
		viewer.zoom = 3.0
		viewer.pan = Vector2.ZERO
		viewer.queue_redraw())
	controls.add_child(reset_view)
	column.add_child(_label("휠: 확대·축소 | 드래그: 화면 이동 | 시트 X/Y: 이미지 정렬"))
	var frame_toolbar := HBoxContainer.new()
	column.add_child(frame_toolbar)
	frame_toolbar.add_child(_label("방향"))
	direction_choice = OptionButton.new()
	for direction in CanonData.DIRECTIONS:
		direction_choice.add_item(direction)
	direction_choice.item_selected.connect(func(_index: int): _refresh_frame())
	frame_toolbar.add_child(direction_choice)
	frame_toolbar.add_child(_label("프레임"))
	frame_choice = _spin(0, 3, 0)
	frame_choice.value_changed.connect(func(_value: float): _refresh_frame())
	frame_toolbar.add_child(frame_choice)
	play_button = Button.new()
	play_button.text = "걷기 재생"
	play_button.pressed.connect(_toggle_playback)
	frame_toolbar.add_child(play_button)
	frame_toolbar.add_child(_label("4프레임 반복 · 0.18초/프레임"))


func _build_review_side() -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 380
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	column.add_child(_label("Character Canon Inspector v0.1"))
	column.add_child(_label("현재 방향·프레임의 부위별 검수"))
	status_label = Label.new()
	column.add_child(status_label)
	evidence_check = CheckBox.new()
	evidence_check.text = "공식 원작 자료 존재 확인 (검수자 입력)"
	evidence_check.toggled.connect(func(value: bool): record["official_reference_exists"] = value)
	column.add_child(evidence_check)
	approval_check = CheckBox.new()
	approval_check.text = "수동 검수 승인"
	approval_check.toggled.connect(_set_approval)
	column.add_child(approval_check)
	column.add_child(HSeparator.new())
	for part in CanonData.PARTS:
		column.add_child(_label(part))
		var row := HBoxContainer.new()
		column.add_child(row)
		var choice := OptionButton.new()
		for status in CanonData.STATUSES:
			choice.add_item(status)
		choice.item_selected.connect(_review_changed.bind(part))
		row.add_child(choice)
		var memo := LineEdit.new()
		memo.placeholder_text = "수정 메모"
		memo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		memo.text_changed.connect(_memo_changed.bind(part))
		row.add_child(memo)
		part_controls[part] = {"status": choice, "memo": memo}
	column.add_child(HSeparator.new())
	var save_button := Button.new()
	save_button.text = "검수 JSON 저장"
	save_button.pressed.connect(func(): _show_dialog("save"))
	column.add_child(save_button)
	var load_button := Button.new()
	load_button.text = "검수 JSON 복원"
	load_button.pressed.connect(func(): _show_dialog("load"))
	column.add_child(load_button)
	var reset_button := Button.new()
	reset_button.text = "새 이미지로 검수 재시작"
	reset_button.pressed.connect(_reset_review)
	column.add_child(reset_button)
	column.add_child(_label("이미지가 바뀌면 기존 검수는 stale이며 승인이 취소됩니다."))


func _build_dialogs() -> void:
	for kind in ["reference", "sheet", "save", "load"]:
		var dialog := FileDialog.new()
		dialog.name = kind
		dialog.access = FileDialog.ACCESS_FILESYSTEM
		dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if kind == "save" else FileDialog.FILE_MODE_OPEN_FILE
		dialog.add_filter("*.json", "검수 JSON") if kind == "save" or kind == "load" else dialog.add_filter("*.png", "PNG 이미지")
		dialog.file_selected.connect(_file_selected.bind(kind))
		add_child(dialog)


func _show_dialog(kind: String) -> void:
	var dialog: FileDialog = get_node(kind)
	dialog.popup_centered_ratio(0.7)


func _file_selected(path: String, kind: String) -> void:
	if kind == "save":
		CanonData.update_stale(record)
		var error: Error = CanonData.save_record(path, record)
		status_label.text = "JSON 저장 완료: " + path if error == OK else "JSON 저장 실패: %s" % error
	elif kind == "load":
		var result: Dictionary = CanonData.load_record(path)
		if not result.ok:
			status_label.text = result.error
			return
		record = result.record
		_load_images_from_record()
		_refresh_state()
	else:
		_open_image(path, kind)


func _open_image(path: String, kind: String) -> void:
	var result: Dictionary = CanonData.load_png(path, kind == "sheet")
	if not result.ok:
		status_label.text = result.error
		return
	if kind == "reference":
		reference_image = result.image
		viewer.reference_texture = ImageTexture.create_from_image(reference_image)
	else:
		sheet_image = result.image
	loaded_hashes[kind] = result.hash
	record[kind + "_path"] = path
	if record[kind + "_hash"] == "":
		record[kind + "_hash"] = result.hash
	CanonData.update_stale(record)
	_refresh_state()


func _load_images_from_record() -> void:
	reference_image = null
	sheet_image = null
	loaded_hashes = {"reference": "", "sheet": ""}
	viewer.reference_texture = null
	viewer.sprite_texture = null
	for kind in ["reference", "sheet"]:
		var path: String = record.get(kind + "_path", "")
		if path != "":
			_open_image(path, kind)
	_refresh_frame()


func _check_image_changes() -> void:
	var was_stale: bool = record.get("stale", false)
	var changed := false
	for kind in ["reference", "sheet"]:
		var path: String = record.get(kind + "_path", "")
		if path != "" and FileAccess.get_sha256(path) != loaded_hashes[kind]:
			changed = true
	if changed:
		_load_images_from_record()
	if CanonData.update_stale(record) != was_stale or changed:
		_refresh_state()


func _refresh_state() -> void:
	reference_label.text = "Reference: " + (record.reference_path if record.reference_path != "" else "선택되지 않음")
	sheet_label.text = "Sheet: " + (record.sheet_path if record.sheet_path != "" else "선택되지 않음")
	status_label.text = "STALE: 이미지가 변경되었습니다. 새 검수가 필요합니다." if record.stale else "현재 이미지 기준 검수 중"
	updating_controls = true
	evidence_check.button_pressed = record.official_reference_exists
	approval_check.button_pressed = record.manual_approved
	updating_controls = false
	_refresh_frame()


func _refresh_frame() -> void:
	var direction := direction_choice.selected
	var frame := int(frame_choice.value)
	var image: Image = CanonData.frame_image(sheet_image, direction, frame)
	viewer.sprite_texture = ImageTexture.create_from_image(image) if image != null else null
	viewer.queue_redraw()
	var reviews: Dictionary = record.reviews.get(CanonData.review_key(direction, frame), {})
	updating_controls = true
	for part in CanonData.PARTS:
		var entry: Dictionary = reviews.get(part, {})
		var controls: Dictionary = part_controls[part]
		var index: int = CanonData.STATUSES.find(entry.get("status", "pending"))
		controls.status.select(maxi(index, 0))
		controls.memo.text = entry.get("memo", "")
	updating_controls = false


func _review_changed(_index: int, part: String) -> void:
	_store_review(part)


func _memo_changed(_text: String, part: String) -> void:
	_store_review(part)


func _store_review(part: String) -> void:
	if updating_controls:
		return
	var key: String = CanonData.review_key(direction_choice.selected, int(frame_choice.value))
	var reviews: Dictionary = record.reviews.get(key, {})
	var controls: Dictionary = part_controls[part]
	reviews[part] = {"status": CanonData.STATUSES[controls.status.selected], "memo": controls.memo.text}
	record.reviews[key] = reviews
	record.manual_approved = false
	updating_controls = true
	approval_check.button_pressed = false
	updating_controls = false


func _set_approval(value: bool) -> void:
	if updating_controls:
		return
	if value and CanonData.update_stale(record):
		approval_check.button_pressed = false
		_refresh_state()
		return
	record.manual_approved = value


func _reset_review() -> void:
	for kind in ["reference", "sheet"]:
		var path: String = record.get(kind + "_path", "")
		if path != "" and not CanonData.load_png(path, kind == "sheet").ok:
			status_label.text = "이미지를 다시 읽을 수 없어 검수를 초기화하지 않았습니다."
			return
	for kind in ["reference", "sheet"]:
		var path: String = record.get(kind + "_path", "")
		record[kind + "_hash"] = FileAccess.get_sha256(path) if path != "" else ""
	record.reviews = {}
	record.stale = false
	record.manual_approved = false
	_refresh_state()


func _toggle_playback() -> void:
	if playback_timer.is_stopped():
		playback_timer.start()
		play_button.text = "일시정지"
	else:
		playback_timer.stop()
		play_button.text = "걷기 재생"


func _advance_frame() -> void:
	frame_choice.value = (int(frame_choice.value) + 1) % 4


func _label(value: String) -> Label:
	var label := Label.new()
	label.text = value
	return label


func _spin(minimum: float, maximum: float, current: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.step = 1
	spin.value = current
	return spin
