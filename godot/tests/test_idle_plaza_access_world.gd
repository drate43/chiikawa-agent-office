extends "res://tests/test_idle_armor_requests_world.gd"

const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const FOOT_RADIUS := 8.0
const PASSER := 2


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE PLAZA ACCESS FAIL: " + message)


func _place(village: Node, index: int, node_id: int, phase: String = "recover") -> void:
	var state: Dictionary = village.resident_states[index]
	var actor: Node2D = village.resident_nodes[index]
	state.goal_id = node_id
	state.goal = village.path_graph.get_point_position(node_id)
	state.position = state.goal
	state.route = PackedVector2Array()
	state.remaining = 1000.0
	state.phase = phase
	actor.position = state.position
	actor.play_action("rest", Vector2.DOWN)
	actor.show()


func _check_graph(village: Node, mode: String) -> void:
	var graph: AStar2D = village.path_graph
	var main := graph.get_id_path(8, 15)
	var blockers: Array = village._exploration_blockers()
	_check(not main.is_empty(), mode + " west to east has a through route")
	for index in range(main.size() - 1):
		var first := graph.get_point_position(main[index])
		var second := graph.get_point_position(main[index + 1])
		_check(not blockers.any(func(rect: Rect2) -> bool:
			return PropLayout.segment_intersects_rect(first, second, rect.grow(FOOT_RADIUS))),
			"%s through edge %d→%d clears fixed facilities and houses" % [mode, main[index], main[index + 1]])
	var stops: Array = village.content.activities.friend.approaches 		+ village.content.live_activity_stations.testing.approaches 		+ village.content.live_activity_stations.reviewing.approaches
	stops += village.content.live_workstation.approaches
	var checked_stops := {}
	for id: int in stops:
		var termination := graph.get_point_connections(id)
		_check(not checked_stops.has(id) and termination.size() == 1 and not main.has(id),
			"%s stop %d is a distinct destination off transit" % [mode, id])
		checked_stops[id] = true
		var stop := graph.get_point_position(id)
		for start in [8, 15]:
			var approach := graph.get_id_path(start, id)
			for index in range(approach.size() - 1):
				var first := graph.get_point_position(approach[index])
				var second := graph.get_point_position(approach[index + 1])
				_check(not blockers.any(func(rect: Rect2) -> bool:
					return PropLayout.segment_intersects_rect(first, second, rect.grow(FOOT_RADIUS))),
					"%s stop %d has a clear approach edge %d→%d" % [mode, id, approach[index], approach[index + 1]])
		for index in range(main.size() - 1):
			var closest := Geometry2D.get_closest_point_to_segment(stop,
				graph.get_point_position(main[index]), graph.get_point_position(main[index + 1]))
			_check(stop.distance_to(closest) >= FOOT_RADIUS * 2.0,
				"%s stop %d leaves feet clear of through edge %d→%d" % [mode, id, main[index], main[index + 1]])
		for resident: Dictionary in village.content.residents:
			var home := int(resident.home_node)
			_check(not graph.get_id_path(home, id).is_empty() and not graph.get_id_path(id, home).is_empty(),
				"%s %s can walk between home and %d" % [mode, resident.id, id])


func _check_friend_route_at_ramen(village: Node) -> void:
	var graphic: Image = village.armor_hub.BOOTHS.ramen.get_image()
	if graphic.is_compressed():
		graphic.decompress()
	var bounds: Rect2 = village.armor_hub._booth_rects.ramen
	var graph: AStar2D = village.path_graph
	for stop: int in village.content.activities.friend.approaches:
		var path := graph.get_point_path(70, stop)
		for index in range(path.size() - 1):
			var first := path[index]
			var second := path[index + 1]
			var strides := int(ceil(first.distance_to(second)))
			var blocked := false
			for stride in range(strides + 1):
				var point := first.lerp(second, float(stride) / strides)
				for offset in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					var foot: Vector2 = point + offset * FOOT_RADIUS
					if bounds.has_point(foot):
						var pixel := Vector2i((foot - bounds.position) / bounds.size * Vector2(graphic.get_size()))
						blocked = blocked or graphic.get_pixelv(pixel).a >= 0.25
			_check(not blocked, "friend route %d edge %d stays outside visible ramen walls" % [stop, index])


func _check_passer(village: Node, occupants: Array, destination: String) -> void:
	_place(village, PASSER, 8)
	village._schedule_next_action(PASSER, "home")
	var minimum := INF
	var overlap := ""
	for _frame in range(200):
		var walker: Node2D = village.resident_nodes[PASSER]
		if village.resident_states[PASSER].phase == "act":
			break
		_tick(village, PASSER)
		for index: int in occupants:
			var occupant: Node2D = village.resident_nodes[index]
			minimum = minf(minimum, walker.position.distance_to(occupant.position))
			if overlap.is_empty() and walker.sprite_bounds().intersects(occupant.sprite_bounds()):
				overlap = "%s vs %s at %s and %s" % [walker.sprite_bounds(), occupant.sprite_bounds(), walker.position, occupant.position]
	_check(village.resident_states[PASSER].action == "home" and village.resident_states[PASSER].phase == "act",
		"ordinary walker completes the trip while " + destination + " is occupied")
	_check(is_finite(minimum) and minimum >= FOOT_RADIUS * 2.0 and overlap.is_empty(),
		"%s leaves bodies separate and feet at least 16px apart (minimum %.2fpx, overlap %s)" % [destination, minimum, overlap])
	print("IDLE PLAZA PASSTHROUGH %s: %.2fpx minimum" % [destination, minimum])


func _check_departure_crossing(village: Node) -> void:
	var opposing: int = village.resident_states.find_custom(func(state: Dictionary) -> bool: return state.id == "kurimanju")
	_place(village, opposing, 8)
	village._schedule_next_action(0, "home")
	for _step in range(7):
		_tick(village, 0)
	village._schedule_next_action(opposing, "home")
	var minimum := INF
	var crossing := Vector2.ZERO
	for _frame in range(240):
		village.game_seconds += STEP
		for index in [0, opposing]:
			if village.resident_states[index].phase != "act":
				village._tick_resident(index, STEP)
		var point: Vector2 = village.resident_nodes[0].position
		var gap: float = point.distance_to(village.resident_nodes[opposing].position)
		if gap < minimum:
			minimum = gap
			crossing = point
		if village.resident_states[0].phase == "act" and village.resident_states[opposing].phase == "act":
			break
	_check(village.resident_states[0].phase == "act" and village.resident_states[0].action == "home"
		and village.resident_states[opposing].phase == "act" and village.resident_states[opposing].action == "home",
		"a departing visitor and an opposing passer both finish their trips (%s at %s and %s at %s)" % [
			village.resident_states[0].phase, village.resident_nodes[0].position,
			village.resident_states[opposing].phase, village.resident_nodes[opposing].position])
	_check(minimum >= FOOT_RADIUS * 2.0 and minimum < 80.0,
		"departing visitor passes the opposing walker at a safe foot gap (minimum %.2fpx)" % minimum)
	print("IDLE PLAZA DEPARTURE CROSSING: %.2fpx minimum at %s" % [minimum, crossing])


func _check_friend() -> void:
	var village := _spawn()
	var researchers := [3, 4]
	var research_approaches: Array = village.content.live_activity_stations.researching.approaches
	var waiting_researcher: int = researchers[0]
	_place(village, waiting_researcher, int(research_approaches[0]))
	village.resident_nodes[waiting_researcher].play_live_state({"status": "working", "activity": "researching"})
	var session_researcher: int = researchers[1]
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.preferences["codex:plaza"] = session_researcher
	village.manager_seen["codex:plaza"] = "researching"
	_send_session(village, "researching", false)
	village._schedule_next_action(session_researcher)
	for _frame in range(300):
		if village.resident_states[session_researcher].phase == "live_act":
			_tick(village, session_researcher)
			break
		_tick(village, session_researcher)
	_check(village.resident_states[session_researcher].phase == "live_act"
		and int(village.resident_states[session_researcher].goal_id) == int(research_approaches[1])
		and village.resident_nodes[session_researcher].current_action == "live_researching",
		"an actual research session takes the second station while the first is occupied")
	_place(village, 0, 8, "dwell")
	_place(village, 1, 7, "dwell")
	village._request_pair(0, "friend")
	for _frame in range(250):
		if village.pair_session.is_empty() or village.pair_session.phase == "act":
			break
		village.game_seconds += STEP
		village._tick_pair_session(STEP)
	var graph: AStar2D = village.path_graph
	var arrived: bool = village.pair_session.get("phase") == "act"
	_check(arrived and village.resident_nodes[0].position.distance_to(graph.get_point_position(59)) <= 1.0
		and village.resident_nodes[1].position.distance_to(graph.get_point_position(60)) <= 1.0,
		"two friends walk to their dedicated standing spots with both research places occupied")
	if arrived:
		_check(not village.resident_nodes[0].sprite_bounds().intersects(village.resident_nodes[1].sprite_bounds()),
			"the two friends remain individually visible")
		for i in researchers.size():
			var researcher: int = researchers[i]
			for friend in [0, 1]:
				_check(not village.resident_nodes[researcher].sprite_bounds().intersects(village.resident_nodes[friend].sprite_bounds()),
					"the research pose at %d stays separate from friend %d" % [int(research_approaches[i]), friend])
		_check_passer(village, [0, 1], "friend")
		village._tick_pair_session(float(village.resident_states[0].remaining))
		_check(village.pair_metrics.completed == 1, "both friends finish the shared scene")
		_check_departure_crossing(village)
	_dispose(village)


func _send_session(village: Node, activity: String, completed: bool) -> void:
	village.live_sessions.on_session({"key": "codex:plaza", "provider": "codex", "sessionId": "plaza",
		"eventSequence": 2 if completed else 1, "lastEvent": "turn_completed" if completed else "turn_started",
		"lifecycle": "completed" if completed else "running", "currentActivity": activity, "connected": true,
		"taskProgress": {"startedAt": 1}})


func _check_live_activity(activity: String) -> void:
	var village := _spawn()
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.manager_seen["codex:plaza"] = activity
	_send_session(village, activity, false)
	village._schedule_next_action(0)
	for _frame in range(300):
		if village.resident_states[0].phase == "live_act":
			break
		_tick(village, 0)
	var state: Dictionary = village.resident_states[0]
	var station: Array = village.content.live_activity_stations[activity].approaches
	var graph: AStar2D = village.path_graph
	var arrived: bool = state.phase == "live_act" and station.any(func(id: float) -> bool: return int(id) == int(state.goal_id)) 		and village.resident_nodes[0].position.distance_to(graph.get_point_position(int(state.goal_id))) <= 1.0
	_check(arrived, "actual Provider %s reaches its own station (%s %d at %s)" % [
		activity, state.phase, state.goal_id, village.resident_nodes[0].position])
	if arrived:
		_check_passer(village, [0], activity)
		_send_session(village, activity, true)
		for _frame in range(100):
			if not village.live_requests.has(0):
				break
			_tick(village, 0)
		_check(not village.live_requests.has(0) and village.resident_states[0].action != "live",
			"Provider " + activity + " releases the resident back to village life")
		village._schedule_next_action(0, "home")
		_check(_arrive(village, 0, "home"), "resident walks home after " + activity)
	_dispose(village)


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _spawn()
	for mode in ["base", "east", "full"]:
		_check(village._apply_map_mode(mode), "map opens: " + mode)
		_check_graph(village, mode)
	_check_friend_route_at_ramen(village)
	_dispose(village)
	_check_friend()
	for activity in ["testing", "reviewing", "planning"]:
		_check_live_activity(activity)
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	print("IDLE PLAZA ACCESS WORLD: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
