extends Node

# In-game elapsed time only. No wall clock, activity, or task-state input.
const CYCLE_SECONDS := 720.0
const DAY_PHASE := 0.0
const EVENING_PHASE := 0.55
const NIGHT_PHASE := 0.78
const PHASES := [0.0, 0.35, EVENING_PHASE, 0.72, 0.85, 1.0]
const COLORS := [Color.WHITE, Color.WHITE, Color(1.0, 0.84, 0.72), Color(0.56, 0.64, 0.80), Color(0.56, 0.64, 0.80), Color.WHITE]

var phase := DAY_PHASE
var cycling := true
var environment_items: Array[CanvasItem] = []
var original_colors: Array[Color] = []


func configure(items: Array[CanvasItem]) -> void:
	environment_items = items
	original_colors.clear()
	for item in items:
		original_colors.append(item.self_modulate)
	_apply_color()


# Test/preview entry point: 0 = day, 0.55 = evening, 0.78 = night.
# Set cycling = true afterwards to continue from the selected phase.
func set_phase(value: float) -> void:
	phase = fposmod(value, 1.0)
	cycling = false
	_apply_color()


func _process(delta: float) -> void:
	if not cycling:
		return
	phase = fposmod(phase + delta / CYCLE_SECONDS, 1.0)
	_apply_color()


func _apply_color() -> void:
	var tint := Color.WHITE
	for index in range(PHASES.size() - 1):
		if phase <= PHASES[index + 1]:
			var weight := smoothstep(PHASES[index], PHASES[index + 1], phase)
			tint = COLORS[index].lerp(COLORS[index + 1], weight)
			break
	for index in range(environment_items.size()):
		# Only the environment item's own drawing changes, never child UI.
		environment_items[index].self_modulate = original_colors[index] * tint
