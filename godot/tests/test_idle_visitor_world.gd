extends "res://tests/test_idle_armor_requests_world.gd"

const Layout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const Feet := preload("res://scripts/idle_game/idle_character_engine.gd")
const Terrain := preload("res://scripts/idle_game/idle_open_ground.gd")


func _run() -> void:
	for mode: String in ["base", "east", "full"]:
		var world := _spawn()
		_check(world.set_map_mode(mode), mode + " loads")
		world.game_seconds = 90.0
		world._tick_visitor(0.1)
		_check(not world.visitor_node.visible, "a resident cannot also appear as a visitor")
		_check(world.remove_resident("kurimanju"), "Kurimanju can leave the roster")
		_check_visit(world, mode)
		if mode == "full":
			world.game_seconds = world.visitor_next_at
			_check_passing(world)
		_dispose(world)
	print("IDLE VISITOR WORLD: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _check_visit(world: Node, mode: String) -> void:
	var graph: AStar2D = world.path_graph
	var guest: Node2D = world.visitor_node
	var entrance := graph.get_point_position(int(world.roster_catalog.kurimanju.home_node))
	var resident: Node2D = world.resident_nodes[0]
	var home := resident.position
	resident.position = entrance
	world._tick_visitor(0.1)
	_check(not guest.visible, mode + " visitor waits until the entrance clears")
	resident.position = home
	world._tick_visitor(0.1)
	var path: PackedVector2Array = world.visitor_state.route
	_check(guest.visible and path[0] == entrance, mode + " uses the visitor's own entrance")
	var margin := INF
	for id in graph.get_point_ids():
		for other in graph.get_point_connections(id):
			var nearest := Geometry2D.get_closest_point_to_segment(path[-1], graph.get_point_position(id),
				graph.get_point_position(other))
			margin = minf(margin, nearest.distance_to(path[-1]))
	var on_lawn: bool = Terrain.map_features(mode).areas.any(func(area: Dictionary) -> bool:
		return area.id == "ramen" and Rect2(area.center - area.size / 2.0, area.size).has_point(path[-1]))
	_check(margin >= 40.0 and on_lawn,
		"%s meal is near the ramen shop and off all roads (%.1fpx)" % [mode, margin])
	var blockers: Array = world._walking_context(-1, false).blockers
	for stop: int in world.content.activities.rest.sleep_bays:
		blockers.append(Rect2(graph.get_point_position(stop) - Vector2(75, 68), Vector2(150, 90)))
	for i in range(1, path.size()):
		_check(not blockers.any(func(rect: Rect2) -> bool:
			return Layout.segment_intersects_rect(path[i - 1], path[i], rect.grow(world.EXPLORE_RADIUS))),
			"%s leg %s→%s clears buildings, reserved seats, props and sleeping mats" % [mode, path[i - 1], path[i]])
	var crossing := path[path.size() / 2]
	resident.position = crossing
	for i in 40:
		world._tick_visitor(0.1)
	_check(world.visitor_state.phase == "arriving" and guest.position.distance_to(crossing) >= 24.0,
		mode + " visitor yields on the approach")
	resident.position = home
	var stopped := 0
	for i in 500:
		world._tick_visitor(0.1)
		if world.visitor_state.phase == "visiting":
			stopped += 1
		if world.visitor_state.phase == "done":
			break
	_check(absi(stopped - 300) <= 1, mode + " keeps the 30 second visit")
	_check(not guest.visible and guest.position == entrance, mode + " walks back to the entrance")


func _check_passing(world: Node) -> void:
	const DELTA := 1.0 / 60.0
	var graph: AStar2D = world.path_graph
	var resident: Node2D = world.resident_nodes[0]
	var state: Dictionary = world.resident_states[0]
	resident.position = graph.get_point_position(35)
	state.merge({"phase": "travel", "action": "rest", "position": resident.position, "goal_id": 47,
		"goal": graph.get_point_position(47), "route": graph.get_point_path(35, 47), "route_index": 1,
		"last_rest_at": world.game_seconds, "last_meal_at": world.game_seconds}, true)
	resident.play_action("walk", resident.position.direction_to(state.route[1]))
	var nearest := INF
	for frame in 720:
		world.tick_game(DELTA)
		nearest = minf(nearest, Feet.foot_position(resident).distance_to(world.visitor_node.position))
		if state.phase == "act" and world.visitor_state.phase == "visiting":
			break
	_check(state.phase == "act" and state.goal_id == 47 and world.visitor_state.phase == "visiting",
		"both walkers pass on the narrow road and arrive at their own destinations")
	_check(nearest >= 24.0, "oncoming walkers keep their feet separated (%.1fpx)" % nearest)
