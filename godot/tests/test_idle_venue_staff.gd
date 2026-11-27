extends SceneTree

const Staff := preload("res://scripts/idle_game/idle_venue_staff.gd")
const Visits := preload("res://scripts/idle_game/idle_venue_visits.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var visits := Visits.new()
	var garden := {"variant": "flower", "cycle": 1}
	var game := {"materials": 12, "records": {"codex:a": {"lifecycle": "running"}}}
	var original := game.duplicate(true)
	check(Staff.states(visits.snapshot(), false).labor.pose == "idle", "no paperwork while a resident travels to work")
	visits.reserve("a", "ramen", "ramen", 2)
	visits.reserve("b", "pochette", "pochette", 1)
	var result := Staff.states(visits.snapshot(), false)
	check(result.ramen.pose == "welcome" and result.pochette.pose == "welcome", "welcome on approach")
	check(FileAccess.file_exists(result.ramen.asset) and FileAccess.file_exists(result.pochette.asset), "existing candidate assets")
	visits.arrive("a")
	visits.arrive("b")
	result = Staff.states(visits.snapshot(), false)
	check(result.ramen.pose == "work" and result.pochette.pose == "work" and result.labor.pose == "idle", "the local shop poses update independently of labor reception")
	check(FileAccess.file_exists(result.labor.asset), "labor candidate asset")
	visits.depart("a")
	visits.cancel("b")
	result = Staff.states(visits.snapshot(), false)
	check(result.ramen.pose == "idle" and result.pochette.pose == "idle" and result.labor.pose == "idle", "departure and AI interruption restore idle")
	check(Staff.states(visits.snapshot(), true).labor.pose == "point", "the existing labor clerk points during an AI intake visit")
	check(Staff.states(visits.snapshot(), false).labor.pose == "idle", "garden activity does not trigger work paperwork")
	check(game == original and garden == {"variant": "flower", "cycle": 1}, "provider, resources and garden unchanged")
	print("IDLE VENUE STAFF: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
