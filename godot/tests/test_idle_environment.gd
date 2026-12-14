extends SceneTree

const IdleEnvironment := preload("res://scripts/idle_game/idle_environment.gd")
const Weather := preload("res://scripts/rules/weather_rules.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var day := IdleEnvironment.state(720.0 * 0.3, "2026-11-13", 1200.0, "clear")
	var evening := IdleEnvironment.state(720.0 * 0.6, "2026-11-13", 1200.0, "rain")
	var night := IdleEnvironment.state(720.0 * 0.8, "2026-11-13", 1200.0, "clear")
	check(day.period == "day" and day.tint == Color.WHITE and not day.raining, "day and clear")
	check(evening.period == "evening" and evening.raining and evening.tint != Color.WHITE, "evening and rain")
	check(night.period == "night" and night.tint == Color(0.56, 0.64, 0.80), "night tint")
	check(is_equal_approx(IdleEnvironment.state(720.0, "2026-11-13", 0.0).phase, 0.0), "cycle wraps")
	var forecast := IdleEnvironment.state(0.0, "2026-11-13", 1200.0)
	check(forecast.raining == Weather.raining(Weather.spells("2026-11-13"), 1200.0), "same weather schedule as V1")
	var base := {"home": 1.0, "rest": 2.0, "eat": 3.0, "shared_shade": 4.0, "work": 5.0}
	var result := IdleEnvironment.weights(base, evening)
	check(is_equal_approx(result.eat, 3.9) and result.shared_shade == 8.0 and result.work == 5.0, "rain and evening affect only their choices")
	var late := IdleEnvironment.weights(base, night)
	check(late.home > base.home and late.rest == base.rest and base.home == 1.0 and base.shared_shade == 4.0, "night weight and input preserved")
	check(not IdleEnvironment.weights({"rest": 1.0}, evening).has("shared_shade"), "unavailable actions stay unavailable")
	var rainy_routine := IdleEnvironment.weights({"home": 1.0, "east_walk": 1.0, "event_walk": 1.0}, evening)
	check(rainy_routine.home > 1.0 and rainy_routine.east_walk < 1.0 and rainy_routine.event_walk < 1.0,
		"rain encourages home and discourages long walks")
	check(IdleEnvironment.weights(base, day) == base, "clear daytime retains weights")
	print("IDLE ENVIRONMENT: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
