extends RefCounted

const V2Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")

# Shortcut permission, NOT a replacement for graph connectivity or collisions.
# The caller must also check homes, facilities, possible prop slots and residents.
# Sources: idle_village._draw(), idle_map_modes, idle_event_map_extension.
# The visible northeastern creek is outside these dry walking patches.
const BASE_LAND := Rect2(Vector2.ZERO, V2Layout.CENTRAL_EDGE)
const SOUTH_WORK_LAND := Rect2(320, 730, 690, V2Layout.VILLAGE_SIZE.y - 730.0)
# Existing east trail (nodes 1001..1007), plus its visible surrounding grass.
const EAST_LAND := Rect2(1320, 275, 460, 280)
# Overlapping surveyed ground patches preserve full-segment coverage at seams.
# The forest clearing connects to the meadow along its own dry path. The
# northern stage and battle approaches keep their dedicated graph entrances.
const FULL_LAND := [
	Rect2(2060, 285, 120, 445), # Forest observation spur and clearing to the meadow.
	Rect2(1680, 400, 940, 460), # East junction, meadow, dry riverside clearing.
	Rect2(2180, 760, 420, 600), # Riverside to outer residential clearing.
	Rect2(2560, 650, 600, 800), # Eastern and southeastern everyday loop.
	Rect2(2800, 580, 360, 140), # East meadow's two activity approaches.
	Rect2(300, 780, 660, 650), # South meadow and western loop.
	Rect2(820, 1040, 1460, 400), # Dry south bank and residential connection.
]
# village.json paths.narrow_passage: contains both midpoints, both waiting
# positions and both clear positions. Even dry-looking artwork must not bypass
# this existing gameplay passage. Tests tie this envelope to the source data.
const PROTECTED_PASSAGE := Rect2(1050, 460, 310, 240)


static var _full_patches := _relayout_full_patches()


static func _relayout_full_patches() -> Array[Rect2]:
	var result: Array[Rect2] = [BASE_LAND, SOUTH_WORK_LAND, V2Layout.rectangle(EAST_LAND)]
	for patch: Rect2 in FULL_LAND:
		result.append(V2Layout.rectangle(patch))
	return result


static func allows_segment(from: Vector2, to: Vector2, map_mode: String, radius: float) -> bool:
	if not from.is_finite() or not to.is_finite() or not is_finite(radius) or radius < 0.0 \
			or map_mode not in ["base", "east", "full"]:
		return false
	if _segment_interval(from, to, PROTECTED_PASSAGE.grow(radius)).is_finite():
		return false
	var patches: Array[Rect2] = [BASE_LAND, SOUTH_WORK_LAND]
	if map_mode == "full":
		patches = _full_patches
	elif map_mode == "east":
		patches.append(EAST_LAND)
	var covered: Array[Vector2] = []
	for patch: Rect2 in patches:
		var inset := patch.grow(-radius)
		if inset.size.x <= 0.0 or inset.size.y <= 0.0:
			continue
		var interval := _segment_interval(from, to, inset)
		if interval.is_finite():
			covered.append(interval)
	covered.sort_custom(func(first: Vector2, second: Vector2): return first.x < second.x)
	var reached := 0.0
	for interval: Vector2 in covered:
		if interval.x > reached:
			return false
		reached = maxf(reached, interval.y)
		if reached >= 1.0:
			return true
	return false


# Exact segment/rectangle clipping. Endpoint-only checks or periodic sampling
# could miss an uncovered gap or the protected passage between safe endpoints.
static func _segment_interval(from: Vector2, to: Vector2, bounds: Rect2) -> Vector2:
	var direction := to - from
	var start := 0.0
	var end := 1.0
	for axis in range(2):
		if direction[axis] == 0.0:
			if from[axis] < bounds.position[axis] or from[axis] > bounds.end[axis]:
				return Vector2.INF
			continue
		var first: float = (bounds.position[axis] - from[axis]) / direction[axis]
		var second: float = (bounds.end[axis] - from[axis]) / direction[axis]
		start = maxf(start, minf(first, second))
		end = minf(end, maxf(first, second))
		if start > end:
			return Vector2.INF
	return Vector2(start, end)
