extends RefCounted

const UI := preload("res://scripts/idle_game/idle_ui_theme.gd")
const TIGHT_SCALE := 0.78

var stats := Panel.new()
var menu := Panel.new()
var weather := TextureRect.new()
var weather_plate := Panel.new()
var session_strip := UI.toolbar()
var _leaf := TextureRect.new()
var _divider := ColorRect.new()
var _status_edge := 0.0
var _status_limit := 0.0
var _tight := false


func setup(hud: Control) -> void:
	for plate: Panel in [stats, menu, weather_plate]:
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_theme_stylebox_override("panel", UI.toolbar())
		hud.add_child(plate)
	_leaf.texture = UI.icon("materials")
	_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_child(_leaf)
	_divider.color = Color("#d8c3a2")
	_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_child(_divider)
	weather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(weather)


func update_weather(current: Dictionary) -> void:
	weather.texture = UI.icon("rain" if current.raining else "moon" if current.period == "night" else "sun")


func layout(world: Node, compact: bool) -> void:
	_tight = world.hud.scale.x < TIGHT_SCALE
	var folding: bool = world.observation_mode
	var font_size := 21 if _tight else 17
	var stat_width := 242 if _tight else 204
	var weather_width := 113 if _tight else 96
	var weather_x := 14 if folding else 14 + stat_width - weather_width
	stats.position = Vector2(14, 12)
	stats.size = Vector2(stat_width, 48)
	stats.visible = not folding
	_leaf.position = Vector2(13, 15)
	_divider.position = Vector2(stat_width - weather_width, 10)
	_divider.size = Vector2(1, 28)
	world.material_label.position = Vector2(51, 12)
	world.material_label.size = Vector2(stat_width - weather_width - 39, 48)
	world.material_label.add_theme_font_size_override("font_size", font_size)
	weather_plate.visible = folding
	weather_plate.position = Vector2(14, 12)
	weather_plate.size = Vector2(weather_width, 48)
	weather.position = Vector2(weather_x + 13, 27)
	world.environment_label.position = Vector2(weather_x + 30, 12)
	world.environment_label.size = Vector2(weather_width - 36, 48)
	world.environment_label.add_theme_font_size_override("font_size", font_size)
	var wrap := compact and not folding
	menu.position = Vector2(weather_x + weather_width + 10, 12)
	if wrap:
		menu.position = Vector2(14, 69)
	var left := menu.position.x + 5
	for button: Button in [world.album_button, world.journal_button, world.map_button, world.roster_button, world.settings_button]:
		if folding and button in [world.album_button, world.journal_button]:
			continue
		button.add_theme_font_size_override("font_size", font_size)
		button.position = Vector2(left, menu.position.y + 4)
		var width := button.get_combined_minimum_size().x + 16
		button.size = Vector2(maxf(42, width), 40)
		left += button.size.x + 4
	menu.size = Vector2(left - menu.position.x + 1, 48)
	_status_edge = world.get_viewport_rect().size.x / world.hud.scale.x - (14 if compact else 238)
	var start := stats.position.x + stats.size.x if wrap else menu.position.x + menu.size.x
	_status_limit = _status_edge - start - 10
	layout_status(world.live_queue_label)


func layout_status(status: Label) -> void:
	if _status_limit <= 0.0 or not status.visible:
		return
	var lines := status.text.split("\n")
	var font := status.get_theme_font("font")
	var size := 20 if _tight else 16
	var width := 0.0
	while size >= 14:
		width = 0.0
		for line in lines:
			width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		if width + 28 <= _status_limit or size == 14:
			break
		size -= 1
	status.add_theme_font_size_override("font_size", size)
	var height := 48 if lines.size() == 1 else 60
	status.size = Vector2(minf(_status_limit, ceilf(width) + 28), height)
	status.position = Vector2(_status_edge - status.size.x, 12 if height == 48 else 6)
