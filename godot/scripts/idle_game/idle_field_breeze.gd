extends Node2D

# Keep field decoration anchored. Visitors and creatures belong to events.
const Ground := preload("res://scripts/idle_game/idle_open_ground.gd")
const ROOTS := [Vector2(331, 245), Vector2(1398, 360), Vector2(63, 780)]
const CREEK := Vector2(2286, 470)
const STEP := 1.0 / 12.0
var elapsed := 0.0


func _process(delta: float) -> void:
	var frame := floori(elapsed / STEP)
	elapsed += delta
	if floori(elapsed / STEP) != frame:
		queue_redraw()


func _at_dusk() -> bool:
	var village := get_parent()
	return village.map_mode == "full" and village._environment_state().period == "evening"


func _draw() -> void:
	for i in ROOTS.size():
		draw_set_transform(ROOTS[i], 0.06 * sin(elapsed * 1.7 + i * 2.1))
		draw_texture_rect(Ground.GRASSES[i], Rect2(-17, -24, 34, 25), false)
	if _at_dusk():
		draw_set_transform(CREEK, 0, Vector2(1, 0.35))
		for offset: float in [0.0, 0.5]:
			var t := fposmod(elapsed / 3.6 + offset, 1.0)
			draw_arc(Vector2.ZERO, 4.0 + t * 21.0, 0, TAU, 36,
				Color(1, 0.96, 0.82, 0.54 * sin(t * PI)), 1.8, true)
	draw_set_transform(Vector2.ZERO)
