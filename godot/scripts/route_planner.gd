extends RefCounted

# Road-graph route planning for every walker (cast, residents, mobs, guests). Callers preload it and call the
# static functions with world.path_graph. seed < 0 keeps the plain AStar2D shortest route; seed >= 0 picks among
# near-shortest alternatives (rules/route_variety_rules.gd). Work assignment routes never pass a seed: the zone a
# character walks to is what shows its work. Tests: tests/test_route_variety_rules_unit.gd.
const Rules := preload("res://scripts/rules/route_variety_rules.gd")


# Route from a position to a graph point id (a zone entrance).
static func plan(graph: AStar2D, from: Vector2, to_id: int, seed: int = -1) -> PackedVector2Array:
	var from_id := graph.get_closest_point(from)
	if seed < 0:
		return graph.get_point_path(from_id, to_id)
	var best := graph.get_id_path(from_id, to_id)
	var candidates: Array = [{"cost": _cost(graph, best), "route": graph.get_point_path(from_id, to_id)}]
	# Block each point the shortest route passes, one at a time, and route again: blocking any lane point blocks that
	# link. Points of one link give the same alternative; pick_route drops the duplicates.
	for index in range(1, best.size() - 1):
		var point := best[index]
		graph.set_point_disabled(point, true)
		var alternative := graph.get_id_path(from_id, to_id)
		if not alternative.is_empty():
			candidates.append({"cost": _cost(graph, alternative), "route": graph.get_point_path(from_id, to_id)})
		graph.set_point_disabled(point, false)
	return Rules.pick_route(candidates, candidates[0].cost, Rules.NEAR_BEST_RATIO, seed)


# Route from a position to the graph point closest to a position.
static func plan_to(graph: AStar2D, from: Vector2, to: Vector2, seed: int = -1) -> PackedVector2Array:
	return plan(graph, from, graph.get_closest_point(to), seed)


# Varied-route seed for a walker, or -1 (shortest) while the expanded map waits to shrink: a near-shortest
# alternative can cross the district that is about to close, and the switch waits for everyone to be inside.
static func stroll_seed(world: Node, walker: Node) -> int:
	return -1 if world.pending_existing_map else trip_seed(walker)


# Deterministic per-walker trip seed: the same walker's n-th varied trip always gets the same seed.
static func trip_seed(walker: Node) -> int:
	var trip := int(walker.get_meta("route_trips", 0))
	walker.set_meta("route_trips", trip + 1)
	return hash([String(walker.name), trip]) & 0x7fffffff


# Same cost AStar2D minimizes: each step's length times the weight scale of the point it enters.
static func _cost(graph: AStar2D, ids: PackedInt64Array) -> float:
	var total := 0.0
	for index in range(1, ids.size()):
		total += graph.get_point_position(ids[index - 1]).distance_to(graph.get_point_position(ids[index])) * graph.get_point_weight_scale(ids[index])
	return total
