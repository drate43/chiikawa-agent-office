extends SceneTree

# Scene-free unit test for scripts/rules/rest_variety_rules.gd.
const Rules := preload("res://scripts/rules/rest_variety_rules.gd")
const BehaviorController := preload("res://scripts/behavior_controller.gd")

var failures := 0


func _check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
		push_error("REST VARIETY RULES FAIL " + label)


func _initialize() -> void:
	var counts := {"yawn": 0, "sky": 0, "snack": 0, "hum": 0}
	var planned := 0
	for seed in range(1000):
		var visit := Rules.plan(seed)
		_check("seed %d deterministic" % seed, visit == Rules.plan(seed))
		if visit.is_empty():
			continue
		planned += 1
		counts[visit.kind] += 1
		var seconds: Array = Rules.SECONDS[visit.kind]
		_check("seed %d length in range (%f)" % [seed, visit.seconds], visit.seconds >= seconds[0] and visit.seconds <= seconds[1] and visit.seconds <= 2.0)
		_check("seed %d start in range (%f)" % [seed, visit.start], visit.start >= Rules.START[0] and visit.start <= Rules.START[1])
		# Ends before the controller's in-place sleep, so the sleep timer and pose are never overridden.
		_check("seed %d ends before sleep" % seed, visit.start + visit.seconds < BehaviorController.REST_SLEEP_SECONDS)
		# One gesture per visit: a single window, nothing before or after it.
		var playing_frames := 0
		var clock := 0.0
		while clock < 60.0:
			if not Rules.playing(visit, clock, true, true).is_empty():
				playing_frames += 1
			clock += 1.0 / 60.0
		_check("seed %d plays one window" % seed, absf(playing_frames / 60.0 - visit.seconds) < 0.05)
		_check("seed %d silent after its window" % seed, Rules.playing(visit, visit.start + visit.seconds + 0.01, true, true).is_empty())
	_check("about half of visits gesture (%d / 1000)" % planned, planned >= 420 and planned <= 580)
	_check("every gesture occurs (%s)" % [counts], counts.values().min() > 0)
	_check("legacy seed never gestures", Rules.plan(-1).is_empty())

	var hum := {"kind": "hum", "start": 2.0, "seconds": 1.6}
	_check("hum with a partner", Rules.playing(hum, 2.5, true, true).kind == "hum")
	_check("hum alone becomes a sky look", Rules.playing(hum, 2.5, false, true).kind == "sky")
	var snack := {"kind": "snack", "start": 2.0, "seconds": 1.6}
	_check("snack with an eating clip", Rules.playing(snack, 2.5, false, true).kind == "snack")
	_check("snack without an eating clip becomes a yawn", Rules.playing(snack, 2.5, false, false).kind == "yawn")
	_check("t runs 0-1", is_equal_approx(Rules.playing(hum, 2.8, true, true).t, 0.5))
	_check("hummer sings first, partner answers second", Rules.mark("hum", 0.2) == "note" and Rules.mark("hum", 0.7) == "" \
		and Rules.mark("hum_reply", 0.2) == "" and Rules.mark("hum_reply", 0.7) == "note")
	_check("yawn and sky have visible cues", Rules.mark("yawn", 0.3) == "yawn" and Rules.mark("sky", 0.3) == "sky")
	for kind in ["snack", ""]:
		_check("%s draws no marker" % kind, Rules.mark(kind, 0.3) == "")

	var resting := {"activity": "idle", "task_state": "idle", "action_type": "resting", "point_kind": "RestSpot", "working": true, "food_visible": false,
		"moving": false, "controlled": false, "sleeping": false, "unique_action": "", "reacting": false, "staged": false}
	_check("sitting at a working rest spot allows", Rules.allowed(resting))
	# Real activity arriving (any non-idle activity, or the controller's stop_work) cuts a gesture on the same frame.
	for activity in ["coding", "researching", "planning", "reviewing", "testing", "debugging", "waiting_approval", "completed", "unknown", "failed", ""]:
		var state := resting.duplicate()
		state.activity = activity
		_check("not allowed when activity is %s" % activity, not Rules.allowed(state))
	for task_state in ["coding", "researching", "waiting_approval", "unknown", "completed"]:
		var state := resting.duplicate()
		state.task_state = task_state
		_check("not allowed when task_state is %s" % task_state, not Rules.allowed(state))
	for change in [{"action_type": "eating"}, {"action_type": "sleeping"}, {"action_type": "gathering"}, {"action_type": ""}, {"point_kind": "GatheringBush"},
			{"working": false}, {"food_visible": true}, {"moving": true}, {"controlled": true}, {"sleeping": true},
			{"unique_action": "waking_up"}, {"reacting": true}, {"staged": true}]:
		var state := resting.duplicate()
		state.merge(change, true)
		_check("not allowed when %s" % [change], not Rules.allowed(state))
	_check("empty state is not allowed", not Rules.allowed({}))

	for kind in ["yawn", "sky", "snack", "hum", "hum_reply"]:
		_check("%s starts and ends at rest" % kind, Rules.pose(kind, 0.0).position.length() < 0.01 and Rules.pose(kind, 1.0).position.length() < 0.01 \
			and Rules.pose(kind, 1.0).stretch.is_equal_approx(Vector2.ONE))
		for step in range(11):
			var at: Dictionary = Rules.pose(kind, step / 10.0)
			_check("%s stays near rest spot" % kind, at.position.length() <= 4.1 and absf(at.rotation) <= 0.1 and absf(at.stretch.y - 1.0) <= 0.141 and absf(at.stretch.x - 1.0) <= 0.071)
	_check("yawn stretches visibly", Rules.pose("yawn", 0.5).stretch.y > 1.13)
	if failures > 0:
		quit(1)
		return
	print("REST VARIETY RULES UNIT PASS")
	quit(0)
