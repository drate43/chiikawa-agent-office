extends SceneTree

const Extension := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const Graph := preload("res://scripts/idle_game/idle_route_graph.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE EVENT MAP FAIL: " + message)


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var original := content.duplicate(true)
	var built := Extension.build(content)
	_check(built.ok and content == original, "base map is preserved")
	_check(built.content.activities == content.activities and built.content.paths.narrow_passage == content.paths.narrow_passage, "activities and narrow passage preserved")
	var graph: AStar2D = Graph.build(built.content.paths)
	var central_field_count := 0
	for node: Dictionary in content.paths.nodes:
		if int(node.id) >= 5200 and int(node.id) <= 5229:
			central_field_count += 1
			_check(graph.get_point_position(int(node.id)) == Vector2(node.point[0], node.point[1]),
				"expanded central workfield node preserves exact base coordinates: %s" % node.id)
	_check(central_field_count > 0, "expanded central workfield preservation is exercised")
	for approach: Dictionary in [{"node": 2030, "stage": 2006}, {"node": 2031, "stage": 2005}]:
		var point := graph.get_point_position(approach.node)
		_check(point == graph.get_point_position(approach.stage) + Vector2(0, 28)
			and graph.are_points_connected(approach.stage, approach.node), "each battle stage has an exact connected rush endpoint")
		_check(built.zones.battle.bounds.has_point(point) and not graph.get_id_path(1, approach.node).is_empty()
			and not graph.get_id_path(approach.node, 1).is_empty(), "rush endpoint stays in its stage zone with a round trip")
		for work_node in content.activities.work.approaches:
			_check(point.distance_to(graph.get_point_position(int(work_node))) > 96.0,
				"rush endpoint remains clear of actual work approaches")
	for zone in ["battle", "forest", "meadow", "riverside", "outer_living"]:
		var resolved := Extension.stage(zone, graph, [], [], [1])
		_check(resolved.status == "ready" and built.bounds.has_point(resolved.position), zone + " stage is in bounds")
		_check(not graph.get_id_path(1, resolved.node_id).is_empty() and not graph.get_id_path(resolved.node_id, 1).is_empty(), zone + " has round trip")
		_check(FileAccess.file_exists(built.zones[zone].texture), zone + " candidate exists")
		_check(not Extension.zone_quiet(zone, [resolved.position], []), zone + " reservation blocks quiet")
		_check(not Extension.zone_quiet(zone, [], [zone]), zone + " activity blocks quiet")
		_check(Extension.zone_quiet(zone, [], []), zone + " is quiet when free")
		var reserved_stage := Rect2(resolved.position - Vector2.ONE, Vector2(2, 2))
		var alternate := Extension.stage(zone, graph, [], [reserved_stage], [1])
		_check(alternate.status == "ready" and alternate.node_id != resolved.node_id, zone + " selects alternate outside protected stage")
		if alternate.status == "ready":
			_check(Extension.stage(zone, graph, [resolved.position, alternate.position], [], [1]).status == "busy", zone + " waits when both occupied")
			var occupied := Extension.stage(zone, graph, [resolved.position], [], [1])
			if resolved.position.distance_to(alternate.position) < 96.0:
				_check(occupied.status == "busy", zone + " retains actor clearance across compact stages")
			else:
				_check(occupied.status == "ready" and occupied.node_id == alternate.node_id, zone + " selects a safely separated alternate")
	for walk_node in Extension.WALK_NODES:
		_check(graph.has_point(walk_node) and not graph.get_id_path(1, walk_node).is_empty(),
			"each promenade has a real walking route")
		for zone in built.zones.values():
			_check(walk_node not in zone.stage_nodes, "promenades do not reserve event stages")
	for walk_node in Extension.WALK_NODES:
		var route: PackedInt64Array = graph.get_id_path(1, walk_node)
		_check(not route.has(2005) and not route.has(2006), "daily routes avoid battle staging")
	# Life must circulate between destinations, not only reach them from home.
	# Closing the complete training branch must not isolate any nature/living stop.
	var battle_nodes := [2005, 2006, 2030, 2031]
	var living_nodes := [1, 2013, 2060, 2014, 2015, 2016, 2019, 2021, 2023,
		2026, 2027, 2028, 2029, 2042, 2044, 2045, 2046, 2047, 2048, 2049, 2050]
	for start: int in living_nodes:
		for destination: int in living_nodes:
			if start == destination:
				continue
			var route := graph.get_id_path(start, destination)
			_check(not route.is_empty(), "living destinations connect %d -> %d" % [start, destination])
			for battle_node: int in battle_nodes:
				_check(not route.has(battle_node), "living route avoids training branch %d -> %d" % [start, destination])
	for battle_node: int in battle_nodes:
		graph.set_point_disabled(battle_node, true)
	for start: int in living_nodes:
		for destination: int in living_nodes:
			_check(not graph.get_id_path(start, destination).is_empty(),
				"closed training branch preserves living circulation %d -> %d" % [start, destination])
	for battle_node: int in battle_nodes:
		graph.set_point_disabled(battle_node, false)
	graph.disconnect_points(1004, 2001)
	_check(not graph.get_id_path(1, 2016).is_empty(), "south entrance reaches outlying promenade")
	graph.connect_points(1004, 2001)
	graph.disconnect_points(2008, 2011)
	_check(not graph.get_id_path(1, 2016).is_empty(), "riverside provides alternate outlying access")
	_check(not Extension.zone_quiet("forest_marron", [], ["forest"]), "forest alias respects work")
	_check(not Extension.zone_quiet("unknown", [], []), "unknown quiet zone is never claimed")
	_check(not Extension.can_shrink([Vector2(2100, 250)], [], Rect2(0, 0, 1800, 810)), "outside actor delays shrink")
	_check(not Extension.can_shrink([], [Vector2(1850, 420)], Rect2(0, 0, 1800, 810)), "outside route delays shrink")
	_check(Extension.can_shrink([Vector2(1000, 400)], [], Rect2(0, 0, 1800, 810)), "shrink allowed after return")
	_check(Extension.can_shrink([Vector2(600, 1070)], [Vector2(700, 1070)], Extension.MapModes.BASE_BOUNDS),
		"expanded base workfield actors and routes may remain when shrinking")
	_check(Extension.can_shrink([Vector2(600, 1070)], [], Extension.MapModes.EAST_BOUNDS),
		"east mode also preserves expanded base workfield")
	_check(not Extension.can_shrink([Vector2(600, 1070)], [], Rect2(0, 0, 1440, 810)),
		"smaller requested bounds still reject expanded field actors")
	_check(not Extension.can_shrink([Vector2(1500, 1070)], [], Extension.MapModes.EAST_BOUNDS),
		"east target does not bypass central horizontal boundary")
	_check(not Extension.can_shrink([Vector2(600, 1120)], [], Extension.BOUNDS),
		"expanded base lower edge is still outside shrink-safe region")
	_check(not Extension.can_shrink([], [graph.get_point_position(2017)], Extension.MapModes.BASE_BOUNDS),
		"full-map node reservation prevents shrinking even inside expanded base")
	if failures == 0:
		print("IDLE EVENT MAP EXTENSION PASS")
	quit(1 if failures else 0)
