extends SceneTree

# Scene-free checks of rules/weather_rules.gd (date-seeded showers) and weather_layer.gd's state (force, clock, serial).
const Rules := preload("res://scripts/rules/weather_rules.gd")
const Layer := preload("res://scripts/weather_layer.gd")
var failures := 0


func _eq(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		failures += 1
		push_error("WEATHER RULES FAIL %s: got %s want %s" % [label, str(got), str(want)])


func _initialize() -> void:
	_eq("same date, same showers", Rules.spells("2026-11-03"), Rules.spells("2026-11-03"))
	var counts := {}
	for day in range(1, 366):
		var date := Time.get_date_string_from_unix_time(1767225600 + day * 86400)
		var spells := Rules.spells(date)
		counts[spells.size()] = counts.get(spells.size(), 0) + 1
		_eq("at most %d showers %s" % [Rules.MAX_SPELLS, date], spells.size() <= Rules.MAX_SPELLS, true)
		for index in range(spells.size()):
			var spell: Array = spells[index]
			var length: float = spell[1] - spell[0]
			_eq("shower length %s" % date, length >= Rules.SPELL_SECONDS[0] and length <= Rules.SPELL_SECONDS[1], true)
			_eq("inside the day %s" % date, spell[0] >= 0.0 and spell[1] <= Rules.DAY_SECONDS, true)
			if index > 0:
				_eq("sorted, no overlap %s" % date, spells[index - 1][1] <= spell[0], true)
	_eq("dry, one-shower and two-shower days all occur", counts.has(0) and counts.has(1) and counts.has(2), true)
	var spells := [[100.0, 400.0], [1000.0, 1300.0]]
	_eq("before a shower", Rules.raining(spells, 99.9), false)
	_eq("shower start", Rules.raining(spells, 100.0), true)
	_eq("shower end is dry", Rules.raining(spells, 400.0), false)
	_eq("second shower", Rules.raining(spells, 1200.0), true)
	_eq("no showers", Rules.raining([], 500.0), false)
	_eq("force rain", Rules.mode(" Rain "), "rain")
	_eq("force clear", Rules.mode("clear"), "clear")
	_eq("unset follows the schedule", Rules.mode(""), "")
	_eq("unknown follows the schedule", Rules.mode("snow"), "")
	# Layer state: one serial per shower, forced or scheduled. Headless never draws.
	var layer: Node2D = Layer.new()
	layer.forced = ""
	var date := ""
	var shower: Array = []
	for day in range(1, 366):
		date = Time.get_date_string_from_unix_time(1767225600 + day * 86400)
		if not Rules.spells(date).is_empty() and Rules.spells(date)[0][0] > 120.0 and Rules.spells(date)[0][1] < Rules.DAY_SECONDS - 60.0:
			shower = Rules.spells(date)[0]
			break
	var parts := date.split("-")
	var at := func(second: float) -> Dictionary:
		var whole := int(second)
		return {"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]), "hour": whole / 3600, "minute": whole / 60 % 60, "second": whole % 60}
	var clock := [at.call(shower[0] - 60.0)]
	layer.now = func() -> Dictionary: return clock[0]
	root.add_child(layer)
	_eq("dry before the scheduled shower", layer.raining, false)
	clock[0] = at.call(shower[0] + 30.0)
	layer.refresh()
	_eq("scheduled shower rains", [layer.raining, layer.rain_serial], [true, 1])
	layer.refresh()
	_eq("same shower keeps its serial", layer.rain_serial, 1)
	clock[0] = at.call(shower[1] + 30.0)
	layer.refresh()
	_eq("shower over", layer.raining, false)
	layer.force("rain")
	_eq("forced rain is a new shower", [layer.raining, layer.rain_serial], [true, 2])
	layer.force("clear")
	_eq("forced clear", layer.raining, false)
	layer._process(1.5)
	_eq("headless draws nothing", [layer.visible, layer.intensity], [false, 0.0])
	layer.free()
	if failures == 0:
		print("WEATHER RULES UNIT PASS")
	quit(1 if failures > 0 else 0)
