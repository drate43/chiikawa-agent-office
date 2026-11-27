extends SceneTree

const Rules := preload("res://scripts/rules/idle_resident_rules.gd")
var checks: Array[Dictionary] = []

func _check(ok: bool, message: String) -> void:
	checks.append({"ok": ok, "message": message})
	if not ok: push_error("FIELD CHOICE FAIL: " + message)

func _initialize() -> void:
	var candidates: Array[String] = ["work", "rest", "eat", "home", "field_roam"]
	var counts := {}
	for preference in ["rest", "eat", "work"]:
		var selected := 0
		var repeated := 0
		for visits in 64:
			var state := {"id": "choice-probe", "visits": visits, "recent": ["work", "rest"],
				"last_meal_at": 100.0, "last_rest_at": 100.0, "last_work_time": 100.0}
			var resident := {"preference": preference}
			if Rules.choose_action(state, resident, candidates, 0, 100.0, 60.0) == "field_roam": selected += 1
			state.recent = ["work", "rest", "field_roam"]
			if Rules.choose_action(state, resident, candidates, 0, 100.0, 60.0) == "field_roam": repeated += 1
		counts[preference] = {"selected": selected, "repeated": repeated}
		_check(selected > 0, preference + " can choose exploration with zero materials after ordinary life")
		_check(selected < 64, preference + " still chooses other life actions in the same sample")
		_check(repeated < selected, preference + " avoids repeating the recent free-life action")
	_check(counts.rest.selected > counts.work.selected, "existing rest and work preferences produce different decisions under identical histories")
	var routine := {"recent": ["work", "rest", "eat"]}
	_check(Rules.field_roam_interest(routine, {"preference": "rest"}) > Rules.field_roam_interest({"recent": []}, {"preference": "rest"}), "completed everyday activities build interest in surroundings")
	_check(Rules.field_roam_interest({"recent": ["work", "work", "work"]}, {}) == Rules.field_roam_interest({"recent": ["work"]}, {}), "duplicate history entries cannot multiply curiosity")
	var failures := checks.filter(func(row): return not row.ok)
	print("FIELD CHOICE COUNTS ", counts)
	print("IDLE FIELD CHOICE RULES: %s (%d/%d)" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size()])
	quit(0 if failures.is_empty() else 1)
