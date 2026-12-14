extends SceneTree

const Rules := preload("res://scripts/rules/idle_life_event_rules.gd")
const Events := preload("res://scripts/idle_game/idle_life_events.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	_run()


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("IDLE LIFE EVENTS FAIL: " + message)


func _residents(distance: float = 120.0) -> Array:
	return [{"id": "chiikawa", "position": Vector2.ZERO, "zone": "rest", "visible": true,
		"available": true, "stationary": true, "ai_busy": false},
		{"id": "hachiware", "position": Vector2(distance, 0), "zone": "rest", "visible": true,
		"available": true, "stationary": true, "ai_busy": false},
		{"id": "usagi", "position": Vector2(500, 0), "zone": "rest", "visible": true,
		"available": true, "stationary": true, "ai_busy": false}]


func _run() -> void:
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	var definitions := Rules.catalog(source)
	_check(definitions.size() == 3 and definitions[0].id == "C" and definitions[1].id == "V22" and definitions[2].id == "V23", "only the three requested V1 scenes are selected")
	_check(definitions[0].canon_scope == "official_synopsis_only" and definitions[1].staging == "game_reconstruction", "source scope and reconstruction attribution survive")
	for definition in definitions:
		for visual in definition.visuals.values():
			if visual.has("sheet"):
				_check(FileAccess.file_exists(visual.sheet.path), "existing candidate sheet exists: " + visual.sheet.path)
	var residents := _residents()
	var original := residents.duplicate(true)
	_check(Rules.participants(definitions[0], residents, "day") == ["chiikawa", "hachiware"], "C uses its original actor and witness")
	_check(Rules.participants(definitions[0], _residents(95), "day").is_empty(), "C rejects too-close positions")
	_check(Rules.participants(definitions[0], _residents(161), "day").is_empty(), "C rejects outside distance")
	_check(not Rules.participants(definitions[1], _residents(160), "day").is_empty() and not Rules.participants(definitions[1], _residents(300), "day").is_empty(), "V22 includes both distance boundaries")
	_check(Rules.participants(definitions[1], _residents(301), "day").is_empty(), "V22 rejects out of range")
	_check(Rules.participants(definitions[2], residents, "day").is_empty(), "V23 requires morning")
	_check(Rules.participants(definitions[2], residents, "morning") == ["chiikawa"], "V23 is a solo chiikawa scene")
	var hidden := _residents(200)
	hidden[0].erase("visible")
	_check(Rules.participants(definitions[2], hidden, "morning").is_empty(), "V23 needs confirmed visibility")
	hidden[0].visible = false
	_check(Rules.participants(definitions[1], hidden, "day").is_empty(), "V22 rejects an invisible lead")
	hidden[0].visible = true
	hidden[1].visible = false
	_check(Rules.participants(definitions[1], hidden, "day").is_empty(), "V22 rejects an invisible witness")
	_check(Rules.participants(definitions[2], hidden, "morning") == ["chiikawa"], "a hidden bystander does not block V23")
	for change in [{"available": false}, {"stationary": false}, {"ai_busy": true},
			{"zone": "work"}, {"position": Vector2(INF, 0)}]:
		var busy := _residents()
		busy[0].merge(change, true)
		_check(Rules.participants(definitions[0], busy, "day").is_empty(), "busy, moving or unsafe actor rejected: " + str(change))
	_check(Rules.participants(definitions[0], [residents[0], residents[2]], "day").is_empty(), "usagi never silently replaces a missing V1 witness")
	_check(Rules.choose(definitions, residents, "day", 100, {"C": 101}).is_empty(), "cooldown blocks an otherwise eligible scene")
	_check(residents == original, "pure selection does not move or modify residents")
	var model := Events.new()
	model.configure(source)
	_check(model.try_start(residents, 44, "day").is_empty(), "initial quiet period uses V1 setting")
	var started := model.try_start(residents, 45, "day")
	_check(started.id == "C" and started.phase == "preview", "scene starts with preview")
	_check(model.try_start(residents, 46, "day").is_empty(), "only one active scene at a time")
	started.resident_ids.clear()
	_check(model.snapshot().resident_ids.size() == 2, "returned state cannot mutate owned cast")
	var state := model.advance(1, residents, 46, "day")
	_check(state.event.phase == "action", "preview becomes action")
	state = model.advance(float(definitions[0].duration_seconds), residents, 57, "day")
	_check(state.event.phase == "reaction", "action becomes witness reaction")
	state = model.advance(1.5, residents, 58.5, "day")
	_check(state.status == "completed" and state.event.observed and state.event.source == "virtual_life", "only a full scene returns virtual observed completion")
	_check(model.advance(100, residents, 158.5, "day").is_empty() and model.snapshot().is_empty(), "completed scene cannot finish twice")
	_check(model.try_start(residents, 700, "day").is_empty(), "scene cooldown survives full completion")
	_check(not model.try_start(residents, 800, "day").is_empty(), "expired cooldown permits another scene")
	var busy := _residents()
	busy[1].ai_busy = true
	state = model.advance(100, busy, 801, "day")
	_check(state.status == "cancelled" and state.reason == "participant_unavailable", "AI request cancels before a large tick could complete")
	_check(model.advance(100, residents, 901, "day").is_empty(), "cancelled scene cannot produce completion")
	_check(model.try_start(residents, 850, "day").is_empty(), "cancelled event retains cooldown")
	model.configure(source)
	model.try_start(_residents(200), 45, "day")
	state = model.advance(1, _residents(200), 46, "day", false)
	state = model.advance(10, _residents(200), 56, "day", true)
	_check(state.status == "completed" and not state.event.observed, "unobserved interval prevents diary discovery even after focus returns")
	model.configure(source)
	var morning := _residents(400)
	model.try_start(morning, 45, "morning")
	_check(model.snapshot().id == "V23", "morning selects solo yawn when social scenes cannot run")
	state = model.advance(0.5, morning, 45.5, "day")
	_check(state.status == "cancelled", "phase condition ending cancels ongoing morning scene")
	model.configure(source)
	model.try_start(residents, 45, "day")
	var saved := model.save_snapshot(46)
	var restored := Events.new()
	restored.configure(source)
	restored.load_snapshot(JSON.parse_string(JSON.stringify(saved)), 0)
	_check(restored.snapshot().is_empty(), "restart drops active staging instead of offline completion")
	_check(restored.try_start(residents, 50, "day").is_empty(), "restart restores remaining event cooldown")
	_check(not restored.try_start(residents, 800, "day").is_empty(), "restored cooldown eventually expires")
	restored.load_snapshot({"cooldowns": {"C": "broken", "V22": INF}, "attempt_remaining": "broken"}, 0)
	_check(restored.snapshot().is_empty(), "corrupt optional save cannot revive a scene")
	model.configure(source)
	model.try_start(residents, 45, "day")
	state = model.cancel(46, "shutdown")
	_check(state.status == "cancelled" and model.snapshot().is_empty(), "explicit cancellation releases ownership")
	_check(model.cancel(47).is_empty(), "release notification is emitted once")
	_check(residents == original, "all staging leaves movement and economy input untouched")
	print("IDLE LIFE EVENTS: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	print("AGENT_RESULT=" + JSON.stringify({"status": "PASS" if failures == 0 else "FAIL", "checks": checks, "failures": failures}))
	quit(0 if failures == 0 else 1)
