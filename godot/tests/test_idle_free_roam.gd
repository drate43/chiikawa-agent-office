extends SceneTree

const FreeRoam := preload("res://scripts/rules/idle_free_roam.gd")
const WalkableLand := preload("res://scripts/idle_game/idle_walkable_land.gd")
const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const RADIUS := 8.0

var failures := 0
var checks := 0


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FREE ROAM FAIL: " + message)


func _initialize() -> void:
	var origin := Vector2(200, 320)
	var first := FreeRoam.choose(origin, Vector2.RIGHT, Vector2.INF, "base", [], 31, RADIUS)
	_check(first.is_finite() and first.x > origin.x, "open land follows heading")
	_check(first == FreeRoam.choose(origin, Vector2.RIGHT, Vector2.INF, "base", [], 31, RADIUS),
		"same seed and observations reproduce the same destination")
	var interest := origin + Vector2.LEFT * 130.0
	var toward_interest := FreeRoam.choose(origin, Vector2.RIGHT, interest, "base", [], 31, RADIUS)
	_check(toward_interest.is_finite() and toward_interest.x < origin.x, "nearby subject can turn the walk")

	var previous := origin
	var heading := Vector2.RIGHT
	var visited := {previous: true}
	for step in range(12):
		var next := FreeRoam.choose(previous, heading, Vector2.INF, "base", [], hash(["resident", step]), RADIUS)
		_check(WalkableLand.allows_segment(previous, next, "base", RADIUS) and not visited.has(next)
			and previous.distance_to(next) >= 21.99 and previous.distance_to(next) <= 108.01,
			"successive leg %d begins at the previous position and ends on new nearby ground" % step)
		visited[next] = true
		heading = next - previous
		previous = next

	var wall := Rect2(223, 150, 20, 350)
	var around_wall := FreeRoam.choose(origin, Vector2.RIGHT, Vector2.INF, "base", [wall], 31, RADIUS)
	_check(around_wall.is_finite() and not PropLayout.segment_intersects_rect(origin, around_wall, wall.grow(RADIUS)),
		"prop blocks the full leg with foot clearance")
	var trapped := FreeRoam.choose(origin, Vector2.RIGHT, Vector2.INF, "base",
		[Rect2(origin - Vector2(30, 30), Vector2(60, 60))], 31, RADIUS)
	_check(trapped == Vector2.INF, "blocked origin has no destination")
	var protected := FreeRoam.choose(Vector2(1040, 565), Vector2.RIGHT, Vector2.INF, "base", [], 31, RADIUS)
	_check(protected.is_finite() and WalkableLand.allows_segment(Vector2(1040, 565), protected, "base", RADIUS),
		"free roaming turns away from the protected passage")
	var meadow := Vector2(2040, 675)
	_check(FreeRoam.choose(meadow, Vector2.RIGHT, Vector2.INF, "base", [], 31, RADIUS) == Vector2.INF,
		"full-map meadow is unavailable on the base map")
	_check(FreeRoam.choose(meadow, Vector2.RIGHT, Vector2.INF, "full", [], 31, RADIUS).is_finite(),
		"full map has independent ground for free roaming")
	print("IDLE FREE ROAM: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)
