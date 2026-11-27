extends SceneTree

const Rules := preload("res://scripts/rules/idle_exploration_rules.gd")
var failures := 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("EXPLORATION RULES FAIL: " + message)


func _initialize() -> void:
	var area := Rect2(0, 0, 100, 100)
	var from := Vector2(20, 20)
	var result := Rules.local_path(from, Vector2(80, 80), area, [], [], 5.0)
	_check(result.ok and result.points is PackedVector2Array and result.points == PackedVector2Array([Vector2(80, 80)]), "clear path returns packed points")
	_check(Rules.local_path(Vector2(5, 5), Vector2(95, 95), area, [], [], 5.0).ok, "radius can touch area boundary")
	_check(Rules.local_path(from, Vector2(96, 50), area, [], [], 5.0).reason == "outside_area", "actor radius stays inside area")
	_check(Rules.local_path(Vector2(-1, 20), Vector2(20, 20), area, [], [], 0.0).reason == "outside_area", "start outside fails")
	_check(Rules.local_path(from, Vector2(101, 20), area, [], [], 0.0).reason == "outside_area", "end outside fails")
	var polygon := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(100, 100), Vector2(0, 100)])
	_check(Rules.local_path(from, Vector2(80, 80), polygon, [], [], 5.0).ok, "convex polygon accepted")
	polygon.reverse()
	_check(Rules.local_path(from, Vector2(80, 80), polygon, [], [], 5.0).ok, "both polygon windings work")
	var concave := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(50, 50), Vector2(100, 100), Vector2(0, 100)])
	_check(Rules.local_path(from, Vector2(80, 80), concave, [], [], 0.0).reason == "invalid_area", "concave polygon rejected")
	var blockers := [Rect2(45, 40, 10, 20)]
	_check(Rules.local_path(Vector2(20, 50), Vector2(80, 50), area, blockers, [], 3.0).reason == "blocked", "whole segment intersects obstacle")
	_check(Rules.local_path(Vector2(20, 37), Vector2(80, 37), area, blockers, [], 3.0).reason == "blocked", "radius expansion and tangent are blocked")
	_check(Rules.local_path(Vector2(20, 36), Vector2(80, 36), area, blockers, [], 3.0).ok, "outside expanded obstacle is clear")
	var occupants := [{"position": Vector2(50, 50), "radius": 5.0}]
	_check(Rules.local_path(Vector2(20, 58), Vector2(80, 58), area, [], occupants, 3.0).reason == "occupied", "dynamic actor clearance blocks tangent")
	_check(Rules.local_path(Vector2(20, 59), Vector2(80, 59), area, [], occupants, 3.0).ok, "dynamic actor clearance permits space")
	var chosen := Rules.choose_destination(from, [Vector2(50, 50), Vector2(20, 80)], area, [], occupants, 3.0)
	_check(chosen.ok and chosen.destination == Vector2(20, 80), "first blocked candidate is skipped deterministically")
	_check(Rules.choose_destination(from, [Vector2(50, 50)], area, [], occupants, 3.0).reason == "all_blocked", "all blocked fails")
	var exit := Rules.exit_path(from, 37, Vector2(95, 20), area, [], [], 5.0)
	_check(exit.ok and exit.entry_node == 37 and exit.points == PackedVector2Array([Vector2(95, 20)]), "specified exit node and point returned")
	_check(Rules.exit_path(from, 37, Vector2(98, 20), area, [], [], 5.0).reason == "outside_area", "exit must leave radius inside area")
	_check(Rules.exit_path(from, 37, Vector2(80, 20), area, [Rect2(40, 10, 10, 20)], [], 5.0).reason == "blocked", "blocked exit fails")
	_check(Rules.exit_path(from, 37, Vector2(80, 20), area, [], [{"position": Vector2(50, 20), "radius": 4.0}], 5.0).reason == "occupied", "occupied exit path fails")
	print("IDLE EXPLORATION RULES: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
