extends VBoxContainer

# Only the catalogue and a resident's own clips enter this page. It has no world actor or session.
const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const Habits := preload("res://scripts/idle_game/idle_resident_habits.gd")
const Rules := preload("res://scripts/rules/idle_resident_habit_rules.gd")
const ActionClips := preload("res://scripts/action_clips.gd")
const Geometry := preload("res://scripts/frame_geometry.gd")
const STAGE_HEIGHT := 194.0

var _portrait_buttons := {}
var _motion_buttons := {}
var _motion_rows: Array[HBoxContainer] = []
var _heading: Label
var _scene: Label
var _note: Label
var _portrait: TextureRect
var _cue: Label
var _progress: ProgressBar
var _person := ""
var _habit := {}
var _frames: Array[Dictionary] = []
var _elapsed := 0.0


func _ready() -> void:
	visibility_changed.connect(_sync_playback)
	_sync_playback()


func _sync_playback() -> void:
	set_process(is_visible_in_tree() and not _frames.is_empty() and _elapsed < _progress.max_value)


func clear_rows() -> void:
	set_process(false)
	_portrait_buttons.clear()
	_motion_buttons.clear()
	_motion_rows.clear()
	_frames = []
	_habit = {}
	for item in get_children():
		item.free()


func show_cast(roster: Dictionary) -> void:
	var residents := ButtonGroup.new()
	var row: HBoxContainer
	for id: String in roster:
		if not Catalog.by_resident.has(id):
			continue
		if _portrait_buttons.size() % 4 == 0:
			row = _row()
		var person: Dictionary = roster[id]
		var button := _choice(row, person.name, residents)
		var walk := load(person.walk) as SpriteFrames
		if walk != null and walk.has_animation(&"idle_S"):
			button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			# The 128px walking textures have no mip levels for these small portrait buttons.
			var icon := walk.get_frame_texture(&"idle_S", 0).get_image()
			icon.generate_mipmaps()
			button.icon = ImageTexture.create_from_image(icon)
			button.add_theme_constant_override("icon_max_width", 31)
			button.add_theme_constant_override("h_separation", 1)
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(_select_person.bind(person))
		_portrait_buttons[id] = button

	var title := _row()
	_heading = _text(title, 19, Color("#784a31"))
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var replay := Button.new()
	replay.text = "다시 보기"
	replay.custom_minimum_size = Vector2(86, 33)
	replay.add_theme_font_size_override("font_size", 14)
	replay.pressed.connect(_replay)
	title.add_child(replay)
	_add_stage()
	_note = _text(self, 15, Color("#493d43"))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.y = 44
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_scene = _text(self, 14, Color("#4e6945"))
	_motion_rows.append(_row())
	_motion_rows.append(_row())
	if not _portrait_buttons.is_empty():
		var first: String = _person if _portrait_buttons.has(_person) else _portrait_buttons.keys()[0]
		_select_person(roster[first])


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	add_child(row)
	return row


func _choice(row: HBoxContainer, caption: String, group: ButtonGroup) -> Button:
	var button := Button.new()
	button.text = caption
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 39
	button.toggle_mode = true
	button.button_group = group
	button.add_theme_font_size_override("font_size", 15)
	row.add_child(button)
	return button


func _text(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


func _rounded(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style


func _add_stage() -> void:
	var stage := Panel.new()
	stage.custom_minimum_size.y = STAGE_HEIGHT
	stage.add_theme_stylebox_override("panel", _rounded(Color("#e8f1df"), 16))
	add_child(stage)
	var shadow := Panel.new()
	shadow.add_theme_stylebox_override("panel", _rounded(Color("#7d9f6f4d"), 6))
	stage.add_child(shadow)
	shadow.set_anchors_preset(PRESET_CENTER_TOP)
	shadow.offset_left = -42
	shadow.offset_right = 42
	var feet := STAGE_HEIGHT * Geometry.FOOT_PIVOT.y / Geometry.FRAME_SIZE
	shadow.offset_top = feet - 5
	shadow.offset_bottom = feet + 5
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	stage.add_child(_portrait)
	_portrait.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_cue = _text(stage, 18, Color("#784a31"))
	_cue.position = Vector2(62, 36)
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.add_theme_stylebox_override("background", _rounded(Color("#cddfc4"), 2))
	_progress.add_theme_stylebox_override("fill", _rounded(Color("#728e62"), 2))
	stage.add_child(_progress)
	_progress.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_progress.offset_left = 16
	_progress.offset_right = -16
	_progress.offset_top = -8
	_progress.offset_bottom = -4


func _select_person(person: Dictionary) -> void:
	_person = person.id
	_portrait_buttons[_person].button_pressed = true
	for row in _motion_rows:
		for button in row.get_children():
			button.free()
	_motion_buttons.clear()
	var folders := []
	for habit: Dictionary in Catalog.by_resident[_person]:
		if not habit.has("sheet"):
			folders.append(String(habit.beats[0][0]).trim_prefix("clip_").trim_suffix("_S"))
	var clips := ActionClips.new(_person, folders, person.action_index)
	var motions := ButtonGroup.new()
	var first: Button
	for habit: Dictionary in Catalog.by_resident[_person]:
		var frames := Habits.frames_for(habit, clips.frames)
		if frames.is_empty():
			continue
		var row := _motion_rows[_motion_buttons.size() % _motion_rows.size()]
		var button := _choice(row, habit.title, motions)
		button.pressed.connect(_play.bind(person.name, habit, frames))
		_motion_buttons[habit.key] = button
		if first == null or habit.has("sheet"):
			first = button
	if first != null:
		first.pressed.emit()
	else:
		set_process(false)
		_heading.text = person.name
		_note.text = "아직 볼 수 있는 몸짓이 없어요."
		_scene.text = ""
		_portrait.texture = null
		_cue.text = ""
		_frames = []
		_progress.value = 0


func _play(person_name: String, habit: Dictionary, frames: Array[Dictionary]) -> void:
	_habit = habit
	_motion_buttons[habit.key].button_pressed = true
	_frames = frames
	_heading.text = habit.title if habit.title.begins_with(person_name + " ") else "%s · %s" % [person_name, habit.title]
	_scene.text = "%s 볼 수 있어요." % habit.scene
	_note.text = habit.note
	_progress.max_value = Rules.duration(habit)
	_replay()


func _replay() -> void:
	if _frames.is_empty():
		return
	_elapsed = 0.0
	_sync_playback()
	_process(0.0)


func _process(delta: float) -> void:
	if _frames.is_empty() or not is_visible_in_tree():
		return
	_elapsed += delta
	_progress.value = _elapsed
	var index := Rules.beat_index(_habit, _elapsed)
	if index < 0:
		set_process(false)
		index = _frames.size() - 1
	_portrait.texture = _frames[index].texture
	_cue.text = _frames[index].cue
