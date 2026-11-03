extends RefCounted

# Stroll-only walking variety: where a stroll may end, a sideways lane offset, and a short look-around stop.
# Work trips never use these (the zone a worker stands in is its work state). Tests: tests/test_stroll_variety_rules_unit.gd.

# Route lengths measured 2026-11-03 (both maps, cast roam and mob circuits): p25 ~700 px, p50 ~1000-1100 px.
# Only the longer half of strolls may stop; at the cast's 125 px/s that is 7 s or more of walking.
const LOOK_MIN_ROUTE := 900.0
const LOOK_CHANCE := 0.3
const LOOK_MIN_SECONDS := 0.8
const LOOK_MAX_SECONDS := 1.5
const LANE_OFFSET := 10.0


# Zones that display a session state other than idle (activity_zones: coding -> meadow, waiting_approval ->
# central, ...). Standing there would read as that work, so strolls never end inside them.
static func state_zones(activity_zones: Dictionary) -> Array:
	var zones: Array = []
	for activity in activity_zones:
		if not activity in ["idle", "unknown"] and not zones.has(activity_zones[activity]):
			zones.append(activity_zones[activity])
	return zones


# Stroll destination check: outside every state zone (grown by margin). Neutral lanes between zones qualify.
static func stroll_point_ok(point: Vector2, zone_info: Dictionary, activity_zones: Dictionary, margin: float = 36.0) -> bool:
	for zone in state_zones(activity_zones):
		if zone_info.has(zone) and Rect2(zone_info[zone].bounds).grow(margin).has_point(point):
			return false
	return true


# Per-trip sideways offset (-LANE_OFFSET..LANE_OFFSET px) for each waypoint, perpendicular to the leg arriving
# there. The last point (the destination) never moves; a negative seed (legacy map) gives no offsets.
static func lane_offsets(route: PackedVector2Array, from: Vector2, seed: int) -> PackedVector2Array:
	var offsets := PackedVector2Array()
	offsets.resize(route.size())
	if seed < 0:
		return offsets
	var lane := float(posmod(seed, 21) - 10) * LANE_OFFSET / 10.0
	var previous := from
	for index in range(route.size() - 1):
		var direction := previous.direction_to(route[index])
		offsets[index] = direction.orthogonal() * lane
		previous = route[index]
	return offsets


# True when moving a waypoint from a to b changes which zone rectangles contain it.
static func crosses_zone_edge(a: Vector2, b: Vector2, zone_info: Dictionary) -> bool:
	for info in zone_info.values():
		if info is Dictionary and info.has("bounds") and Rect2(info.bounds).has_point(a) != Rect2(info.bounds).has_point(b):
			return true
	return false


# {"index": waypoint to stop at, "seconds": stop length} for a long stroll, or {} for none. The stop sits near
# the middle of the walk (35-65 % of its length) and never at the destination.
static func look_pause(route: PackedVector2Array, from: Vector2, seed: int) -> Dictionary:
	if seed < 0 or route.size() < 2:
		return {}
	var total := 0.0
	var previous := from
	for point in route:
		total += previous.distance_to(point)
		previous = point
	var roll := posmod(hash([seed, "look"]), 1000)
	if total < LOOK_MIN_ROUTE or roll >= int(LOOK_CHANCE * 1000.0):
		return {}
	var target := total * (0.35 + 0.3 * float(posmod(hash([seed, "where"]), 101)) / 100.0)
	var walked := 0.0
	previous = from
	for index in range(route.size() - 1):
		walked += previous.distance_to(route[index])
		previous = route[index]
		if walked >= target:
			var seconds := LOOK_MIN_SECONDS + (LOOK_MAX_SECONDS - LOOK_MIN_SECONDS) * float(posmod(hash([seed, "long"]), 101)) / 100.0
			return {"index": index, "seconds": seconds}
	return {}
