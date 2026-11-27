extends SceneTree

const Navigation := preload("res://scripts/idle_game/idle_exploration_navigation.gd")
const Rules := preload("res://scripts/rules/idle_exploration_rules.gd")
const AREA := Rect2(0, 0, 130, 110)
const START := Vector2(22, 55)
const TARGET := Vector2(103, 55)
const RADIUS := 8.0

var passed := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok:
		passed += 1
	else:
		push_error(message)


func _run() -> void:
	var navigation := Navigation.new()
	var actor := Node2D.new()
	root.add_child(navigation)
	root.add_child(actor)
	actor.position = START
	var blockers := [Rect2(55, 25, 15, 60)]
	var waypoint := navigation.waypoint(actor, TARGET, AREA, blockers, RADIUS)
	_check(not waypoint.is_finite() or waypoint != TARGET or not Rules.local_path(
		START, waypoint, AREA, blockers, [], RADIUS).ok, "First unsynchronized path cannot cross the pillar.")
	var original_side := 0.0
	var closed_gap := false
	var rerouted := false
	var stayed_clear := true
	for tick in 240:
		await physics_frame
		waypoint = navigation.waypoint(actor, TARGET, AREA, blockers, RADIUS)
		if not waypoint.is_finite():
			continue
		if not Rules.local_path(actor.position, waypoint, AREA, blockers, [], RADIUS).ok:
			continue
		if not closed_gap and absf(waypoint.y - START.y) > 20.0:
			original_side = signf(waypoint.y - START.y)
			# Close the chosen gap before the walker reaches it. The opposite gap stays open.
			blockers = [Rect2(55, 25, 15, 85) if original_side > 0.0 else Rect2(55, 0, 15, 85)]
			closed_gap = true
			continue
		var next := actor.position.move_toward(waypoint, 2.0)
		stayed_clear = stayed_clear and bool(Rules.local_path(actor.position, next, AREA, blockers, [], RADIUS).ok)
		actor.position = next
		if closed_gap and (actor.position.y - START.y) * original_side < -20.0:
			rerouted = true
		if actor.position.distance_to(TARGET) < 0.1:
			break
	_check(closed_gap, "The synchronized region initially provides a detour around the pillar.")
	_check(rerouted, "Replacing the obstacle redirects the same target via the opposite gap.")
	_check(stayed_clear and actor.position.distance_to(TARGET) < 0.1, "Every step keeps clearance and reaches the destination.")
	print("IDLE EXPLORATION NAVIGATION: %d/%d" % [passed, checks])
	quit(0 if passed == checks else 1)
