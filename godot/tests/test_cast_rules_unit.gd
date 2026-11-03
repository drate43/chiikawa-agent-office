extends SceneTree

# Scene-free unit tests for the decisions split out of cast_director.gd: rules/home_spot_rules.gd (walk_home
# spot choice) and the greeting conditions in rules/reward_greeting_rules.gd.
const HomeRules := preload("res://scripts/rules/home_spot_rules.gd")
const GreetRules := preload("res://scripts/rules/reward_greeting_rules.gd")
var failures := 0


func _eq(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		failures += 1
		push_error("CAST RULES FAIL %s: got %s want %s" % [label, str(got), str(want)])


func _initialize() -> void:
	var homes := [Vector2(100, 500), Vector2(300, 500), Vector2(500, 500)]
	var lift := HomeRules.LIFT
	_eq("own door when free", HomeRules.pick(homes, 1, []), homes[1] + lift)
	_eq("index wraps to a door", HomeRules.pick(homes, 4, []), homes[1] + lift)
	_eq("next free door", HomeRules.pick(homes, 1, [homes[1] + lift]), homes[2] + lift)
	_eq("door order wraps", HomeRules.pick(homes, 2, [homes[2] + lift]), homes[0] + lift)
	var doors: Array = homes.map(func(home: Vector2) -> Vector2: return home + lift)
	_eq("beside a door when all doors taken", HomeRules.pick(homes, 0, doors), homes[0] + lift + HomeRules.OVERFLOW[0])
	var beside: Array = doors + doors.map(func(door: Vector2) -> Vector2: return door + HomeRules.OVERFLOW[0])
	_eq("above a door after beside", HomeRules.pick(homes, 0, beside), homes[0] + lift + HomeRules.OVERFLOW[1])
	var everything: Array = beside + doors.map(func(door: Vector2) -> Vector2: return door + HomeRules.OVERFLOW[1])
	_eq("own door when every spot is taken", HomeRules.pick(homes, 2, everything), homes[2] + lift)
	_eq("near but spaced spot is free", HomeRules.pick(homes, 0, [homes[0] + lift + Vector2(HomeRules.SPACING, 0)]), homes[0] + lift)
	var spot := Vector2(10, 10)
	_eq("taken while walking to it", HomeRules.spot_taken(spot, PackedVector2Array([Vector2.ZERO, spot]), Vector2(900, 900)), true)
	_eq("taken while standing at it", HomeRules.spot_taken(spot, PackedVector2Array(), spot + Vector2(HomeRules.SPACING - 1.0, 0)), true)
	_eq("free once walked away", HomeRules.spot_taken(spot, PackedVector2Array([spot, Vector2(500, 0)]), Vector2(500, 0)), false)
	_eq("free at exactly SPACING", HomeRules.spot_taken(spot, PackedVector2Array(), spot + Vector2(HomeRules.SPACING, 0)), false)
	# Greeting candidates and the wave trigger.
	_eq("stroller roams", GreetRules.candidate_kind(true, false, false, false, false), "roam")
	_eq("reacting stroller skipped", GreetRules.candidate_kind(true, true, false, false, false), "")
	_eq("long-rest sleeper naps", GreetRules.candidate_kind(false, false, true, true, false), "nap")
	_eq("sleeper still walking skipped", GreetRules.candidate_kind(false, false, true, true, true), "")
	_eq("short sleep skipped", GreetRules.candidate_kind(false, false, true, false, false), "")
	_eq("roaming sleeper with long rest naps", GreetRules.candidate_kind(true, false, true, true, false), "nap")
	_eq("busy actor skipped", GreetRules.candidate_kind(false, false, false, false, true), "")
	_eq("wave when recipient arrives", GreetRules.should_wave(5.0, true, GreetRules.WAVE_DISTANCE - 1.0), true)
	_eq("hidden recipient keeps waiting", GreetRules.should_wave(5.0, false, 0.0), false)
	_eq("far recipient keeps waiting", GreetRules.should_wave(5.0, true, GreetRules.WAVE_DISTANCE), false)
	_eq("wave when wait runs out", GreetRules.should_wave(0.0, false, 9999.0), true)
	if failures > 0:
		quit(1)
		return
	print("CAST RULES PASS")
	quit(0)
