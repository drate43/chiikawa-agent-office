extends SceneTree

const Routes := preload("res://scripts/rules/idle_event_traffic_routes.gd")
const CharacterEngine := preload("res://scripts/idle_game/idle_character_engine.gd")
const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")

var failures := 0
var checks := 0


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE EVENT TRAFFIC ROUTES FAIL: " + message)


func _feet(occupants: Array) -> Callable:
	return func(from: Vector2, to: Vector2) -> bool:
		return occupants.all(func(foot: Dictionary) -> bool:
			return CharacterEngine.clears_foot(from, to, foot.position, foot.radius))


func _land(blockers: Array = []) -> Callable:
	return func(from: Vector2, to: Vector2) -> bool:
		return not blockers.any(func(rect: Rect2) -> bool: return PropLayout.segment_intersects_rect(from, to, rect))


func _edges_clear(start: Vector2, points: PackedVector2Array, guard: Callable) -> bool:
	var from := start
	for point in points:
		if not guard.call(from, point):
			return false
		from = point
	return true


func _initialize() -> void:
	var origin := Vector2(600, 730)
	var occupied_lead := Vector2(700, 730)
	var scene_destination := Vector2(760, 730)
	var authored := PackedVector2Array([occupied_lead, scene_destination])
	var feet := [{"position": occupied_lead, "radius": 16.0}]
	var clear := _feet(feet)
	var bypass := Routes.plan(origin, authored, feet, clear, _land())
	_check(bypass.size() == 3 and bypass[-1] == scene_destination and not occupied_lead in bypass,
		"C route bypasses the occupied lead and keeps its authored offset destination")
	_check(_edges_clear(origin, bypass, clear), "every bypass edge clears the supplied separation")
	_check(authored == PackedVector2Array([occupied_lead, scene_destination]), "planning leaves input waypoints intact")

	var blocker_up := Rect2(680, 701, 50, 18)
	var upper_wall := _land([blocker_up])
	var other_side := Routes.plan(origin, authored, feet, clear, upper_wall)
	_check(other_side.size() == 3 and other_side[0].y > origin.y and _edges_clear(origin, other_side, upper_wall),
		"a building on one side forces a fully valid opposite-side route")
	var adjacent_feet := feet + [{"position": Vector2(700, 752), "radius": 16.0}]
	_check(Routes.plan(origin, authored, adjacent_feet, _feet(adjacent_feet), upper_wall) == authored,
		"a second resident and a building leave the original walk waiting")

	var occupied_destination := feet + [{"position": scene_destination, "radius": 16.0}]
	_check(Routes.plan(origin, authored, occupied_destination, _feet(occupied_destination), _land()) == authored,
		"an occupied final destination is never replaced or declared reachable")
	_check(Routes.plan(origin, authored, [], func(_a: Vector2, _b: Vector2) -> bool: return false, _land()) == authored,
		"a denied route without a detectable movable blocker remains unchanged")

	var corner_destination := Vector2(700, 830)
	var corner := PackedVector2Array([occupied_lead, corner_destination])
	var short_corner := Routes.plan(origin, corner, feet, clear, _land())
	_check(short_corner == PackedVector2Array([corner_destination]) and _edges_clear(origin, short_corner, clear),
		"an occupied corner can be rounded directly to its immediate successor")
	var deny_detours := func(_from: Vector2, _to: Vector2) -> bool: return false
	_check(Routes.plan(origin, corner, feet, clear, deny_detours) == corner,
		"rounding a corner also requires off-road clearance")
	_check(Routes.plan(origin, corner, [], _feet([]), deny_detours) == corner,
		"a clear authored route keeps its bends and needs no off-road clearance")

	var turn := Vector2(800, 730)
	var final := Vector2(900, 730)
	var spaced := [{"position": Vector2(700, 740), "radius": 16.0}, {"position": Vector2(850, 730), "radius": 16.0}]
	var multiple := Routes.plan(origin, PackedVector2Array([turn, final]), spaced, _feet(spaced), _land())
	_check(multiple.size() == 6 and multiple[2] == turn and multiple[-1] == final,
		"two blocked graph spans preserve the mandatory turn and exact final destination")
	_check(multiple.size() == 6 and multiple[0].y < origin.y and _edges_clear(origin, multiple, _feet(spaced)),
		"planner chooses the shorter valid detour and clears both distinct blockers")
	var no_progress := PackedVector2Array([origin, origin])
	_check(Routes.plan(origin, no_progress, [], _feet([]), _land()) == no_progress,
		"a stationary authored destination remains exact")
	var nonfinite := PackedVector2Array([Vector2.INF, final])
	_check(Routes.plan(origin, nonfinite, [], _feet([]), _land()) == nonfinite,
		"non-finite authored data cannot generate a movement detour")

	print("IDLE EVENT TRAFFIC ROUTES: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
