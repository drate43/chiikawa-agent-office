extends Node2D

# The layout owns the anchors and wording; keep the board above its foot so it
# leaves the work positions below it open. Draw behind actors, never over them.
# By default only the district name shows on a small board resting on the post; the
# purpose/work lines appear on hover or when zoomed in to DETAIL_ZOOM or closer.
const BOARD_OFFSET := Vector2(-140, -74)
const BOARD_SIZE := Vector2(280, 84)
const NAME_OFFSET := Vector2(-88, -24)
const NAME_SIZE := Vector2(176, 34)
const NAME_FONT_SIZE := 18
const FONT_SIZES := [22, 18, 17]
const DETAIL_ZOOM := 1.0
var zone_info: Dictionary = {}
var world_height := 0.0
var hovered_zone := ""
var zoomed_in := false


func configure(districts: Dictionary, map_height: float) -> void:
	zone_info = districts
	world_height = map_height
	hovered_zone = ""
	queue_redraw()


# The largest footprint (detail shown); placement, road and work-position checks use it.
func board_rect(info: Dictionary) -> Rect2:
	return Rect2(Vector2(info.mapSignPosition) + BOARD_OFFSET, BOARD_SIZE)


func name_rect(info: Dictionary) -> Rect2:
	return Rect2(Vector2(info.mapSignPosition) + NAME_OFFSET, NAME_SIZE)


func shows_detail(zone: String) -> bool:
	return zoomed_in or zone == hovered_zone


func _process(_delta: float) -> void:
	update_view(get_global_mouse_position(), get_viewport().get_canvas_transform().get_scale().x)


# Redraws only when the hovered board or the zoom tier changes.
func update_view(mouse: Vector2, zoom: float) -> void:
	var hovered := ""
	for zone in zone_info:
		var info: Dictionary = zone_info[zone]
		# An open board stays open while the pointer is anywhere over it.
		if info.has("mapSignPosition") and (board_rect(info) if zone == hovered_zone else name_rect(info)).has_point(mouse):
			hovered = zone
			break
	var zoomed := zoom >= DETAIL_ZOOM - 0.001
	if hovered != hovered_zone or zoomed != zoomed_in:
		hovered_zone = hovered
		zoomed_in = zoomed
		queue_redraw()


func _draw() -> void:
	var board := StyleBoxFlat.new()
	board.bg_color = Color("#f9e5b6")
	board.border_color = Color("#a77852")
	board.set_border_width_all(3)
	board.set_corner_radius_all(8)
	var plate: StyleBoxFlat = board.duplicate()
	plate.bg_color.a = 0.85
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(6)
	for zone in zone_info:
		var info: Dictionary = zone_info[zone]
		if not info.has("mapSignPosition"):
			continue
		var center: Vector2 = info.mapSignPosition
		draw_rect(Rect2(center + Vector2(-7, 0), Vector2(14, minf(28.0, maxf(0.0, world_height - center.y)))), Color("#b89365"))
		if not shows_detail(zone):
			draw_style_box(plate, name_rect(info))
			draw_string(ThemeDB.fallback_font, center + Vector2(NAME_OFFSET.x + 6, NAME_OFFSET.y + 23), String(info.mapTitle), HORIZONTAL_ALIGNMENT_CENTER, NAME_SIZE.x - 12, NAME_FONT_SIZE, Color("#51432d"))
			continue
		draw_style_box(board, board_rect(info))
		var lines := [String(info.mapTitle), String(info.mapPurpose), "AI 작업 · " + String(info.mapSessionWork)]
		for index in range(lines.size()):
			draw_string(ThemeDB.fallback_font, center + Vector2(-130, -49 + index * 25), lines[index], HORIZONTAL_ALIGNMENT_CENTER, 260, FONT_SIZES[index], Color("#51432d"))
