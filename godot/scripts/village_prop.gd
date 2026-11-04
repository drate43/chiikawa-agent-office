extends Node2D

const TREE_TEXTURES := [
	preload("res://assets/candidates/village_tree_gpt_20261030/tree_source.png"),
	preload("res://assets/candidates/village_tree_gpt_20261030/tree_source.png"),
	preload("res://assets/candidates/village_tree_gpt_20261030/tree_source.png"),
	preload("res://assets/candidates/village_tree_gpt_20261030/tree_source.png"),
]
const TREE_SOURCE_RECTS := [
	Rect2(221, 194, 822, 858),
	Rect2(221, 194, 822, 858),
	Rect2(221, 194, 822, 858),
	Rect2(221, 194, 822, 858),
]
const TREE_DISPLAY_SIZES := [Vector2(100, 104), Vector2(72, 116), Vector2(116, 82), Vector2(102, 108)]
const BUSH_TEXTURE := preload("res://assets/candidates/village_bush_canon_style_v1/bush.png")
const FLOWERING_BUSH_TEXTURE := preload("res://assets/candidates/village_flowering_bush_calendar_ref_v1/bush.png")
const FLOWERING_BUSH_VARIANT_TEXTURE := preload("res://assets/candidates/village_life_generated_v1/flowering_bush.png")
const ROCK_TEXTURE := preload("res://assets/candidates/village_rock_gpt_20261030/rock_source.png")
const ROCK_SOURCE_RECT := Rect2(464, 380, 587, 331)
const ROCK_DISPLAY_RECT := Rect2(-22, -22, 44, 25)
const FOREST_LOG_TEXTURE := preload("res://assets/candidates/village_life_generated_v1/moss_log.png")

var kind := "tree"
var seed_value := 0
var reaction_remaining := 0.0


func _ready() -> void:
	set_process(false)


func react_to_ambient() -> void:
	reaction_remaining = 0.7
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if kind == "rest_petals":
		queue_redraw()
		return
	reaction_remaining = maxf(0.0, reaction_remaining - delta)
	queue_redraw()
	if reaction_remaining == 0.0:
		set_process(false)


func configure(prop_kind: String, variant: int) -> void:
	kind = prop_kind
	seed_value = variant
	if kind == "rest_petals":
		set_process(true)
	if kind in ["tree", "rock", "log"]:
		var body := StaticBody2D.new()
		body.collision_layer = 4
		body.collision_mask = 0
		add_child(body)
		var shape := CollisionShape2D.new()
		if kind == "log":
			var rectangle := RectangleShape2D.new()
			rectangle.size = Vector2(112, 26)
			shape.shape = rectangle
			shape.position = Vector2(0, -18)
		else:
			var circle := CircleShape2D.new()
			circle.radius = 20.0 if kind == "tree" else 15.0
			shape.shape = circle
		body.add_child(shape)
	queue_redraw()


func _draw() -> void:
	if reaction_remaining > 0.0:
		var phase := (0.7 - reaction_remaining) * 13.0
		var strength := reaction_remaining / 0.7
		var angle := sin(phase) * strength * (0.08 if kind in ["bush", "flower_bush"] else 0.04 if kind == "tree" else 0.015)
		draw_set_transform(Vector2(0, -absf(sin(phase)) * strength * 2.0), angle, Vector2.ONE)
	match kind:
		"rest_petals":
			# Low, nonblocking ground flowers mark the quiet edge of the rest area.
			var sway := sin(Time.get_ticks_msec() / 850.0 + float(seed_value)) * 1.5
			for center: Vector2 in [Vector2(-5, 2), Vector2(4, -2)]:
				var bloom: Vector2 = center + Vector2(sway, 0)
				for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					draw_circle(bloom + direction * 3.0, 2.3, Color("#fff1df"))
				draw_circle(bloom, 2.1, Color("#e9c66e"))
			draw_line(Vector2(-10, 6), Vector2(-7, 1), Color("#799f62", 0.8), 1.3)
			draw_line(Vector2(10, 5), Vector2(7, 0), Color("#799f62", 0.8), 1.3)
		"tree":
			_draw_oval(Vector2(0, 5), Vector2(30, 10), Color("#6a915c", 0.35))
			var tree_index := 3 if seed_value % 7 == 0 else seed_value % 3
			var tree_scale := 0.94 + float(seed_value % 4) * 0.04
			var tree_size: Vector2 = TREE_DISPLAY_SIZES[tree_index] * tree_scale
			draw_texture_rect_region(TREE_TEXTURES[tree_index], Rect2(Vector2(-tree_size.x / 2.0, 1.0 - tree_size.y), tree_size), TREE_SOURCE_RECTS[tree_index])
		"rock":
			_draw_oval(Vector2(0, 3), Vector2(22, 6), Color("#719765", 0.35))
			draw_texture_rect_region(ROCK_TEXTURE, ROCK_DISPLAY_RECT, ROCK_SOURCE_RECT)
		"log":
			_draw_oval(Vector2(0, 1), Vector2(65, 13), Color("#719765", 0.25))
			draw_texture_rect_region(FOREST_LOG_TEXTURE, Rect2(-75, -46, 150, 50), Rect2(106, 169, 1670, 576))
		"bush", "flower_bush":
			_draw_oval(Vector2(0, 4), Vector2(30, 8), Color("#729969", 0.25))
			var bush_scale := 0.94 + float(seed_value % 4) * 0.04
			var use_variant := kind == "flower_bush" and seed_value % 2 == 0
			var bush_texture: Texture2D = FLOWERING_BUSH_VARIANT_TEXTURE if use_variant else FLOWERING_BUSH_TEXTURE if kind == "flower_bush" else BUSH_TEXTURE
			var source_rect := Rect2(139, 207, 1277, 645) if use_variant else Rect2(160, 245, 1240, 600) if kind == "flower_bush" else Rect2(171, 265, 1223, 590)
			draw_texture_rect_region(bush_texture, Rect2(Vector2(-29, -39) * bush_scale, Vector2(58, 39) * bush_scale), source_rect)
	if reaction_remaining > 0.0:
		draw_set_transform(Vector2.ZERO)


func _draw_oval(center: Vector2, radius: Vector2, tint: Color) -> void:
	var points := PackedVector2Array()
	for index in range(16):
		var angle := TAU * float(index) / 16.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, tint)
