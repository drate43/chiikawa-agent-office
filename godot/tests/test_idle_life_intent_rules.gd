extends SceneTree

const Rules := preload("res://scripts/rules/idle_life_intent_rules.gd")
const OUTDOOR_TRAVEL := [
	"rest", "explore_walk", "east_walk", "event_walk", "river_lookout", "southeast_rest", "meadow_rest",
]
const OUTDOOR_VISITS := ["forest_observe", "bookshop_visit", "exam_study"]
const INDOOR_VISITS := ["eat", "pochette_visit", "ramen_help"]
const EXCLUDED := ["", "unknown_activity", "work", "friend", "shared_shade", "shared_meal", "live"]

var failures := 0
var checks := 0


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE LIFE INTENT RULES FAIL: " + message)


func _initialize() -> void:
	for action: String in OUTDOOR_TRAVEL:
		_check(Rules.capture(action, "travel") == action, action + " remembers the interrupted trip")
		_check(Rules.capture(action, "act").is_empty(), action + " does not remember an arrived activity")

	for action: String in INDOOR_VISITS + OUTDOOR_VISITS:
		for phase in ["travel", "act"]:
			_check(Rules.capture(action, phase) == action, "%s remembers an interrupted %s" % [action, phase])

	for action: String in OUTDOOR_TRAVEL + INDOOR_VISITS + OUTDOOR_VISITS:
		for phase in ["dwell", "pair_travel", "pair_act", "live_act", "recover", ""]:
			_check(Rules.capture(action, phase).is_empty(), "%s does not resume from %s" % [action, phase])
		for period in ["morning", "day", "evening"]:
			_check(Rules.may_resume(action, period, false), "%s resumes during clear %s" % [action, period])
			_check(Rules.may_resume(action, period, true) == (action in INDOOR_VISITS),
				"%s resumes during rainy %s only if indoors" % [action, period])
		for raining in [false, true]:
			_check(not Rules.may_resume(action, "night", raining), action + " waits for daytime")

	_check(Rules.capture("home", "travel") == "home", "the existing trip home stays resumable")
	for phase in ["act", "dwell", "pair_travel", "pair_act", "live_act", "recover", ""]:
		_check(Rules.capture("home", phase).is_empty(), "only the trip home is remembered")
	for period in ["morning", "day", "evening", "night"]:
		for raining in [false, true]:
			_check(Rules.may_resume("home", period, raining), "a resident may continue home at any hour in any weather")

	for action: String in EXCLUDED:
		_check(Rules.capture(action, "travel").is_empty() and Rules.capture(action, "act").is_empty(),
			"unsupported actions are never remembered: " + action)
		_check(not Rules.may_resume(action, "day", false), "unsupported actions never resume: " + action)

	print("IDLE LIFE INTENT RULES: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
