@tool
extends Control

var reference_texture: Texture2D
var sprite_texture: Texture2D
var opacity := 0.5
var zoom := 3.0
var pan := Vector2.ZERO
var sprite_offset := Vector2.ZERO
var dragging := false


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(420, 420)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.17, 0.18, 0.2))
	var checker_size := 16.0
	for y in range(0, int(size.y / checker_size) + 1):
		for x in range(0, int(size.x / checker_size) + 1):
			if (x + y) % 2 == 0:
				draw_rect(Rect2(x * checker_size, y * checker_size, checker_size, checker_size), Color(0.23, 0.24, 0.26))
	var frame_size := Vector2(128, 128) * zoom
	var origin := (size - frame_size) * 0.5 + pan
	if reference_texture != null:
		draw_texture_rect(reference_texture, Rect2(origin, frame_size), false)
	if sprite_texture != null:
		var target := Rect2(origin + sprite_offset * zoom, frame_size)
		draw_texture_rect(sprite_texture, target, false, Color(1, 1, 1, opacity))
	draw_rect(Rect2(origin, frame_size), Color(0.8, 0.8, 0.8, 0.8), false, 1.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom = minf(zoom * 1.15, 16.0)
			queue_redraw()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom = maxf(zoom / 1.15, 0.5)
			queue_redraw()
		elif event.button_index == MOUSE_BUTTON_MIDDLE or event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
	if event is InputEventMouseMotion and dragging:
		pan += event.relative
		queue_redraw()
