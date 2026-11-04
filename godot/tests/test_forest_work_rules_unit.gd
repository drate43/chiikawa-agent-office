extends SceneTree

# Scene-free unit test for scripts/rules/forest_work_rules.gd.
const Rules := preload("res://scripts/rules/forest_work_rules.gd")

var failures := 0


func _check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
		push_error("FOREST WORK RULES FAIL " + label)


func _initialize() -> void:
	var observed := 0
	for seed in range(1000):
		var kind := Rules.kind(seed)
		_check("seed %d deterministic" % seed, kind == Rules.kind(seed))
		_check("seed %d known kind" % seed, kind in ["gather", "observe"])
		if kind == "observe":
			observed += 1
	_check("about 4 in 10 visits observe (%d / 1000)" % observed, observed >= 330 and observed <= 470)
	for seed in [-1, -2, -12345]:
		_check("negative seed %d gathers" % seed, Rules.kind(seed) == "gather")

	var working := {"task_state": "researching", "action_type": "gathering", "working": true, "moving": false, "controlled": false, "sleeping": false, "unique_action": ""}
	_check("observe at a working bush", Rules.observing("observe", working))
	_check("gather visit never observes", not Rules.observing("gather", working))
	_check("no kind never observes", not Rules.observing("", working))
	for change in [{"task_state": "idle"}, {"task_state": "coding"}, {"action_type": "grass_pull"}, {"action_type": ""}, {"working": false},
			{"moving": true}, {"controlled": true}, {"sleeping": true}, {"unique_action": "usagi_unique_01"}]:
		var state := working.duplicate()
		state.merge(change, true)
		_check("no observing when %s" % [change], not Rules.observing("observe", state))
	_check("empty state does not observe", not Rules.observing("observe", {}))

	var wrote := false
	var peered := false
	var clock := 0.0
	while clock < Rules.CYCLE * 2.0:
		for side in [1.0, -1.0]:
			var pose: Dictionary = Rules.observe_pose(clock, side)
			_check("pose stays small at %f" % clock, pose.position.length() <= 4.5 and absf(pose.rotation) <= 0.07 and pose.pen.length() <= 6.0)
			if not pose.writing and pose.rotation * side > 0.05:
				peered = true
			wrote = wrote or pose.writing
		clock += 1.0 / 60.0
	_check("peers toward the bush", peered)
	_check("looks up to write", wrote)
	_check("starts at rest", Rules.observe_pose(0.0, 1.0).position.length() < 0.01)
	if failures > 0:
		quit(1)
		return
	print("FOREST WORK RULES UNIT PASS")
	quit(0)
