extends Node2D

const DURATION := 5.0
const FRAMES_PER_SECOND := 6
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


func frame_region() -> Rect2:
	var side := texture.get_height()
	var columns := roundi(float(texture.get_width()) / side)
	var frame := floori((DURATION - remaining) * FRAMES_PER_SECOND) % columns
	return Rect2(frame * side, 0, side, side)


func _draw() -> void:
	if texture == null:
		return
	var alpha := minf(smoothstep(0.0, 0.5, DURATION - remaining), smoothstep(0.0, 0.9, remaining))
	draw_circle(Vector2.ZERO, 37, Color(0.55, 0.63, 0.86, alpha * 0.28), true, -1.0, true)
	draw_texture_rect_region(texture, Rect2(-28, -28, 56, 56), frame_region(), Color(1.0, 1.0, 1.0, alpha * 0.83))
