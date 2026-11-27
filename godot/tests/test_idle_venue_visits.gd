extends SceneTree

const Visits := preload("res://scripts/idle_game/idle_venue_visits.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var visits := Visits.new()
	check(visits.reserve("a", "ramen", "ramen", 2) == 0, "first seat")
	check(visits.reserve("b", "ramen", "ramen", 2) == 1, "second distinct seat")
	check(visits.reserve("c", "ramen", "ramen", 2) == -1, "full venue")
	check(visits.reserve("a", "pochette", "pochette", 1) == -1, "resident cannot reserve twice")
	check(not visits.depart("a") and visits.arrive("a") and not visits.arrive("a"), "arrival transition")
	var view := visits.snapshot()
	check(view.a.phase == "staying" and view.b.phase == "approaching", "panel sees current phase")
	view.a.phase = "bad"
	check(visits.snapshot().a.phase == "staying", "snapshot is isolated")
	check(visits.depart("a") and visits.snapshot().a.phase == "departing", "departure transition")
	check(visits.reserve("c", "ramen", "ramen", 2) == -1, "seat held until exit")
	check(visits.finish("a") and visits.reserve("c", "ramen", "ramen", 2) == 0, "seat released at exit")
	check(visits.cancel("b") and visits.reserve("d", "ramen", "ramen", 2) == 1, "AI interruption releases seat")
	check(visits.reserve("e", "pochette", "pochette", 1) == 0 and visits.arrive("e") and visits.cancel("e"), "shop interrupted during stay")
	check(visits.reserve("f", "home", "home:f", 1) == 0 and visits.reserve("g", "home", "home:g", 1) == 0, "different homes have independent seats")
	check(visits.arrive("f") and visits.depart("f") and visits.cancel("f"), "interrupt departure")
	visits.reset()
	check(visits.snapshot().is_empty() and visits.reserve("f", "home", "home:f", 1) == 0, "restart clears all reservations")
	check(visits.reserve("x", "invalid", "bad", 1) == -1 and not visits.finish("f"), "invalid venue and out-of-order finish rejected")
	print("IDLE VENUE VISITS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
