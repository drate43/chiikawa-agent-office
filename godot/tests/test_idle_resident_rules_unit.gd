extends SceneTree

const Rules := preload("res://scripts/rules/idle_resident_rules.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE RESIDENT RULES FAIL: " + message)


func _run() -> void:
	var content: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	_check(content is Dictionary, "idle village content is a dictionary")
	if content is Dictionary:
		_check(content.get("residents", []).size() >= 2, "the first village has at least two residents")
		for resident: Dictionary in content.get("residents", []):
			_check(FileAccess.file_exists(String(resident.get("walk", ""))), "resident walk frames exist")
			_check(resident.get("home", []).size() == 2, "resident home coordinates are a pair")
		_check(not content.get("activities", {}).get("rest", {}).get("approaches", []).is_empty(),
			"rest destinations are defined by the activity route")
		for prop: Dictionary in content.get("props", []):
			_check(content.get("activities", {}).has(prop.get("id", "")) and int(prop.get("cost", 0)) > 0,
				"each purchasable prop has an activity and positive cost")
		for activity: Dictionary in content.get("activities", {}).values():
			if activity.has("scene_id"):
				_check(content.get("scenes", {}).has(activity.scene_id), "activity scene has an album definition")

	var residents: Array[Dictionary] = [
		{"id": "a", "phase": "wait_partner", "action": "friend"},
		{"id": "b", "phase": "wait_partner", "action": "friend"},
		{"id": "c", "phase": "travel", "action": "friend"},
	]
	_check(Rules.partner_index(residents, 0, "friend", true) == 1, "a resident finds a waiting friend")
	var three_residents: Array[Dictionary] = [
		{"phase": "act", "action": "work"},
		{"phase": "travel", "action": "eat"},
		{"phase": "dwell", "action": "rest"},
	]
	_check(Rules.available_partner_index(three_residents, 0, content.activities) == 2,
		"a third resident can join when the nearer candidate is busy")
	three_residents[1] = {"phase": "act", "action": "friend"}
	_check(Rules.available_partner_index(three_residents, 0, content.activities) == 2,
		"a resident already in a pair is skipped")
	_check(Rules.can_start_pair(residents[0], residents[1], 96.0), "nearby matched residents can greet")
	_check(not Rules.can_start_pair(residents[0], residents[1], 140.0), "distant residents cannot create a shared scene")
	_check(not Rules.can_start_pair(residents[0], residents[2], 96.0), "a traveling resident cannot complete a shared scene")
	var state := {"id": "a", "visits": 3, "recent": ["work"], "last_work_time": 99.0}
	var definition := {"preference": "rest"}
	_check(Rules.choose_action(state, definition, ["work", "rest"], 3, 100.0, 65.0) == "rest",
		"a recent work completion pauses another resource trip")
	state.recent = ["rest"]
	_check(Rules.choose_action(state, definition, ["rest", "home"], 3, 100.0, 65.0) == "home",
		"recent destinations lose priority despite character preference")
	print("IDLE RESIDENT RULES: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
