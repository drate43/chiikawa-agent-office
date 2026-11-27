extends SceneTree

const Extension := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const Graph := preload("res://scripts/idle_game/idle_route_graph.gd")
const SCENE := preload("res://scenes/idle_village.tscn")
const V2Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
const NEW_EDGES := [[2010, 2040], [2040, 2041], [2041, 2042], [2042, 2043],
	[2043, 2044], [2044, 2016], [2041, 2045], [2041, 2046], [2043, 2047], [2043, 2048], [2040, 2049], [2044, 2050]]
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("OUTER LOOP FAIL: " + message)


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var built: Dictionary = Extension.build(content)
	var graph: AStar2D = Graph.build(built.content.paths)
	_check(built.bounds == V2Layout.BOUNDS, "expanded bounds")
	for zone in ["east_walk", "southeast_rest"]:
		_check(FileAccess.file_exists(built.zones[zone].texture), zone + " texture exists")
		var first: Dictionary = Extension.stage(zone, graph, [], [], [1])
		var second: Dictionary = Extension.stage(zone, graph, [first.position], [], [1])
		_check(first.status == "ready" and second.status == "ready" and first.node_id != second.node_id, zone + " has two independent reachable stages")
		_check(not graph.get_id_path(first.node_id, 1).is_empty(), zone + " stage can return")
	for id in range(2040, 2051):
		_check(graph.has_point(id) and built.bounds.has_point(graph.get_point_position(id)), "new node exists inside bounds")
		_check(not graph.get_id_path(1, id).is_empty() and not graph.get_id_path(id, 1).is_empty(), "new node has round trip")
		var route := graph.get_id_path(1, id)
		_check(not route.has(2005) and not route.has(2006), "ordinary access avoids battle stage")
	for edge in NEW_EDGES:
		_check(graph.are_points_connected(edge[0], edge[1]), "new edge exists")
		var from := graph.get_point_position(edge[0])
		var to := graph.get_point_position(edge[1])
		for other: Array in built.content.paths.edges:
			if edge[0] in other or edge[1] in other:
				continue
			var intersection: Variant = Geometry2D.segment_intersects_segment(from, to, graph.get_point_position(int(other[0])), graph.get_point_position(int(other[1])))
			_check(intersection == null, "new roads do not cross unconnected roads")
	graph.disconnect_points(2040, 2041)
	_check(not graph.get_id_path(1, 2041).is_empty(), "outer loop survives east-side disconnection")
	graph.connect_points(2040, 2041)
	graph.disconnect_points(2043, 2044)
	_check(not graph.get_id_path(1, 2043).is_empty(), "outer loop survives south-side disconnection")
	var path := "/private/tmp/idle-outer-loop-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(village.set_map_mode("full"), "full mode enabled")
	for id in [2042, 2044]:
		_check(id in village.content.activities.event_walk.approaches, "new promenade is selectable as event_walk")
		_check(not village.path_graph.get_id_path(int(village.content.residents[0].home_node), id).is_empty(), "resident can reach promenade")
	var actor: Node2D = village.resident_nodes[0]
	var home_id := int(village.content.residents[0].home_node)
	for destination in [2049, 2050]:
		for target in [destination, home_id]:
			var route: PackedVector2Array = Graph.route(village.path_graph, actor.position, target, -1)
			_check(village._world_event_route_allowed("chiikawa", route), "route guard accepts trip to node %d" % target)
			var state: Dictionary = village.resident_states[0]
			state.action = "event_walk" if target == destination else "home"
			state.phase = "travel"
			state.goal_id = target
			state.goal = village.path_graph.get_point_position(target)
			state.route = route
			state.route_index = 0
			actor.play_action("walk", route[0] - actor.position)
			for step in range(1200):
				village._tick_resident(0, 0.25)
				if village.resident_states[0].phase == "act":
					break
			_check(village.resident_states[0].phase == "act" and actor.position.distance_to(village.path_graph.get_point_position(target)) <= 1.0,
				"resident walks to node %d using actual speed" % target)
			village.venue_visits.cancel("chiikawa")
	for id in [2042, 2044]:
		village.resident_nodes[0].position = village.path_graph.get_point_position(id)
		village.resident_states[0].recent_goal_ids.clear()
		_check(village._choose_goal_id(0, "event_walk", true) == id, "nearby resident selects actual new destination")
	_check(built.zones.east_walk.bounds.has_point(graph.get_point_position(2049)) and built.zones.southeast_rest.bounds.has_point(graph.get_point_position(2050)), "dedicated destinations lie inside their zones")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE OUTER LOOP: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
