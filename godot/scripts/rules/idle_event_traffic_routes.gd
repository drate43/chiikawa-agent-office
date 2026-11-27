extends RefCounted

const DETOUR_MARGIN := 3.0


# The supplied radii already include both actors' required clearance.
# The fallback preserves the route for the caller's existing wait and deadline.
static func plan(origin: Vector2, points: PackedVector2Array, occupants: Array,
		direct_clear: Callable, detour_clear: Callable) -> PackedVector2Array:
	if points.is_empty() or not origin.is_finite() or not direct_clear.is_valid() or not detour_clear.is_valid():
		return points
	for point in points:
		if not point.is_finite():
			return points
	var destination := points[-1]
	if not _blocking_occupant(destination, destination, occupants).is_empty():
		return points
	var route := PackedVector2Array()
	var from := origin
	var index := 0
	while index < points.size():
		var to := points[index]
		index += 1
		if to == from:
			continue
		if to == origin or route.has(to):
			return points
		if direct_clear.call(from, to):
			route.append(to)
			from = to
			continue
		# Only an occupied intermediate waypoint may be bypassed. Its immediate
		# successor remains mandatory, even if further authored points look clear.
		var occupied_waypoint := _blocking_occupant(to, to, occupants)
		if index < points.size() and not occupied_waypoint.is_empty():
			to = points[index]
			index += 1
			if to == from or to == origin or route.has(to) or not _blocking_occupant(to, to, occupants).is_empty():
				return points
			if _clear_detour_edge(from, to, direct_clear, detour_clear):
				route.append(to)
				from = to
				continue
		var blocker := _blocking_occupant(from, to, occupants)
		if blocker.is_empty():
			blocker = occupied_waypoint
		if blocker.is_empty():
			return points
		var bypass := _bypass(from, to, blocker, direct_clear, detour_clear)
		if bypass.is_empty() or route.has(bypass[0]) or route.has(bypass[1]) or origin in bypass:
			return points
		route.append_array(bypass)
		route.append(to)
		from = to
	return points if route.is_empty() or route[-1] != destination else route


static func _blocking_occupant(from: Vector2, to: Vector2, occupants: Array) -> Dictionary:
	var closest := {}
	var best_distance := INF
	for occupant: Dictionary in occupants:
		var center: Vector2 = occupant.position
		var radius: float = occupant.radius
		if not center.is_finite() or not is_finite(radius) or radius <= 0.0:
			continue
		var projection := Geometry2D.get_closest_point_to_segment(center, from, to) if from != to else from
		var distance := from.distance_squared_to(projection)
		if center.distance_squared_to(projection) < radius * radius and distance < best_distance:
			best_distance = distance
			closest = occupant
	return closest


static func _bypass(from: Vector2, to: Vector2, blocker: Dictionary,
		direct_clear: Callable, detour_clear: Callable) -> PackedVector2Array:
	var axis := from.direction_to(to)
	var normal := axis.orthogonal()
	var center: Vector2 = blocker.position
	var clearance := float(blocker.radius) + DETOUR_MARGIN
	var along := (center - from).dot(axis)
	var lateral := (center - from).dot(normal)
	var length := from.distance_to(to)
	var near_base := from + axis * clampf(along - clearance, 0.0, length)
	var far_base := from + axis * clampf(along + clearance, 0.0, length)
	var best := PackedVector2Array()
	var best_length := INF
	for side: float in [-1.0, 1.0]:
		var offset := normal * (lateral + side * clearance)
		var near := near_base + offset
		var far := far_base + offset
		if not near.is_finite() or not far.is_finite() or near == far or near == from or far == to:
			continue
		if not _clear_detour_edge(from, near, direct_clear, detour_clear) \
				or not _clear_detour_edge(near, far, direct_clear, detour_clear) \
				or not _clear_detour_edge(far, to, direct_clear, detour_clear):
			continue
		var distance := from.distance_to(near) + near.distance_to(far) + far.distance_to(to)
		if distance < best_length:
			best_length = distance
			best = PackedVector2Array([near, far])
	return best


static func _clear_detour_edge(from: Vector2, to: Vector2, direct_clear: Callable, detour_clear: Callable) -> bool:
	return direct_clear.call(from, to) and detour_clear.call(from, to)
