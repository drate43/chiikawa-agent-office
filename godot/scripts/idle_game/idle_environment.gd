extends RefCounted

const Weather := preload("res://scripts/rules/weather_rules.gd")
const CYCLE_SECONDS := 720.0 # Same elapsed-time cycle as village_day_night.gd.
const PHASES := [0.0, 0.35, 0.55, 0.72, 0.85, 1.0]
const COLORS := [Color.WHITE, Color.WHITE, Color(1.0, 0.84, 0.72), Color(0.56, 0.64, 0.80), Color(0.56, 0.64, 0.80), Color.WHITE]


# Local date and local second of day drive V1's weather schedule; elapsed time drives lighting.
static func state(elapsed_seconds: float, date: String, second_of_day: float, weather_override: String = "") -> Dictionary:
	var phase := fposmod(elapsed_seconds / CYCLE_SECONDS, 1.0)
	var tint := Color.WHITE
	for index in range(PHASES.size() - 1):
		if phase <= PHASES[index + 1]:
			tint = COLORS[index].lerp(COLORS[index + 1], smoothstep(PHASES[index], PHASES[index + 1], phase))
			break
	var period := "morning" if phase < 0.18 else "day" if phase < 0.55 else "evening" if phase < 0.72 else "night"
	var override := Weather.mode(weather_override)
	var raining: bool = override == "rain" if not override.is_empty() else Weather.raining(Weather.spells(date), second_of_day)
	return {"phase": phase, "period": period, "tint": tint, "raining": raining}


# Placeholder presentation weights, not real-world productivity or rewards.
# Only existing candidate keys are changed, so an unavailable action stays unavailable.
static func weights(base_weights: Dictionary, environment: Dictionary) -> Dictionary:
	var result := base_weights.duplicate(true)
	if environment.get("period") == "night" and result.has("home"):
		result.home = float(result.home) * 1.85
	if environment.get("period") == "evening" and result.has("eat"):
		result.eat = float(result.eat) * 1.3
	if environment.get("period") in ["morning", "day"] and result.has("river_lookout"):
		result.river_lookout = float(result.river_lookout) * 1.35
	if environment.get("period") == "evening" and result.has("southeast_rest"):
		result.southeast_rest = float(result.southeast_rest) * 1.55
	if environment.get("raining", false):
		if result.has("shared_shade"):
			result.shared_shade = float(result.shared_shade) * 2.0
		if result.has("home"):
			result.home = float(result.home) * 1.45
		for action in ["east_walk", "event_walk", "river_lookout", "southeast_rest", "meadow_rest", "explore_walk", "forest_observe"]:
			if result.has(action):
				result[action] = float(result[action]) * 0.5
	return result
