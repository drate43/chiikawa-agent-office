extends Node2D
# The rider is the same V2 resident shown indoors. Keep the face unmirrored
# when changing the direction of the chassis so the scar stays on its own side.
const DRIVER := preload("res://assets/candidates/v2_venue_poses/rakko/idle_S.png")
const INK := Color("#4b322f")
const PAINT := Color("#d9eafa")
const GLASS := Color("#b7d9e8")
const PINK := Color("#ffbac1")
const TIRE := Color("#696467")

var occupied := false
var west := false
var distance := 0.0
var running := false


func _path(points: Array) -> PackedVector2Array:
	var result := PackedVector2Array([Vector2(points[0], points[1])])
	for i in range(2, points.size(), 6):
		var from := result[-1]
		var end := Vector2(points[i + 4], points[i + 5])
		var first := Vector2(points[i], points[i + 1])
		var second := Vector2(points[i + 2], points[i + 3])
		for j in range(1, 19):
			result.append(from.bezier_interpolate(first, second, end, j / 18.0))
	return result


func _shape(points: Array, color: Color, line := 1.5) -> void:
	var path := _path(points)
	draw_colored_polygon(path, color)
	if line > 0.0:
		draw_polyline(path, INK, line, true)


func _dot(center: Vector2, radius: float, color: Color, weight := 1.3) -> void:
	draw_circle(center, radius, color, true, -1.0, true)
	draw_circle(center, radius, INK, false, weight, true)


func _wheel(at: Vector2, r: float) -> void:
	_dot(at, r, TIRE, 1.6)
	_dot(at, r * 0.32, Color("#fff5de"), 1.15)
	var turn := -distance / r
	draw_arc(at, r * 0.7, turn, turn + 0.85, 9, Color("#afa7a0"), 1.1, true)


func _window(x: float, height: float) -> void:
	var side := 1.0 if west else -1.0
	draw_set_transform(Vector2(x * side, -32), 0.0, Vector2(side, height))
	_shape([0,0, -1,-10, 1,-21, 6,-21, 11,-21, 11,-9, 11,-1, 9,-1, 3,0, 0,0], GLASS, 1.2)
	draw_line(Vector2(2.5, -4), Vector2(8, -16), Color("#eaf5fb"), 2.4, true)


func _driver() -> void:
	var blink := fmod(distance, 168.0) > 159.0
	var sing := running and fmod(distance, 58.0) < 25.0
	var front := 1024.0 if blink else 0.0
	# Crop at the scarf. The existing body and standing paws stay off screen.
	draw_texture_rect_region(DRIVER, Rect2(-33.7, -55.1, 31.8, 27.3), Rect2(96 + front, 99, 304, 230))
	draw_polyline(_path([-2.3,-42.4, -1.45,-40.3, -1.65,-37.9, -2.4,-35.9]), INK, 0.75, true)
	draw_circle(Vector2(-2.3, -41.2), 1.28, INK, true, -1.0, true)
	if sing:
		_dot(Vector2(-17, -32.35), 1.2, Color("#ef9d9b"), 0.69)
	draw_arc(Vector2(-17, -19.3), 10.0, PI * 1.12, PI * 1.88, 24, INK, 3.1, true)
	draw_arc(Vector2(-17, -19.3), 10.0, PI * 1.12, PI * 1.88, 24, Color("#a1958a"), 1.45, true)
	for side in [-1, 1]:
		_dot(Vector2(-17 + side * 7, -27.95), 1.59, INK, 0.55)


func _draw() -> void:
	var direction := 1.0 if west else -1.0
	var mirror := Vector2(direction, 1)
	draw_set_transform(Vector2(0, -4), 0, Vector2(1, 0.12))
	draw_circle(Vector2.ZERO, 43.0, Color("#6034292b"), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, mirror)
	_wheel(Vector2(-32, -12), 8)
	_shape([-47,-20, -47,-28, -42,-31, -37,-32, -35,-57, -27,-64, -1,-65,
		20,-67, 34,-61, 38,-34, 47,-32, 50,-16, 41,-15, 15,-10, -12,-8, -34,-11,
		-43,-12, -47,-14, -47,-20], PAINT, 1.65)
	_shape([-43,-15, -29,-10, 11,-14, 43,-19, 42,-14, 30,-13, 6,-11,
		-8,-10, -38,-9, -43,-15], Color("#accddd"), 0)
	_shape([-37,-30, -35,-53, -30,-59, -17,-59, -2,-59, 3,-48, 2,-25, -10,-25, -29,-27, -37,-30], Color("#fff8ec"))
	_shape([-10,-26, -12,-43, -8,-48, -4,-47, -1,-47, 1,-36, 1,-26, -2,-26, -7,-26, -10,-26], Color("#e1d7ce"), 0.8)
	if occupied:
		if not west:
			draw_set_transform(Vector2(35, 0), 0)
		_driver()
		draw_set_transform(Vector2.ZERO, 0, mirror)
	# Windshield sill covers the bottom of the wheel and both sleeves.
	_shape([-37.6,-29, -27,-27, -10,-25, 3.2,-25, 4,-24, 4,-21, 3,-20, -7,-20, -25,-23, -37.2,-22, -37.5,-23, -37.5,-27, -37.6,-29], PAINT, 0)
	draw_polyline(_path([-37,-29, -23,-26.5, -10,-24.5, 2,-25]), INK, 1.5, true)
	_window(9, 1.02)
	_window(23.5, 0.91)
	draw_set_transform(Vector2.ZERO, 0.0, mirror)
	draw_line(Vector2(13, -28), Vector2(16.25, -28.2), INK, 1.3, true)
	draw_line(Vector2(-34.4, -34.5), Vector2(-32.5, -41), Color("#ffffff60"), 1.23, true)
	for x in [-34.2, -17.2]:
		draw_circle(Vector2(x, -22.4), 1.04, INK, true, -1.0, true)
	_dot(Vector2(-40, -21), 2.5, PINK)
	_dot(Vector2(-11.5, -19), 2.65, PINK)
	_shape([-31,-19, -31,-22, -21,-21, -21,-19, -21,-16, -31,-16, -31,-19], Color("#fffbef"), 1.15)
	draw_polyline(_path([-32,-15, -30,-13, -24,-13, -20,-14]), INK, 1.2, true)
	_wheel(Vector2(4, -8.3), 8.3)
	_wheel(Vector2(33, -12.85), 7.6)
	var flower := Vector2(2.7, -71.5)
	draw_line(Vector2(1, -65), flower, INK, 1.6, true)
	for i in 5:
		_dot(flower + Vector2.UP.rotated(TAU * i / 5.0) * 3.75, 2.6, PINK, 1.0)
	_dot(flower, 2.1, Color("#ffdb86"), 1.0)
