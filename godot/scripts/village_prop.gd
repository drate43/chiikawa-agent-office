extends Node2D

var kind := "tree"
var seed_value := 0
var time := 0.0


func configure(prop_kind: String, variant: int) -> void:
	kind = prop_kind
	seed_value = variant
	if kind in ["tree", "rock"]:
		var body := StaticBody2D.new()
		body.collision_layer = 4
		body.collision_mask = 0
		add_child(body)
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 20.0 if kind == "tree" else 15.0
		shape.shape = circle
		body.add_child(shape)
	queue_redraw()


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	var sway := sin(time * 1.05 + float(seed_value) * 0.82) * 2.2
	match kind:
		"tree":
			_draw_oval(Vector2(0, 5), Vector2(30, 10), Color("#6a915c", 0.35))
			draw_rect(Rect2(Vector2(-9, -57), Vector2(18, 61)), Color("#8c674b"))
			draw_line(Vector2(-3, -33), Vector2(-18, -50), Color("#8c674b"), 5.0)
			draw_circle(Vector2(-18 + sway, -61), 27.0, Color("#67a568"))
			draw_circle(Vector2(16 + sway, -67), 30.0, Color("#5a9b5f"))
			draw_circle(Vector2(sway, -82), 33.0, Color("#79b775"))
			draw_circle(Vector2(-11 + sway, -91), 13.0, Color("#91c788", 0.72))
		"rock":
			_draw_oval(Vector2(0, 3), Vector2(22, 6), Color("#719765", 0.35))
			draw_colored_polygon(PackedVector2Array([Vector2(-19, 2), Vector2(-15, -10), Vector2(-4, -15), Vector2(12, -12), Vector2(20, 1)]), Color("#a5aa96"))
			draw_line(Vector2(-10, -10), Vector2(4, -12), Color("#d8dac5"), 2.0)
		"bush":
			_draw_oval(Vector2(0, 4), Vector2(30, 8), Color("#729969", 0.25))
			draw_circle(Vector2(-14 + sway, -8), 18.0, Color("#609d62"))
			draw_circle(Vector2(12 + sway, -11), 22.0, Color("#79b074"))
			draw_circle(Vector2(-1 + sway, -20), 18.0, Color("#91c284"))
			if seed_value % 3 == 0:
				draw_circle(Vector2(-15 + sway, -23), 3.0, Color("#e9bd9d"))
				draw_circle(Vector2(14 + sway, -22), 3.0, Color("#e9bd9d"))


func _draw_oval(center: Vector2, radius: Vector2, tint: Color) -> void:
	var points := PackedVector2Array()
	for index in range(16):
		var angle := TAU * float(index) / 16.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, tint)
