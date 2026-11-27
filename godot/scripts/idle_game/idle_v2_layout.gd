extends RefCounted

const VILLAGE_SIZE := Vector2(1440.0, 1120.0)
const CENTRAL_EDGE := Vector2(1440.0, 810.0)
const OUTER_SCALE := Vector2(0.60, 0.65)
const SOURCE_BOUNDS := Rect2(0, 0, 3200, 1575)
const BOUNDS := Rect2(0, 0,
	CENTRAL_EDGE.x + (SOURCE_BOUNDS.size.x - CENTRAL_EDGE.x) * OUTER_SCALE.x,
	CENTRAL_EDGE.y + (SOURCE_BOUNDS.size.y - CENTRAL_EDGE.y) * OUTER_SCALE.y)


# Only full-map geography uses this transform. Actors and their clearance keep their pixel size.
static func point(source: Vector2) -> Vector2:
	var outer := (source - CENTRAL_EDGE).max(Vector2.ZERO)
	return source - outer + outer * OUTER_SCALE


static func rectangle(source: Rect2) -> Rect2:
	var start := point(source.position)
	return Rect2(start, point(source.end) - start)


static func unproject(world: Vector2) -> Vector2:
	var outer := (world - CENTRAL_EDGE).max(Vector2.ZERO)
	return world - outer + outer / OUTER_SCALE
