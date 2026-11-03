extends SceneTree

# Scene-free unit test for scripts/rules/route_variety_rules.gd.
const Rules := preload("res://scripts/rules/route_variety_rules.gd")

var failures := 0


func _check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
		push_error("ROUTE VARIETY RULES FAIL " + label)


func _initialize() -> void:
	var bounds := Rect2(100, 100, 200, 100)
	_check("forest inside skips", Rules.inside_zone_skip("forest", bounds, Vector2(150, 150)))
	_check("battle inside skips", Rules.inside_zone_skip("battle", bounds, Vector2(150, 150)))
	_check("meadow inside skips", Rules.inside_zone_skip("meadow", bounds, Vector2(150, 150)))
	_check("outside the zone uses the graph", not Rules.inside_zone_skip("forest", bounds, Vector2(50, 150)))
	_check("other zones always use the graph", not Rules.inside_zone_skip("central", bounds, Vector2(150, 150)))

	var short := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	var near := PackedVector2Array([Vector2(0, 0), Vector2(5, 5), Vector2(10, 0)])
	var far := PackedVector2Array([Vector2(0, 0), Vector2(5, 50), Vector2(10, 0)])
	var candidates := [{"cost": 12.0, "route": near}, {"cost": 10.0, "route": short}, {"cost": 30.0, "route": far}, {"cost": 10.0, "route": short}]
	var seen := {}
	for seed in range(20):
		var route := Rules.pick_route(candidates, 10.0, 1.3, seed)
		seen[route] = true
		_check("seed %d is deterministic" % seed, route == Rules.pick_route(candidates, 10.0, 1.3, seed))
	_check("only near-best routes are picked (saw %d)" % seen.size(), seen.size() == 2 and seen.has(short) and seen.has(near) and not seen.has(far))
	_check("seed 0 is the cheapest", Rules.pick_route(candidates, 10.0, 1.3, 0) == short)
	_check("negative seeds stay in range", not Rules.pick_route(candidates, 10.0, 1.3, -7).is_empty())
	_check("ratio 1 keeps only the best", Rules.pick_route(candidates, 10.0, 1.0, 1) == short)
	_check("no candidates gives no route", Rules.pick_route([], 10.0, 1.3, 3).is_empty())
	if failures > 0:
		quit(1)
		return
	print("ROUTE VARIETY RULES UNIT PASS")
	quit(0)
