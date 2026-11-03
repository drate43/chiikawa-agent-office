extends SceneTree

# Scene-free unit test for scripts/rules/stroll_variety_rules.gd.
const Rules := preload("res://scripts/rules/stroll_variety_rules.gd")

var failures := 0


func _check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
		push_error("STROLL VARIETY RULES FAIL " + label)


func _initialize() -> void:
	var activity_zones := {"coding": "meadow", "waiting_approval": "central", "completed": "central", "idle": "rest", "unknown": "rest"}
	var zone_info := {"meadow": {"bounds": Rect2(0, 0, 100, 100)}, "central": {"bounds": Rect2(300, 0, 100, 100)}, "rest": {"bounds": Rect2(0, 300, 100, 100)}, "east_trail": {"bounds": Rect2(300, 300, 100, 100)}}
	var states := Rules.state_zones(activity_zones)
	_check("state zones are work and approval zones (%s)" % [states], states.size() == 2 and states.has("meadow") and states.has("central"))
	_check("idle zone is a stroll destination", Rules.stroll_point_ok(Vector2(50, 350), zone_info, activity_zones))
	_check("zone without a state is a stroll destination", Rules.stroll_point_ok(Vector2(350, 350), zone_info, activity_zones))
	_check("lane between zones is a stroll destination", Rules.stroll_point_ok(Vector2(200, 200), zone_info, activity_zones))
	_check("work zone is refused", not Rules.stroll_point_ok(Vector2(50, 50), zone_info, activity_zones))
	_check("approval plaza is refused", not Rules.stroll_point_ok(Vector2(350, 50), zone_info, activity_zones))
	_check("work zone margin is refused", not Rules.stroll_point_ok(Vector2(120, 50), zone_info, activity_zones))

	var route := PackedVector2Array([Vector2(100, 0), Vector2(200, 0), Vector2(200, 100)])
	var lanes := {}
	for seed in range(40):
		var offsets := Rules.lane_offsets(route, Vector2.ZERO, seed)
		_check("seed %d deterministic" % seed, offsets == Rules.lane_offsets(route, Vector2.ZERO, seed))
		_check("seed %d keeps the destination" % seed, offsets[2] == Vector2.ZERO)
		_check("seed %d stays within 10 px" % seed, offsets[0].length() <= Rules.LANE_OFFSET + 0.001 and offsets[1].length() <= Rules.LANE_OFFSET + 0.001)
		_check("seed %d is sideways to the leg" % seed, absf(offsets[0].dot(Vector2.RIGHT)) < 0.001)
		lanes[snappedf(offsets[0].y, 1.0)] = true
	_check("lane offsets vary (%d values)" % lanes.size(), lanes.size() >= 8)
	_check("legacy seed gives no offsets", Rules.lane_offsets(route, Vector2.ZERO, -1) == PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]))

	_check("moving into a zone crosses its edge", Rules.crosses_zone_edge(Vector2(105, 50), Vector2(95, 50), zone_info))
	_check("moving within a zone does not", not Rules.crosses_zone_edge(Vector2(50, 50), Vector2(60, 50), zone_info))
	_check("moving along a lane does not", not Rules.crosses_zone_edge(Vector2(200, 200), Vector2(210, 200), zone_info))

	var long_route := PackedVector2Array()
	for step in range(1, 41):
		long_route.append(Vector2(step * 30.0, 0)) # 1200 px in 30 px legs, like the dense road graph
	var short_route := PackedVector2Array([Vector2(300, 0), Vector2(600, 0)])
	var looks := 0
	for seed in range(400):
		_check("short stroll never stops", Rules.look_pause(short_route, Vector2.ZERO, seed).is_empty())
		var look := Rules.look_pause(long_route, Vector2.ZERO, seed)
		_check("seed %d look deterministic" % seed, look == Rules.look_pause(long_route, Vector2.ZERO, seed))
		if look.is_empty():
			continue
		looks += 1
		_check("stop is mid-walk (index %d)" % look.index, look.index >= 10 and look.index <= 26 and look.index < long_route.size() - 1)
		_check("stop lasts 0.8-1.5 s (%f)" % look.seconds, look.seconds >= 0.8 and look.seconds <= 1.5)
	_check("long strolls stop now and then (%d / 400)" % looks, looks > 80 and looks < 160)
	_check("legacy seed never stops", Rules.look_pause(long_route, Vector2.ZERO, -1).is_empty())
	if failures > 0:
		quit(1)
		return
	print("STROLL VARIETY RULES UNIT PASS")
	quit(0)
