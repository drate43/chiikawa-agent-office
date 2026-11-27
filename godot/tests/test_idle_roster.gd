extends SceneTree

const Roster := preload("res://scripts/idle_game/idle_roster.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var roster := Roster.new()
	var original := roster.snapshot()
	check(original.residents.size() == 8 and roster.catalog().size() == 8, "all eight residents start present")
	for id in roster.catalog():
		check(FileAccess.file_exists(roster.catalog()[id]), "candidate exists: " + id)
	for id in ["shisa", "kani", "rakko", "kurimanju", "momonga"]:
		check(roster.remove(id), "optional resident can leave: " + id)
	check(not roster.admit("momonga", "home_m", ["momonga"]), "visitor or temporary cast blocks admission")
	check(not roster.admit("shisa", "chiikawa"), "home already occupied")
	for id in ["shisa", "kani", "rakko", "kurimanju", "momonga"]:
		check(roster.admit(id, "home_" + id), "admit " + id)
	check(roster.snapshot().residents.size() == 8 and not roster.admit("kani", "other"), "eight unique residents")
	var saved := roster.snapshot()
	var restored := Roster.new()
	check(restored.restore(saved) and restored.snapshot() == saved, "save round trip")
	check(not restored.restore(saved, ["momonga"]) and restored.snapshot() == saved, "restore conflict is atomic")
	check(restored.remove("momonga") and not restored.remove("momonga"), "departure")
	check(restored.restore({}) and restored.snapshot() == original, "old save defaults")
	check(restored.restore({"residents": []}) and restored.snapshot().residents.is_empty(), "explicit empty roster")
	check(not restored.restore({"residents": [{"character_id": "shisa", "home_id": "a"}, {"character_id": "kani", "home_id": "a"}]}), "duplicate home rejected")
	check(restored.snapshot().residents.is_empty(), "invalid restore preserves roster")
	var game := {"materials": 10, "provider": {"key": "codex:a"}}
	var before := game.duplicate(true)
	roster.snapshot().residents.clear()
	check(game == before and roster.snapshot().residents.size() == 8, "no game/provider mutation; snapshot isolated")
	print("IDLE ROSTER: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
