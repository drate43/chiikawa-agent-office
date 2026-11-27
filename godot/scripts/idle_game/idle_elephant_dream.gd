extends Node2D

const DURATION := 5.0
var texture: Texture2D
var remaining := 0.0
var shown_tonight := false


func tick(delta: float, night: bool, eligible: bool) -> void:
	if not night:
		shown_tonight = false
	if not eligible:
		remaining = 0.0
	elif not shown_tonight:
		shown_tonight = true
		remaining = DURATION
	else:
		remaining = maxf(0.0, remaining - delta)
	visible = remaining > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	if texture == null:
		return
	var alpha := minf(smoothstep(0.0, 0.5, DURATION - remaining), smoothstep(0.0, 0.9, remaining))
	draw_circle(Vector2.ZERO, 37, Color(0.55, 0.63, 0.86, alpha * 0.28), true, -1.0, true)
	var size := texture.get_size() * (56.0 / texture.get_height())
	draw_texture_rect(texture, Rect2(-size / 2.0, size), false, Color(1.0, 1.0, 1.0, alpha * 0.83))
