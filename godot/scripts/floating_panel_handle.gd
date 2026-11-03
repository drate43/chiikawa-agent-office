extends PanelContainer

var target: Control
var world: Node2D
var title := ""
var hide_in_view_mode := false
var collapsed := false
var user_moved := false
var dragging := false
var press_position := Vector2.ZERO
var target_at_press := Vector2.ZERO
var caption: Label
var collapse_button: Button


func _ready() -> void:
	name = "Handle" + target.name
	mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#e8dcbf", 0.98)
	style.border_color = Color("#8a9f77")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(2)
	add_theme_stylebox_override("panel", style)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_PASS
	header.add_theme_constant_override("separation", 4)
	add_child(header)
	caption = Label.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override("font_size", 11)
	caption.add_theme_color_override("font_color", Color("#304e35"))
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(caption)
	collapse_button = Button.new()
	collapse_button.name = "CollapseButton"
	collapse_button.custom_minimum_size = Vector2(24, 20)
	collapse_button.focus_mode = Control.FOCUS_NONE
	collapse_button.pressed.connect(_toggle_collapsed)
	header.add_child(collapse_button)
	_update_caption()


func _process(_delta: float) -> void:
	if dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		dragging = false
	if caption != null and caption.text != _caption_text():
		_update_caption()
	if collapsed and target.visible:
		collapsed = false
		if target == world.minimap:
			target.ui_collapsed = false
		_update_caption()
	var viewing: bool = hide_in_view_mode and (world.village_view_mode or not world.mock_demo.mock_demo_phase.is_empty())
	var available: bool = target != world.attention_panel or world.attention_rows.get_child_count() > 0
	visible = available and not viewing and (target.visible or collapsed)
	if visible:
		var bar_width := minf(220.0, target.size.x - 10.0) if collapsed else target.size.x - 10.0
		custom_minimum_size.x = maxf(150.0, bar_width)
		size.x = custom_minimum_size.x
		position = target.position + Vector2(5.0, 3.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			press_position = event.global_position
			target_at_press = target.position
			accept_event()
		elif dragging:
			dragging = false
			accept_event()


func _input(event: InputEvent) -> void:
	if not dragging or not visible:
		return
	if event is InputEventMouseMotion:
		var delta: Vector2 = event.global_position - press_position
		if delta.length() >= 5.0:
			user_moved = true
			var limit := get_viewport_rect().size - target.size
			target.position = (target_at_press + delta).clamp(Vector2.ZERO, Vector2(maxf(0.0, limit.x), maxf(0.0, limit.y)))
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if dragging and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		dragging = false


# A hover-folded minimap shows only this bar, so the bar says how to open it.
func _caption_text() -> String:
	if target == world.minimap and target.hover_fold and not target.expanded:
		return title + "  ·  올리면 펼침"
	return title + "  ·  드래그하여 이동"


func _update_caption() -> void:
	if caption == null:
		return # restore_panel_state can toggle before this handle's _ready (the CanvasLayer is not ready yet); _ready draws it
	caption.text = _caption_text()
	collapse_button.text = "□" if collapsed else "−"
	collapse_button.tooltip_text = "펼치기" if collapsed else "접기"
	tooltip_text = "제목 표시줄을 드래그하여 이동"


func _toggle_collapsed() -> void:
	collapsed = not collapsed
	if target == world.minimap:
		target.ui_collapsed = collapsed
	target.visible = not collapsed
	_update_caption()
