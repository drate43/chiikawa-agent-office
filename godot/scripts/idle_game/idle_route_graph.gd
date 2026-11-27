extends RefCounted

const WalkableLand := preload("res://scripts/idle_game/idle_walkable_land.gd")
const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const RoutePlanner := preload("res://scripts/route_planner.gd")


static func build(paths: Dictionary) -> AStar2D:
	var graph := AStar2D.new()
	for node: Dictionary in paths.nodes:
		var point: Array = node.point
		graph.add_point(int(node.id), Vector2(float(point[0]), float(point[1])))
	for edge: Array in paths.edges:
		graph.connect_points(int(edge[0]), int(edge[1]))
	return graph


static func route(graph: AStar2D, from: Vector2, to_id: int, seed: int) -> PackedVector2Array:
	var points: PackedVector2Array = RoutePlanner.plan(graph, from, to_id, seed)
	# RoutePlanner may start at a nearby but non-adjacent lane point. Join that point through graph edges.
	if not points.is_empty():
		var entry_id := graph.get_closest_point(from)
		var planned_start_id := graph.get_closest_point(points[0])
		if entry_id != planned_start_id:
			var prefix := graph.get_point_path(entry_id, planned_start_id)
			# Rejoin at the first shared node rather than crossing a spur and immediately backtracking.
			for index in prefix.size():
				var join := points.find(prefix[index])
				if join >= 0:
					points = prefix.slice(0, index) + points.slice(join)
					break
	if not points.is_empty() and points[0].distance_to(from) <= 1.0:
		points.remove_at(0)
	if points.is_empty():
		points.append(graph.get_point_position(to_id))
	return points


# Keep the road endpoints. Only skip a bend if the whole chord is on approved land.
static func across_land(origin: Vector2, road: PackedVector2Array, mode: String,
		blockers: Array, protected_points: PackedVector2Array, clearance: float, shortcut_indices: Array = []) -> PackedVector2Array:
	shortcut_indices.clear()
	var result := PackedVector2Array()
	var first := 0
	while first < road.size():
		var best := first
		var length := origin.distance_to(road[first])
		for end in range(first + 1, road.size()):
			if road[end - 1] in protected_points:
				break
			length += road[end - 1].distance_to(road[end])
			# Preserve frequent graph waypoints for work and weather interruptions.
			if length > 360.0:
				break
			var direct := origin.distance_to(road[end])
			if direct > 245.0 or length - direct < 10.0 or direct <= 1.0:
				continue
			if not WalkableLand.allows_segment(origin, road[end], mode, clearance):
				continue
			var blocked := false
			for footprint: Rect2 in blockers:
				if PropLayout.segment_intersects_rect(origin, road[end], footprint.grow(clearance)):
					blocked = true
					break
			if not blocked:
				best = end
		if best > first:
			shortcut_indices.append(result.size())
		origin = road[best]
		result.append(origin)
		first = best + 1
	return result


# Leisure trips may visit a spot in the grass between two ordinary waypoints.
# Both legs must fit on real ground and clear the same footprints as a shortcut.
static func meadow_stroll(origin: Vector2, route_points: PackedVector2Array, mode: String,
		context: Dictionary, seed_value: int, clearance: float, shortcuts: Array, stops: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	var road_shortcuts := shortcuts.duplicate()
	shortcuts.clear()
	var previous_stop := -4
	for i in route_points.size():
		var target := route_points[i]
		var distance := origin.distance_to(target)
		if distance >= 70.0 and distance <= 400.0 and i - previous_stop >= 3 and stops.size() < 2:
			var variation := hash([seed_value, i])
			var center := origin.lerp(target, 0.35 + 0.003 * posmod(variation, 100))
			var side := origin.direction_to(target).orthogonal()
			var spread := (32.0 + posmod(variation, 42)) * (-1.0 if variation % 2 == 0 else 1.0)
			for offset: float in [spread, -spread]:
				var visit := center + side * offset
				if not WalkableLand.allows_segment(origin, visit, mode, clearance) or not WalkableLand.allows_segment(visit, target, mode, clearance):
					continue
				var blocked := false
				for footprint: Rect2 in context.blockers:
					var margin := footprint.grow(clearance)
					if PropLayout.segment_intersects_rect(origin, visit, margin) or PropLayout.segment_intersects_rect(visit, target, margin):
						blocked = true
						break
				if not blocked:
					stops.append(result.size())
					shortcuts.append(result.size())
					result.append(visit)
					previous_stop = i
					break
		if i in road_shortcuts or previous_stop == i:
			shortcuts.append(result.size())
		result.append(target)
		origin = target
	return result
