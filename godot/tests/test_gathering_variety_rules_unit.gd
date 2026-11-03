extends SceneTree

# Scene-free unit test for scripts/rules/gathering_variety_rules.gd.
const Rules := preload("res://scripts/rules/gathering_variety_rules.gd")

var failures := 0


func _check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
		push_error("GATHERING VARIETY RULES FAIL " + label)


func _initialize() -> void:
	var counts := {"look": 0, "admire": 0, "glance": 0, "basket": 0}
	var planned := 0
	for seed in range(1000):
		var visit := Rules.plan(seed)
		_check("seed %d deterministic" % seed, visit == Rules.plan(seed))
		if visit.is_empty():
			continue
		planned += 1
		counts[visit.kind] += 1
		var seconds: Array = Rules.SECONDS[visit.kind]
		var start: Array = Rules.START[visit.kind]
		_check("seed %d length in range (%f)" % [seed, visit.seconds], visit.seconds >= seconds[0] and visit.seconds <= seconds[1] and visit.seconds <= 1.5)
		_check("seed %d start in range (%f)" % [seed, visit.start], visit.start >= start[0] and visit.start <= start[1])
		# One gesture per visit: a single window, nothing playing before or after it.
		var playing_frames := 0
		var clock := 0.0
		while clock < 30.0:
			if not Rules.playing(visit, clock, true).is_empty():
				playing_frames += 1
			clock += 1.0 / 60.0
		_check("seed %d plays one window" % seed, absf(playing_frames / 60.0 - visit.seconds) < 0.05)
		_check("seed %d silent after its window" % seed, Rules.playing(visit, visit.start + visit.seconds + 0.01, true).is_empty())
	_check("about a quarter of visits gesture (%d / 1000)" % planned, planned >= 200 and planned <= 330)
	_check("every gesture occurs (%s)" % [counts], counts.values().min() > 0)
	_check("basket is the rarest (%s)" % [counts], counts.basket < counts.look and counts.basket < counts.admire and counts.basket < counts.glance)
	_check("legacy seed never gestures", Rules.plan(-1).is_empty())

	var glance := {"kind": "glance", "start": 2.0, "seconds": 1.0}
	_check("glance with a partner", Rules.playing(glance, 2.5, true).kind == "glance")
	_check("glance alone becomes a look", Rules.playing(glance, 2.5, false).kind == "look")
	_check("t runs 0-1", is_equal_approx(Rules.playing(glance, 2.5, true).t, 0.5))

	var gathering := {"task_state": "researching", "action_type": "gathering", "working": true, "moving": false, "controlled": false, "sleeping": false, "unique_action": ""}
	_check("standing at a working bush allows", Rules.allowed(gathering))
	for change in [{"task_state": "idle"}, {"task_state": "coding"}, {"action_type": "grass_pull"}, {"action_type": ""}, {"working": false},
			{"moving": true}, {"controlled": true}, {"sleeping": true}, {"unique_action": "usagi_unique_01"}]:
		var state := gathering.duplicate()
		state.merge(change, true)
		_check("not allowed when %s" % [change], not Rules.allowed(state))
	_check("empty state is not allowed", not Rules.allowed({}))

	for kind in ["look", "admire", "basket", "glance"]:
		_check("%s starts and ends at rest" % kind, Rules.pose(kind, 0.0).position.length() < 0.01 and Rules.pose(kind, 1.0).position.length() < 0.01)
		for step in range(11):
			var at: Dictionary = Rules.pose(kind, step / 10.0)
			_check("%s stays small" % kind, at.position.length() <= 6.0 and absf(at.rotation) <= 0.05 and at.lift <= 8.0)
	_check("admire hops once", Rules.pose("admire", 0.725).position.y < -5.0 and Rules.pose("admire", 0.3).position.y == 0.0)
	_check("basket lifts", Rules.pose("basket", 0.5).lift > 7.0)
	if failures > 0:
		quit(1)
		return
	print("GATHERING VARIETY RULES UNIT PASS")
	quit(0)
