extends Node2D

const IdleEnvironment := preload("res://scripts/idle_game/idle_environment.gd")
const CATALOG := "res://data/idle_game/expanded_world_events.json"

var definition: Dictionary
var active := false
var fired := false
var previous_phase := -1.0
var trail_direction := Vector2.LEFT


func _ready() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	definition = catalog.sky_events.riverside_shooting_star
	z_index = 20
	hide()


func tick(_delta: float, environment: Dictionary, zones: Dictionary, _game_seconds: float) -> void:
	var phase := float(environment.phase)
	if phase < previous_phase or environment.period != definition.period:
		fired = false
	previous_phase = phase
	var zone: Dictionary = zones.get(definition.zone, {})
	var bounds: Rect2 = zone.get("bounds", Rect2())
	if environment.period != definition.period or environment.raining or not bounds.has_area():
		active = false
		hide()
		return
	var duration := float(definition.duration_seconds)
	var offset := (phase - float(definition.start_phase)) * IdleEnvironment.CYCLE_SECONDS
	if not active:
		# Use the restored village clock, so restarting cannot create another pass.
		if fired or offset < 0.0 or offset >= duration:
			return
		active = true
		fired = true
	if offset < 0.0 or offset >= duration:
		active = false
		hide()
		return
	var from := bounds.position + bounds.size * Vector2(0.19, 0.13)
	var to := bounds.position + bounds.size * Vector2(0.82, 0.48)
	trail_direction = to.direction_to(from)
	var progress := offset / duration
	position = from.lerp(to, progress)
	modulate.a = minf(smoothstep(0.0, 0.13, progress), 1.0 - smoothstep(0.76, 1.0, progress))
	show()
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	var tail := trail_direction * 29.0
	var side := trail_direction.orthogonal()
	draw_colored_polygon(PackedVector2Array([tail, side * 3.0, -side * 3.0]), Color("#ffe9a290"))
	draw_line(tail * 0.74, Vector2.ZERO, Color("#fff1c8"), 1.5, true)
	var star := PackedVector2Array()
	for tip in 10:
		star.append(Vector2.UP.rotated(tip * TAU / 10.0) * (6.5 if tip % 2 == 0 else 3.2))
	draw_colored_polygon(star, Color("#fff5bf"))
