extends Node2D

const APPEAR_SECONDS := 6.0
const SHAPE := preload("res://assets/candidates/tv_encounter_black_star_v2/sprite.png")
const SHAPE_REGION := Rect2(94, 51, 1021, 1238)

var shown_tonight := false
var remaining := 0.0


func tick(delta: float, night: bool, room_open: bool) -> void:
	if not night:
		shown_tonight = false
		remaining = 0.0
	elif not room_open:
		remaining = 0.0
	elif not shown_tonight:
		shown_tonight = true
		remaining = APPEAR_SECONDS
	else:
		remaining = maxf(0.0, remaining - delta)
	visible = night and room_open
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(-9, 5), Vector2(-13, 15), Color("#795c51"), 3.0, true)
	draw_line(Vector2(9, 5), Vector2(13, 15), Color("#795c51"), 3.0, true)
	draw_circle(Vector2.ZERO, 12.0, Color("#bd7890"), true, -1.0, true)
	draw_circle(Vector2.ZERO, 9.6, Color("#fff4d9"), true, -1.0, true)
	draw_line(Vector2.ZERO, Vector2(0, -6), Color("#634d50"), 1.6, true)
	draw_line(Vector2.ZERO, Vector2(4, 2), Color("#634d50"), 1.6, true)
	if remaining <= 0.0:
		return
	var altitude := smoothstep(0.0, 0.9, APPEAR_SECONDS - remaining) * 28.0
	var center := Vector2(4, -7 - altitude)
	var tint := Color.WHITE
	tint.a = smoothstep(0.0, 0.9, remaining)
	draw_texture_rect_region(SHAPE, Rect2(center - Vector2(15, 18), Vector2(30, 36)), SHAPE_REGION, tint)
