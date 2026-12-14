extends Node2D

# The clerk owns the outbound flight. X27 owns a separate, shorter recall.
const Geometry := preload("res://scripts/frame_geometry.gd")
const FlightPortrait := preload("res://scripts/idle_game/idle_flight_portrait.gd")
const GATE := 2025
const FLIGHT_SECONDS := 8.0
const INK := Color("#664f4a")
const STEEL := Color("#cdd8d4")
const GOLD := Color("#ffce64")
const TEAL := Color("#73b9ab")

var _actor: Node2D
var _view: AnimatedSprite2D
var _label: Label
var _was_named := false
var _start: Vector2
var _gate: Vector2
var _rest: Vector2
var _height: float
var _width: float
var _air := 0.0
var _progress := 0.0
var _outbound := false
var _ground_z: int
var _flight: FlightPortrait
var _standing_tint := Color.WHITE


func depart(actor: Node2D, destination: Vector2) -> void:
	_outbound = true
	actor.set_walking_lane(Vector2.ZERO)
	actor.set_hunt_cape(true)
	actor.play_action("home", Vector2.DOWN)
	actor.show_cue("", 0.0)
	actor.sprite.animation = &"idle_S"
	actor.sprite.pause()
	begin(actor, actor.sprite, destination)


func begin(actor: Node2D, view: AnimatedSprite2D, destination: Vector2) -> void:
	name = "TicketFlight" if _outbound else "RecallLift"
	_ground_z = actor.z_index
	actor.z_index = maxi(_ground_z, 16)
	_actor = actor
	_view = view
	_start = actor.position
	_gate = destination
	_label = actor.get("name_label")
	if is_instance_valid(_label):
		_was_named = _label.visible
		_label.hide()
	view.transform = Transform2D.IDENTITY
	view.flip_h = false
	var frame := view.sprite_frames.get_frame_texture(&"idle_S", 0)
	var pivot := Geometry.RUNTIME_FOOT_PIVOT if frame.get_width() == Geometry.RUNTIME_FRAME_SIZE else Geometry.FOOT_PIVOT
	var fit: float = actor.animation_scale("idle_S") if actor.has_method("animation_scale") else Geometry.fit_scale(view.sprite_frames)
	view.scale = Vector2.ONE * fit
	_rest = (frame.get_size() * 0.5 - pivot) * fit + Vector2.DOWN * Geometry.AGENT_GROUND_SINK
	var bounds := frame.get_image().get_used_rect()
	_height = (pivot.y - bounds.position.y) * fit
	_width = clampf(bounds.size.x * fit * 0.45, 26.0, 37.0)
	if _outbound:
		_flight = FlightPortrait.new()
		add_child(_flight)
		_flight.prepare(actor.character_id, _height, _width)
		_standing_tint = view.self_modulate
		if _flight.portrait != null:
			view.self_modulate.a = 0.0
	advance(0.0)


func advance(t: float) -> void:
	_progress = clampf(t, 0.0, 1.0)
	if _outbound:
		_actor.position = _start.lerp(_gate, smoothstep(0.18, 0.80, t))
		_air = 76.0 * smoothstep(0.12, 0.24, t) * (1.0 - smoothstep(0.76, 0.9, t))
	else:
		_actor.position = _start.lerp(_gate, smoothstep(0.36, 0.78, t))
		_air = 53.0 * smoothstep(0.26, 0.41, t) * (1.0 - smoothstep(0.72, 0.86, t))
	_view.position = _rest + Vector2.UP * _air
	if _outbound:
		_flight.advance(t, _air)
	queue_redraw()


func _exit_tree() -> void:
	if is_instance_valid(_label):
		_label.visible = _was_named
	if is_instance_valid(_actor):
		_actor.z_index = _ground_z
		if _progress < 1.0:
			_actor.position = _start
	if _outbound and is_instance_valid(_view):
		_view.position = _rest
		_view.self_modulate = _standing_tint


func _draw() -> void:
	var t := _progress
	if _air > 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.23))
		draw_circle(Vector2.ZERO, 23.0 - 0.14 * _air, Color(0.29, 0.21, 0.16, 0.17), true, -1, true)
		draw_set_transform(Vector2.ZERO)
	if _outbound:
		_draw_dispatch(t)
		return
	var title := "토벌 실패 · 집게 귀환" if t < 0.67 else "무사히 돌아왔어요"
	var baseline := Vector2(-95, 24)
	draw_string_outline(ThemeDB.fallback_font, baseline, title, HORIZONTAL_ALIGNMENT_CENTER, 190, 15, 4, Color("#fff9ea"))
	draw_string(ThemeDB.fallback_font, baseline, title, HORIZONTAL_ALIGNMENT_CENTER, 190, 15, INK)
	if t < 0.31:
		for i in 7:
			var age := clampf((t - 0.017 * i) * 5.0, 0.0, 1.0)
			var puff := Vector2((i - 3) * (6.5 + age * 9.0), -age * (20 + (i % 3) * 12))
			var r := 11.0 * sin(PI * age)
			if r > 0.5:
				draw_circle(puff, r, Color(1.0, 0.99, 0.92, 0.88), true, -1, true)
	var dock := smoothstep(0.03, 0.22, t) * (1.0 - smoothstep(0.89, 1.0, t))
	var grip := smoothstep(0.17, 0.26, t) * (1.0 - smoothstep(0.85, 0.92, t))
	var head := Vector2(0, -_height - _air - 8.0 - (1.0 - dock) * 105.0)
	var reach := 24.0 + maxf(0.0, _height - 84.0) * 0.7
	var latch := head + Vector2.DOWN * lerpf(20.0, 8.0, grip)
	draw_line(head, latch, INK, 5, true)
	draw_line(head, latch, STEEL, 2, true)
	_joint(latch, 3.5, TEAL)
	for side in [-1, 1]:
		var tip := _width + (1.0 - grip) * 16.0
		var arm := PackedVector2Array([head, head + Vector2(side * (tip + 1), 8),
			head + Vector2(side * (tip + 5), reach), head + Vector2(side * (tip - 3), reach + 5)])
		draw_polyline(arm, INK, 6.0, true)
		draw_polyline(arm, STEEL, 3.3, true)
		_joint(arm[1], 4, STEEL)
		_joint(arm[3], 4, TEAL)
	var hub := head + Vector2.UP * 16.0
	draw_line(head, hub, INK, 5.0, true)
	var axis := Vector2(cos(t * TAU * 15), sin(t * TAU * 15) * 0.18) * 27.0
	draw_line(hub - axis, hub + axis, INK, 6.0, true)
	draw_line(hub - axis, hub + axis, GOLD, 3.6, true)
	_joint(hub, 4.0, GOLD)
	_joint(head, 10.0, GOLD)
	_joint(head, 5.0, TEAL)
	draw_circle(head - Vector2(1.3, 1.5), 1.6, Color.WHITE, true, -1, true)


func _draw_dispatch(t: float) -> void:
	if 0.86 < t and t < 0.99:
		var age := (t - 0.86) / 0.13
		for side in [-1, 1]:
			for i in 3:
				var puff := Vector2(side * (15 + age * 24 + i * 10), -4 - age * (5 + i * 4))
				draw_circle(puff, (8 - i) * sin(PI * age), Color(1.0, 0.98, 0.86, 0.84), true, -1, true)


func _joint(at: Vector2, radius: float, fill: Color) -> void:
	draw_circle(at, radius, INK, true, -1, true)
	draw_circle(at, radius - 1.5, fill, true, -1, true)
