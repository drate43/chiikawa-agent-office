extends RefCounted


# The caller supplies a confirmed convex walking area and excludes the actor from occupants.
static func local_path(from: Vector2, to: Vector2, area: Variant, blockers: Array, occupants: Array, actor_radius: float) -> Dictionary:
	var polygon := PackedVector2Array()
	if area is Rect2:
		var rect: Rect2 = area
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			return {"ok": false, "reason": "invalid_area"}
		polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	elif area is PackedVector2Array:
		polygon = area
	else:
		return {"ok": false, "reason": "invalid_area"}
	if polygon.size() < 3 or not from.is_finite() or not to.is_finite() or not is_finite(actor_radius) or actor_radius < 0.0:
		return {"ok": false, "reason": "invalid_area"}
	var winding := 0.0
	for index in range(polygon.size()):
		var a: Vector2 = polygon[index]
		var b: Vector2 = polygon[(index + 1) % polygon.size()]
		var c: Vector2 = polygon[(index + 2) % polygon.size()]
		if not a.is_finite() or a.distance_squared_to(b) <= 0.000001:
			return {"ok": false, "reason": "invalid_area"}
		var turn := (b - a).cross(c - b)
		if absf(turn) <= 0.000001:
			continue
		if winding == 0.0:
			winding = signf(turn)
		elif turn * winding < 0.0:
			return {"ok": false, "reason": "invalid_area"}
	if winding == 0.0:
		return {"ok": false, "reason": "invalid_area"}
	for index in range(polygon.size()):
		for other in range(index + 1, polygon.size()):
			if other == index + 1 or (index == 0 and other == polygon.size() - 1):
				continue
			if Geometry2D.segment_intersects_segment(polygon[index], polygon[(index + 1) % polygon.size()], polygon[other], polygon[(other + 1) % polygon.size()]) != null:
				return {"ok": false, "reason": "invalid_area"}
	for index in range(polygon.size()):
		var a: Vector2 = polygon[index]
		var b: Vector2 = polygon[(index + 1) % polygon.size()]
		var edge := b - a
		for point in [from, to]:
			if winding * edge.cross(point - a) < actor_radius * edge.length() - 0.00001:
				return {"ok": false, "reason": "outside_area"}
	for blocked: Rect2 in blockers:
		var expanded := blocked.grow(actor_radius)
		var low := 0.0
		var high := 1.0
		for axis in range(2):
			var delta := to[axis] - from[axis]
			if is_zero_approx(delta):
				if from[axis] < expanded.position[axis] or from[axis] > expanded.end[axis]:
					low = 1.0
					high = 0.0
					break
			else:
				var first := (expanded.position[axis] - from[axis]) / delta
				var last := (expanded.end[axis] - from[axis]) / delta
				low = maxf(low, minf(first, last))
				high = minf(high, maxf(first, last))
		if low <= high:
			return {"ok": false, "reason": "blocked"}
	for occupant: Dictionary in occupants:
		var center: Vector2 = occupant.position
		var clearance := actor_radius + float(occupant.radius)
		if Geometry2D.get_closest_point_to_segment(center, from, to).distance_to(center) <= clearance:
			return {"ok": false, "reason": "occupied"}
	return {"ok": true, "points": PackedVector2Array([to])}


static func choose_destination(from: Vector2, candidates: Array, area: Variant, blockers: Array, occupants: Array, actor_radius: float) -> Dictionary:
	for candidate: Vector2 in candidates:
		var result := local_path(from, candidate, area, blockers, occupants, actor_radius)
		if result.ok:
			result["destination"] = candidate
			return result
		if result.reason == "invalid_area":
			return result
	return {"ok": false, "reason": "all_blocked"}


# The caller supplies the graph node and its matching point, inside the area with radius clearance.
static func exit_path(from: Vector2, entry_node: int, entry_point: Vector2, area: Variant, blockers: Array, occupants: Array, actor_radius: float) -> Dictionary:
	var result := local_path(from, entry_point, area, blockers, occupants, actor_radius)
	if result.ok:
		result["entry_node"] = entry_node
	return result
