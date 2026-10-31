extends Node2D

# The layout owns the anchors and wording; keep the board above its foot so it
# leaves the work positions below it open. Draw behind actors, never over them.
const BOARD_OFFSET := Vector2(-140, -74)
const BOARD_SIZE := Vector2(280, 84)
const FONT_SIZES := [22, 18, 17]
var zone_info: Dictionary = {}
var world_height := 0.0


func configure(districts: Dictionary, map_height: float) -> void:
	zone_info = districts
	world_height = map_height
	queue_redraw()


func board_rect(info: Dictionary) -> Rect2:
	return Rect2(Vector2(info.mapSignPosition) + BOARD_OFFSET, BOARD_SIZE)


func _draw() -> void:
	var board := StyleBoxFlat.new()
	board.bg_color = Color("#f9e5b6")
	board.border_color = Color("#a77852")
	board.set_border_width_all(3)
	board.set_corner_radius_all(8)
	for info in zone_info.values():
		if not info.has("mapSignPosition"):
			continue
		var center: Vector2 = info.mapSignPosition
		draw_rect(Rect2(center + Vector2(-7, 0), Vector2(14, minf(28.0, maxf(0.0, world_height - center.y)))), Color("#b89365"))
		draw_style_box(board, board_rect(info))
		var lines := [String(info.mapTitle), String(info.mapPurpose), "AI 작업 · " + String(info.mapSessionWork)]
		for index in range(lines.size()):
			draw_string(ThemeDB.fallback_font, center + Vector2(-130, -49 + index * 25), lines[index], HORIZONTAL_ALIGNMENT_CENTER, 260, FONT_SIZES[index], Color("#51432d"))
