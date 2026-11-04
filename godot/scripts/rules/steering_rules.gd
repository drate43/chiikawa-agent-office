extends RefCounted

# Pure steering decisions for mock_agent.gd route following: facing octant, waypoint arrival radius, head-on
# sidestep, stall/repath thresholds and the booth guard for a sidestep path (docs/AMBIENT_MOTION_AUDIT_2026-10-31.md,
# 3차·4차 수정). The node work (navigation map, test_move, move_and_slide) stays in mock_agent.gd.
# Tests: tests/test_mock_agent_rules_unit.gd (scene-free), tests/test_cast_booth_stall_guard.gd (in the village).
const DIRECTIONS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
const PASS_RADIUS := 48.0 # intermediate waypoints are passed loosely
const BOOTH_PASS_RADIUS := 8.0 # keep the painted booth outside a stroll's corner-cutting radius
const ARRIVE_RADIUS := 12.0 # the last waypoint and a delivery stop
const YIELD_REACHED := 8.0
const SIDESTEP := 64.0
const PASS_AHEAD := 72.0 # the passing leg ends this far beyond the other walker
const SNAP_TOLERANCE := 8.0 # a sidestep point the mesh moves further than this is off the walkable area
const HEAD_ON_MIN := 65.0
const HEAD_ON_MAX := 116.0
const BLOCK_DISTANCE := 80.0
const STALL_SECONDS := 1.2
const YIELD_TIMEOUT := 0.6 # abandon a crowded sidestep before two walkers travel together away from their goals
const PROGRESS_STEP := 2.0
const MAX_REPATHS := 12
const BOOTH_END_MARGIN := 20.0
const BOOTH_PATH_SAMPLES := 10


static func facing_for(direction: Vector2) -> String:
	return DIRECTIONS[posmod(roundi(wrapf(direction.angle(), 0.0, TAU) / (PI / 4.0)), 8)]


static func waypoint_radius(is_delivery: bool, is_last: bool) -> float:
	return ARRIVE_RADIUS if is_delivery or is_last else PASS_RADIUS


# Side offset for sidestepping a walker that comes head-on, pointing away from it; Vector2.ZERO when none is due.
static func head_on_offset(velocity: Vector2, other_velocity: Vector2, toward_other: Vector2) -> Vector2:
	var distance := toward_other.length()
	if distance >= HEAD_ON_MAX or distance <= HEAD_ON_MIN:
		return Vector2.ZERO
	if velocity.dot(toward_other) <= 0.0 or other_velocity.dot(toward_other) >= 0.0:
		return Vector2.ZERO
	if velocity.normalized().dot(other_velocity.normalized()) >= 0.25:
		return Vector2.ZERO
	var side_offset := velocity.normalized().rotated(PI / 2.0) * SIDESTEP
	return -side_offset if side_offset.dot(toward_other) > 0.0 else side_offset


static func made_progress(waypoint: Vector2, distance: float, progress_waypoint: Vector2, progress_distance: float) -> bool:
	return waypoint != progress_waypoint or distance < progress_distance - PROGRESS_STEP


static func blocks_path(toward_other: Vector2, direction: Vector2) -> bool:
	return toward_other.length() < BLOCK_DISTANCE and toward_other.dot(direction) > 0.0


# Successive repaths alternate sides so a stuck pair tries both ways around.
static func stall_offset(direction: Vector2, repath_attempts: int) -> Vector2:
	return direction.rotated(PI / 2.0) * SIDESTEP * (1.0 if repath_attempts % 2 == 1 else -1.0)


# The mesh runs under a shop booth's art in front of its counter: a sidestep that ends there or cuts across its
# corner reads as walking into the shop. in_booth is ambient_villagers.in_booth(point, margin) -> bool.
static func sidestep_enters_booth(start: Vector2, candidate: Vector2, pass_target: Vector2, in_booth: Callable, return_target: Vector2 = Vector2.INF) -> bool:
	if in_booth.call(candidate, BOOTH_END_MARGIN) or in_booth.call(pass_target, BOOTH_END_MARGIN):
		return true
	for segment in [[start, candidate], [candidate, pass_target]]:
		if segment_enters_booth(segment[0], segment[1], in_booth):
			return true
	if return_target != Vector2.INF:
		return segment_enters_booth(candidate, return_target, in_booth) or segment_enters_booth(pass_target, return_target, in_booth)
	return false


static func segment_enters_booth(start: Vector2, end: Vector2, in_booth: Callable) -> bool:
	var steps := maxi(BOOTH_PATH_SAMPLES, ceili(start.distance_to(end) / 12.0))
	return range(1, steps + 1).any(func(step: int) -> bool:
		return in_booth.call(start.lerp(end, float(step) / steps), 0.0))
