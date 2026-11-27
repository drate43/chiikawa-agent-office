extends SceneTree

const Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
const Modes := preload("res://scripts/idle_game/idle_map_modes.gd")
const Extension := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const Routes := preload("res://scripts/idle_game/idle_route_graph.gd")
const Exploration := preload("res://scripts/idle_game/idle_exploration_areas.gd")
const Land := preload("res://scripts/idle_game/idle_walkable_land.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	var village: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var base := Modes.build(village, "base")
	var east := Modes.build(village, "east")
	var full := Extension.build(village)
	_check(full.ok and full.bounds.size.is_equal_approx(Vector2(2496, 1307.25)), "full bounds use the compact geography")
	var base_graph := Routes.build(base.content.paths)
	var east_graph := Routes.build(east.content.paths)
	var full_graph := Routes.build(full.content.paths)
	for node_id: int in base_graph.get_point_ids():
		_check(full_graph.get_point_position(node_id) == base_graph.get_point_position(node_id),
			"central home, work, facility and crossing nodes retain coordinates")
	_check(full.content.residents == base.content.residents and full.content.props == base.content.props
		and full.content.paths.narrow_passage == base.content.paths.narrow_passage, "central home and prop data are unchanged")
	_check(east_graph.get_point_position(1004) == Vector2(1680, 420)
		and full_graph.get_point_position(1004).is_equal_approx(Layout.point(Vector2(1680, 420))),
		"east-only keeps its original coordinate system; full repositions the same node")
	_check(Layout.unproject(full_graph.get_point_position(2049)).is_equal_approx(Vector2(2850, 770)),
		"the full-map coordinate transform is reversible")
	_check(full.east_background.rect.encloses(Layout.rectangle(Rect2(1450, 350, 330, 171))),
		"full eastern background uses the same geography as the graph")
	_check(not Extension.can_shrink([full_graph.get_point_position(1004)], [], Modes.EAST_BOUNDS)
		and not Extension.can_shrink([Vector2(616, 695)], [full_graph.get_point_position(2024)], Modes.EAST_BOUNDS)
		and Extension.can_shrink([Vector2(600, 600)], [Vector2(580, 493)], Modes.EAST_BOUNDS),
		"shrinking waits for shifted actors and full-only routes but permits intact central routes")
	_check_places(east, full_graph)
	_check_shortcuts(full_graph)
	print("IDLE V2 LAYOUT: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _check_places(east: Dictionary, full_graph: AStar2D) -> void:
	var old: Dictionary = east.content.paths.duplicate(true)
	old.nodes.append_array(Extension.NODE_ROWS)
	old.edges.append_array(Extension.EDGES)
	old.edges.append_array(Extension.CONNECTOR_EDGES.filter(func(edge: Array): return edge != [2013, 2008]))
	old.edges.append_array(Extension.SOUTH_EDGES)
	var old_graph := Routes.build(old)
	for destination: int in [2013, 2028, 2049, 2050, 2006]:
		var old_route := _distance(old_graph, 1, destination)
		var new_route := _distance(full_graph, 1, destination)
		_check(new_route < old_route and _distance(full_graph, destination, 1) > 0.0,
			"destination %d has a shorter active route and a reachable return" % destination)
		print("LAYOUT DISTANCE node=%d before=%.2f after=%.2f" % [destination, old_route, new_route])
	var toward_forest := full_graph.get_id_path(2013, 2008)
	_check(toward_forest == PackedInt64Array([2013, 2008]) and full_graph.get_id_path(2028, 2013).has(2008),
		"forest and dry riverside connect through the meadow without the training approach")
	var to_training := full_graph.get_id_path(62, 2006)
	_check(to_training.has(2025) and not full_graph.get_id_path(2013, 2028).has(2025),
		"training has a separate approach outside ordinary nature visits")
	for entry: int in Exploration.available(full_graph):
		var point := full_graph.get_point_position(entry)
		var first_steps := Exploration.destination_bounds(entry, true)
		_check(Exploration.AREAS[entry].has_point(point) and Exploration.AREAS[entry].encloses(first_steps)
			and first_steps.size.x > 16.0 and first_steps.size.y > 16.0 and point.distance_to(first_steps.get_center()) < 100.0,
			"each real exploration entry connects to a nearby clearing with foot clearance: %d" % entry)
	_check(Exploration.available(full_graph).size() == 5, "all five exploration clearings are reachable")
	var stage := Extension.stage("battle", full_graph, [], [], [1, 12])
	var lead := full_graph.get_point_position(2006)
	var novice := full_graph.get_point_position(2005)
	_check(stage.status == "ready" and stage.position == lead and lead.distance_to(novice) >= 59.0,
		"lead and junior keep distinct reachable staging feet")
	_check(full_graph.get_id_path(2006, 2030) == PackedInt64Array([2006, 2030])
		and full_graph.get_id_path(2005, 2031) == PackedInt64Array([2005, 2031])
		and full_graph.get_point_position(2030).distance_to(lead) == 28.0
		and full_graph.get_point_position(2031).distance_to(novice) == 28.0,
		"both practice routes use their own existing recovery nodes without scaling the step")
	_check(not Extension.zone_quiet("battle", [lead], []), "reservations use the real compressed battle zone")


func _check_shortcuts(graph: AStar2D) -> void:
	_check(Land.allows_segment(graph.get_point_position(2013), graph.get_point_position(2008), "full", 8),
		"the new forest to meadow path lies on dry navigable ground")
	_check(Land.allows_segment(graph.get_point_position(2008), graph.get_point_position(2028), "full", 8),
		"meadow to dry riverside stays open off the road")
	_check(not Land.allows_segment(Layout.point(Vector2(2640, 450)), Layout.point(Vector2(2870, 468)), "full", 8),
		"the northeastern creek has no off-road crossing")
	_check(not Land.allows_segment(graph.get_point_position(33), graph.get_point_position(30), "full", 8),
		"the existing narrow passage requires its graph route")


func _distance(graph: AStar2D, from: int, to: int) -> float:
	var route := graph.get_point_path(from, to)
	if route.is_empty():
		return INF
	var length := 0.0
	for index in range(1, route.size()):
		length += route[index - 1].distance_to(route[index])
	return length


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE V2 LAYOUT FAIL: " + message)
