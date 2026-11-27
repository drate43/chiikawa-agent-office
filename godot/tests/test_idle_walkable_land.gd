extends SceneTree

const Land := preload("res://scripts/idle_game/idle_walkable_land.gd")
const Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
var checks: Array[Dictionary] = []


func _check(ok: bool, message: String) -> void:
	checks.append({"ok": ok, "message": message})
	if not ok:
		push_error("WALKABLE LAND FAIL: " + message)


func _initialize() -> void:
	var cases := [
		[Vector2(618, 430), Vector2(1000, 640), "base", true, "town grass chord"],
		[Vector2(1305, 298), Vector2(1600, 495), "base", false, "east disabled in base"],
		[Vector2(1305, 298), Vector2(1600, 495), "east", true, "east trail grass connection"],
		[Vector2(1600, 495), Vector2(2000, 700), "full", true, "east to meadow overlapping land"],
		[Vector2(2000, 700), Vector2(2500, 800), "full", true, "meadow to dry riverside"],
		[Vector2(2500, 800), Vector2(2300, 1245), "full", true, "river clearing to residential clearing"],
		[Vector2(2500, 700), Vector2(3050, 920), "full", true, "eastern everyday loop"],
		[Vector2(3050, 920), Vector2(2880, 1240), "full", true, "southeast rest access"],
		[Vector2(618, 890), Vector2(760, 1370), "full", true, "south meadow diagonal"],
		[Vector2(760, 1370), Vector2(2200, 1150), "full", true, "south dry bank connection"],
		[Vector2(1600, 495), Vector2(2000, 700), "east", false, "full-only land stays unavailable in east"],
		[Vector2(2000, 700), Vector2(2100, 250), "full", false, "forest retains designated approach"],
		[Vector2(2000, 420), Vector2(2500, 250), "full", false, "battlefield cannot become everyday shortcut"],
		[Vector2(1500, 400), Vector2(1500, 1200), "full", false, "safe endpoints do not bridge unsurveyed gap"],
		[Vector2(1000, 640), Vector2(1420, 640), "base", false, "no diagonal bypass of narrow passage"],
		[Vector2(400, 400), Vector2(400, 400), "base", true, "stationary position on dry land"],
		[Vector2(7, 400), Vector2(100, 400), "base", false, "foot radius stays inside map"],
		[Vector2(100, 810), Vector2(200, 810), "base", false, "edge tangent lacks foot clearance"],
		[Vector2(400, 400), Vector2(500, 500), "unknown", false, "unknown mode fails closed"],
	]
	for row: Array in cases:
		var first: Vector2 = Layout.point(row[0]) if row[2] == "full" else row[0]
		var last: Vector2 = Layout.point(row[1]) if row[2] == "full" else row[1]
		_check(Land.allows_segment(first, last, row[2], 8.0) == row[3], row[4])
		_check(Land.allows_segment(last, first, row[2], 8.0) == row[3], row[4] + " reversed")
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	for name: String in content.paths.narrow_passage:
		var coordinates: Array = content.paths.narrow_passage[name]
		var point := Vector2(coordinates[0], coordinates[1])
		_check(Land.PROTECTED_PASSAGE.has_point(point), "passage envelope includes source " + name)
		_check(not Land.allows_segment(point, point + Vector2(20, 0), "full", 8.0), "shortcut cannot erase " + name)
	_check(not Land.allows_segment(Vector2.INF, Vector2.ZERO, "full", 8.0), "nonfinite endpoint rejected")
	_check(not Land.allows_segment(Vector2(400, 400), Vector2(500, 500), "full", -1.0), "negative radius rejected")
	_check(not Land.allows_segment(Vector2(400, 400), Vector2(500, 500), "full", INF), "nonfinite radius rejected")
	_check(not Land.allows_segment(Vector2(400, 400), Vector2(500, 500), "base", 1000.0), "oversized actor has no land clearance")
	var failures := checks.filter(func(check: Dictionary): return not check.ok)
	var path := "/private/tmp/idle-walkable-land-%d.json" % OS.get_process_id()
	var report := FileAccess.open(path, FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "passed": checks.size() - failures.size(), "total": checks.size()}, "\t"))
	report.close()
	print("IDLE WALKABLE LAND: %s (%d/%d); report=%s" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size(), path])
	quit(0 if failures.is_empty() else 1)
