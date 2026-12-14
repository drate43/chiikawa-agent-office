extends SceneTree

const Selection := preload("res://scripts/rules/idle_world_event_selection.gd")
var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE WORLD EVENT SELECTION FAIL: " + message)

func _initialize() -> void:
	var definitions := [
		{"id": "A", "actor": "chiikawa", "witnesses": [], "weight": 1.0},
		{"id": "B", "actor": "hachiware", "witnesses": [], "weight": 1.0},
		{"id": "C", "actor": "chiikawa", "witnesses": ["hachiware"], "weight": 1.0}]
	var history := []
	for index in range(4):
		history.append({"action": "ambient_A", "resident_ids": ["chiikawa"]})
	var ordered: Array = Selection.ordered(definitions, history, 5)
	_check(ordered.size() == 3 and ordered[0].id != "A", "repeated lead does not keep first place")
	_check(definitions[0].id == "A", "source catalog order stays intact")
	var again: Array = Selection.ordered(definitions, history, 5)
	_check(again.map(func(event: Dictionary): return event.id) == ordered.map(func(event: Dictionary): return event.id),
		"same attempt and history give the same ordering")
	for index in range(30):
		history.append({"action": "rest", "resident_ids": ["chiikawa"]})
	_check(Selection.ordered(definitions, history, 5) == ordered,
		"ordinary activity entries do not erase the recent event balance")
	var pause := {"id": "shower", "actor": "chiikawa", "weather": "rain", "require_stationary": true}
	var ordinary := pause.duplicate()
	ordinary.erase("weather")
	_check(Selection._score(pause, {}, {}, "", 2) < Selection._score(ordinary, {}, {}, "", 2),
		"a first short weather window has priority over a repeatable scene")
	_check(Selection._score(pause, {"shower": 1}, {}, "", 2) == Selection._score(ordinary, {"shower": 1}, {}, "", 2),
		"the weather priority expires after discovery")
	print("IDLE WORLD EVENT SELECTION: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
