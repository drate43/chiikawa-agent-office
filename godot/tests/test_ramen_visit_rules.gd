extends SceneTree

# Scene-free unit tests for scripts/rules/ramen_visit_rules.gd.
const Rules := preload("res://scripts/rules/ramen_visit_rules.gd")
var failures := 0


func _eq(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		failures += 1
		push_error("RAMEN RULES FAIL %s: got %s want %s" % [label, str(got), str(want)])


func _initialize() -> void:
	_eq("room below cap", Rules.has_room(2, 8), true)
	_eq("cap 3", Rules.has_room(3, 8), false)
	_eq("seats bound the cap", Rules.has_room(1, 1), false)
	_eq("depart ok", Rules.should_depart(Rules.DEPART_GAP_SECONDS, INF, 0.0), true)
	_eq("depart gap", Rules.should_depart(Rules.DEPART_GAP_SECONDS - 0.1, INF, 0.0), false)
	_eq("actor cooldown", Rules.should_depart(INF, Rules.ACTOR_COOLDOWN_SECONDS - 0.1, 0.0), false)
	_eq("chance miss", Rules.should_depart(INF, INF, Rules.CHANCE), false)
	_eq("seat first free", Rules.pick_seat([0, 1], 3, 0.0), 2)
	_eq("seat skips taken", Rules.pick_seat([1], 3, 0.99), 2)
	_eq("seat full", Rules.pick_seat([0, 1, 2], 3, 0.5), -1)
	_eq("guest never visited first", Rules.pick_guest([{"index": 4, "last_visit_s": 10.0}, {"index": 2, "last_visit_s": -INF}]), 2)
	_eq("guest least recent", Rules.pick_guest([{"index": 4, "last_visit_s": 10.0}, {"index": 2, "last_visit_s": 50.0}]), 4)
	_eq("guest none", Rules.pick_guest([]), -1)
	_eq("stay min", Rules.stay_seconds(0.0), 20.0)
	_eq("stay max", Rules.stay_seconds(1.0), 40.0)
	if failures > 0:
		quit(1)
		return
	print("RAMEN VISIT RULES PASS")
	quit(0)
