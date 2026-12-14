extends RefCounted

const Signs := preload("res://scripts/idle_game/idle_ui_icons.gd")
const INK := Color("#513d38")
const MUTED := Color("#795f50")
const PAPER := Color("#fff9eb")
const SAGE := Color("#356858")
const MINT := Color("#d9eee0")
const EDGE := Color("#cba884")
const BLUSH := Color("#ffdfc3")


static func _surface(fill: Color, edge: Color, radius: int, x := 0, y := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.border_color = edge
	box.set_border_width_all(int(edge.a > 0.0))
	box.content_margin_left = x
	box.content_margin_right = x
	box.content_margin_top = y
	box.content_margin_bottom = y
	return box


static func panel() -> StyleBoxFlat:
	var paper := _surface(Color("#fffbf1"), Color("#b28e70"), 16)
	paper.set_border_width_all(2)
	paper.shadow_size = 10
	paper.shadow_offset = Vector2(0, 4)
	paper.shadow_color = Color("#512e2242")
	return paper


static func toolbar() -> StyleBoxFlat:
	var strip := _surface(Color("#fff9ebef"), EDGE, 15)
	strip.shadow_size = 4
	strip.shadow_offset = Vector2(0, 2)
	strip.shadow_color = Color("#65452d30")
	return strip


static func icon(key: String) -> Texture2D:
	return Signs.draw_icon(key)


# HUD actions keep their icon while their label, count and availability change.
static func button(control: Button, key: String) -> void:
	control.icon = icon(key)
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if key in ["sessions", "observe", "restore"]:
		control.add_theme_stylebox_override("normal", _keycap(MINT, Color("#84ae97")))
		control.add_theme_stylebox_override("hover", _keycap(Color("#c5e8d6"), SAGE))
		control.add_theme_stylebox_override("pressed", _surface(Color("#b6ddc5"), SAGE, 10, 6, 3))
		control.add_theme_color_override("font_color", Color("#2c5548"))
	elif key == "close":
		control.add_theme_stylebox_override("normal", _surface(Color("#ffecdc"), EDGE, 10, 6, 3))


static func _keycap(fill: Color, edge: Color) -> StyleBoxFlat:
	var cap := _surface(fill, edge, 10, 6, 3)
	cap.border_width_bottom = 2
	cap.shadow_size = 2
	cap.shadow_offset = Vector2(0, 1)
	cap.shadow_color = Color("#764a3020")
	return cap


static func make_theme() -> Theme:
	var theme := Theme.new()
	var korean := SystemFont.new()
	korean.font_names = PackedStringArray(["Apple SD Gothic Neo", "Malgun Gothic", "Noto Sans CJK KR"])
	korean.font_weight = 500
	theme.default_font = korean
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", INK)
	theme.set_color("default_color", "RichTextLabel", INK)
	theme.set_color("font_color", "TooltipLabel", PAPER)
	theme.set_stylebox("panel", "TooltipPanel", _surface(Color("#3a5149f7"), Color.TRANSPARENT, 9, 10, 6))
	theme.set_stylebox("panel", "PanelContainer", panel())
	theme.set_stylebox("panel", "Panel", panel())
	var ring := _surface(Color.TRANSPARENT, SAGE, 10)
	ring.set_border_width_all(2)
	var idle := _keycap(Color("#fffdf6"), EDGE)
	var hover := _keycap(Color("#ffedd2"), Color("#bb8358"))
	var pressed := _surface(BLUSH, Color("#aa7658"), 10, 6, 3)
	var disabled := _surface(Color("#efe6d9"), Color("#d4bea7"), 10, 6, 3)
	var clear := _surface(Color.TRANSPARENT, Color.TRANSPARENT, 8, 4, 3)
	var wash := _surface(MINT, Color.TRANSPARENT, 8, 4, 3)
	for type: String in ["Button", "OptionButton", "CheckButton", "CheckBox"]:
		var check := type in ["CheckButton", "CheckBox"]
		theme.set_constant("h_separation", type, 8 if check else 5)
		theme.set_stylebox("normal", type, clear if check else idle)
		theme.set_stylebox("hover", type, wash if check else hover)
		theme.set_stylebox("pressed", type, clear if check else pressed)
		theme.set_stylebox("hover_pressed", type, wash if check else pressed)
		theme.set_stylebox("disabled", type, clear if check else disabled)
		theme.set_stylebox("focus", type, ring)
		theme.set_color("font_color", type, INK)
		theme.set_color("font_hover_color", type, Color("#422f28"))
		theme.set_color("font_focus_color", type, SAGE)
		theme.set_color("font_pressed_color", type, INK)
		theme.set_color("font_hover_pressed_color", type, INK)
		theme.set_color("font_disabled_color", type, Color("#726155"))
	theme.set_color("icon_disabled_color", "Button", Color("#f1ece4d6"))
	_switches(theme)
	_lists(theme, ring)
	_tracks(theme)
	return theme


static func _switches(theme: Theme) -> void:
	for on in [true, false]:
		var key := "checked" if on else "unchecked"
		var fill := "#508271" if on else "#c9baaa"
		var x := 24 if on else 10
		var toggle := '<rect x="1" y="1" width="32" height="18" rx="9" fill="%s" stroke="none"/><circle cx="%d" cy="10" r="6.5" fill="#fffdf5" stroke="none"/>' % [fill, x]
		var checkbox := '<rect x="1" y="1" width="16" height="16" rx="5" fill="%s" stroke="%s" stroke-width="1.2"/>' % [
			fill if on else "#fffbf1", fill]
		if on:
			toggle += '<path d="M6 10l2.5 2.5 4-5" stroke="#fffdf5"/>'
			checkbox += '<path d="M5 9l3 3 5-6" stroke="#fffdf5" stroke-width="2"/>'
		for disabled in [true, false]:
			var suffix := "_disabled" if disabled else ""
			var alpha := "0.5" if disabled else "1"
			theme.set_icon(key + suffix, "CheckButton", Signs.texture(34, 20, 34, 20, '<g opacity="%s">%s</g>' % [alpha, toggle]))
			theme.set_icon(key + suffix, "CheckBox", Signs.texture(18, 18, 18, 18, '<g opacity="%s">%s</g>' % [alpha, checkbox]))


static func _lists(theme: Theme, ring: StyleBoxFlat) -> void:
	theme.set_icon("arrow", "OptionButton", Signs.texture(12, 10, 12, 10, '<path d="M2 3l4 4 4-4"/>'))
	theme.set_constant("arrow_margin", "OptionButton", 8)
	theme.set_constant("modulate_arrow", "OptionButton", 0)
	var field := _surface(Color("#fffcf3"), EDGE, 9, 7, 5)
	var over := _surface(MINT, Color.TRANSPARENT, 6, 4, 3)
	var selected := _surface(SAGE, Color.TRANSPARENT, 6, 4, 3)
	theme.set_stylebox("panel", "PopupMenu", field)
	theme.set_stylebox("hover", "PopupMenu", over)
	theme.set_constant("v_separation", "PopupMenu", 8)
	theme.set_color("font_hover_color", "PopupMenu", INK)
	theme.set_color("font_disabled_color", "PopupMenu", MUTED)
	theme.set_stylebox("normal", "LineEdit", field)
	theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	theme.set_color("caret_color", "LineEdit", SAGE)
	theme.set_color("clear_button_color", "LineEdit", MUTED)
	theme.set_color("clear_button_color_pressed", "LineEdit", SAGE)
	theme.set_stylebox("panel", "ItemList", field)
	theme.set_stylebox("hovered", "ItemList", over)
	theme.set_constant("v_separation", "ItemList", 6)
	theme.set_color("font_hovered_color", "ItemList", INK)
	theme.set_color("font_hovered_selected_color", "ItemList", PAPER)
	for state in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		theme.set_stylebox(state, "ItemList", selected)
	for type in ["PopupMenu", "ItemList", "LineEdit"]:
		theme.set_color("font_color", type, INK)
	for type in ["LineEdit", "RichTextLabel", "ItemList"]:
		theme.set_stylebox("focus", type, ring)
		theme.set_color("font_selected_color", type, PAPER)
		theme.set_color("selection_color", type, SAGE)


static func _tracks(theme: Theme) -> void:
	for shade: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		var center: String = {"grabber": "#76af94", "grabber_highlight": "#43816b", "grabber_disabled": "#bda98f"}[shade]
		var knob := '<circle cx="10" cy="10" r="8.6" fill="#fffdf5" stroke="%s"/><circle cx="10" cy="10" r="5" fill="%s" stroke="none"/>' % [center, center]
		theme.set_icon(shade, "HSlider", Signs.texture(20, 20, 20, 20, knob))
	theme.set_stylebox("slider", "HSlider", _surface(Color("#e6dbc6"), Color.TRANSPARENT, 3, 0, 3))
	theme.set_stylebox("grabber_area", "HSlider", _surface(Color("#78ae94"), Color.TRANSPARENT, 3, 0, 3))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _surface(SAGE, Color.TRANSPARENT, 3, 0, 3))
	for type: String in ["HScrollBar", "VScrollBar"]:
		var track := _surface(Color("#eee3d1"), Color.TRANSPARENT, 5, 5, 5)
		theme.set_stylebox("scroll", type, track)
		theme.set_stylebox("scroll_focus", type, track)
		theme.set_stylebox("grabber", type, _surface(Color("#bd9e80"), Color.TRANSPARENT, 5, 5, 5))
		theme.set_stylebox("grabber_highlight", type, _surface(Color("#a88262"), Color.TRANSPARENT, 5, 5, 5))
		theme.set_stylebox("grabber_pressed", type, _surface(SAGE, Color.TRANSPARENT, 5, 5, 5))
