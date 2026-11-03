extends Node2D

# Rain state (rules/weather_rules.gd) and its screen effect: a light dim and falling streaks drawn over the visible
# world, under every HUD CanvasLayer. Pure scenery: never reads or writes agent, registry or task state.
# Events read `raining` and `rain_serial` (one shower = one serial). Headless runs keep the state but draw nothing.
const Rules := preload("res://scripts/rules/weather_rules.gd")
const FADE_SECONDS := 2.0
const DROPS := 110
const DROP_STEP := Vector2(-0.22, 1.0) * 16.0 # one streak, slanted
const DROP_SPEED := 900.0 # screen px/s
const DIM := Color(0.24, 0.30, 0.42, 0.2)
const STREAK := Color(0.62, 0.72, 0.9, 0.6) # mid blue-gray: visible on light day ground and on night tint

var raining := false
var rain_serial := 0
var forced := Rules.mode(OS.get_environment("CHIIKAWA_WEATHER"))
var now := func() -> Dictionary: return Time.get_datetime_dict_from_system() # tests inject a fixed clock
var intensity := 0.0
var drops := PackedVector2Array() # normalized screen positions
var check_remaining := 0.0
var schedule_date := ""
var schedule: Array = []
var draws := DisplayServer.get_name() != "headless"


func _init() -> void:
	z_index = 10 # over booth art (5) and its marks (6); the HUD lives on CanvasLayers above the world
	visible = false


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 33
	for _drop in range(DROPS):
		drops.append(Vector2(random.randf(), random.randf()))
	refresh()


# "rain" / "clear" force the weather, "" follows the date schedule.
func force(value: String) -> void:
	forced = Rules.mode(value)
	refresh()


func refresh() -> void:
	var was := raining
	if forced.is_empty():
		var time: Dictionary = now.call()
		var date := "%04d-%02d-%02d" % [time.year, time.month, time.day]
		if date != schedule_date:
			schedule_date = date
			schedule = Rules.spells(date)
		raining = Rules.raining(schedule, time.hour * 3600.0 + time.minute * 60.0 + time.second)
	else:
		raining = forced == "rain"
	if raining and not was:
		rain_serial += 1


func _process(delta: float) -> void:
	check_remaining -= delta
	if check_remaining <= 0.0:
		check_remaining = 1.0
		refresh()
	if not draws:
		return
	intensity = move_toward(intensity, 1.0 if raining else 0.0, delta / FADE_SECONDS)
	visible = intensity > 0.0
	if not visible:
		return
	var size := get_viewport_rect().size
	var fall := DROP_STEP.normalized() * DROP_SPEED * delta
	for index in range(drops.size()):
		drops[index] = (drops[index] + Vector2(fall.x / size.x, fall.y / size.y)).posmod(1.0)
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_set_transform_matrix(get_global_transform_with_canvas().affine_inverse()) # draw in screen pixels
	draw_rect(Rect2(Vector2.ZERO, size), Color(DIM, DIM.a * intensity))
	var lines := PackedVector2Array()
	for drop in drops:
		var head := Vector2(drop.x * (size.x + 80.0), drop.y * size.y) # wider than the screen: the slant leaves no empty edge
		lines.append(head)
		lines.append(head + DROP_STEP)
	draw_multiline(lines, Color(STREAK, STREAK.a * intensity), 2.0)
