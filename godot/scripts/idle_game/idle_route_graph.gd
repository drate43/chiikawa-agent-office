extends RefCounted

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
			var prefix: PackedVector2Array = graph.get_point_path(entry_id, planned_start_id)
			prefix.remove_at(prefix.size() - 1)
			prefix.append_array(points)
			points = prefix
	if not points.is_empty() and points[0].distance_to(from) <= 1.0:
		points.remove_at(0)
	if points.is_empty():
		points.append(graph.get_point_position(to_id))
	return points
