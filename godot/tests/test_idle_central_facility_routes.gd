extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const FACILITY_EDGES := [[77, 5406], [5406, 42], [8, 5501], [43, 44], [43, 5501], [5501, 95], [95, 45], [95, 46], [15, 1805]]
const STEP := 0.1
const FOOT_CLEARANCE := 8.0

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("CENTRAL FACILITY ROUTES FAIL: " + message)


func _place(village: Node, index: int, node_id: int, phase: String = "recover") -> void:
	var state: Dictionary = village.resident_states[index]
	village.venue_visits.cancel(state.id)
	village.resident_nodes[index].show()
	state.action = "home"
	state.phase = phase
	state.goal_id = node_id
	state.remaining = 1000.0
	state.position = village.path_graph.get_point_position(node_id)
	village.resident_nodes[index].position = state.position


func _check_graph(village: Node, mode: String) -> void:
	var graph: AStar2D = village.path_graph
	var blockers: Array = village._exploration_blockers()
	var shop: Dictionary = village.armor_hub.anchors.pochette
	for edge in FACILITY_EDGES:
		var first := graph.get_point_position(edge[0])
		var second := graph.get_point_position(edge[1])
		var clear := not blockers.any(func(rect: Rect2) -> bool:
			return PropLayout.segment_intersects_rect(first, second, rect.grow(FOOT_CLEARANCE)))
		_check(graph.are_points_connected(edge[0], edge[1]) and clear,
			"%s approach %s clears every house and facility by 8px" % [mode, edge])
	_check(not graph.are_points_connected(10, 42), "%s shop approach bypasses the Kani house" % mode)
	_check(graph.get_point_connections(42).size() == 1, "%s shop stop is separate from through traffic" % mode)
	_check(shop.entrance == Vector2(1066, 278) and graph.get_point_position(1805).distance_to(shop.entrance) >= 65.0,
		"%s regular visitors and event guests have separate approach positions" % mode)
	_check(village._point(village.content.activities.rain_shelter.goal) == Vector2(610, 178)
		and village.content.activities.rain_shelter.approaches.map(func(id: float) -> int: return int(id)) == [45, 46], "%s rain uses the new shade" % mode)
	for resident: Dictionary in village.content.residents:
		for destination in [42, 45, 46, 1805]:
			_check(not graph.get_id_path(int(resident.home_node), destination).is_empty(),
				"%s %s can reach facility %d from home" % [mode, resident.id, destination])


func _walk_until(village: Node, index: int, action: String) -> bool:
	for _step in 320:
		var state: Dictionary = village.resident_states[index]
		if state.action != action:
			return false
		if state.phase == "act":
			return true
		village.game_seconds += STEP
		village._tick_resident(index, STEP)
	return false


func _check_pochette_visit(village: Node) -> void:
	var index := 0
	_check(village.request_armor_visit(index, "pochette"), "regular request is accepted")
	village._schedule_next_action(index)
	var arrived := _walk_until(village, index, "pochette_visit")
	_check(arrived and village.resident_nodes[index].position.distance_to(Vector2(1066, 278)) <= 1.0,
		"regular visitor walks to the new shop entrance: %s at %s" % [village.resident_states[index].phase, village.resident_nodes[index].position])
	if not arrived:
		return
	_check(village.resident_nodes[index].visible and village.venue_visits.snapshot().has("chiikawa"),
		"the outdoor shopper remains visible while the stall is reserved")
	var history: Array = village.armor_requests.recent_entries()
	_check(history.is_empty(), "walk and arrival do not complete the visit")
	var duration: float = village.resident_states[index].remaining
	village.game_seconds += duration
	village._tick_resident(index, duration)
	history = village.armor_requests.recent_entries()
	_check(history.size() == 1 and history[0].status == "completed", "shop visit completes through the activity")
	village._schedule_next_action(index, "home")
	_check(_walk_until(village, index, "home")
		and village.resident_nodes[index].position.distance_to(Vector2(135, 560)) <= 1.0, "visitor can walk home from the shop")


func _check_crossing(village: Node) -> void:
	var outbound := 0
	var inbound := 1
	_place(village, outbound, 45)
	_place(village, inbound, 43)
	village._schedule_next_action(outbound, "home")
	village._schedule_next_action(inbound, "rain_shelter")
	var minimum := INF
	for _step in 320:
		village.game_seconds += STEP
		for index in [outbound, inbound]:
			if village.resident_states[index].phase != "act":
				village._tick_resident(index, STEP)
		minimum = minf(minimum, village.CharacterEngine.foot_position(village.resident_nodes[outbound]).distance_to(
			village.CharacterEngine.foot_position(village.resident_nodes[inbound])))
		if village.resident_states[outbound].phase == "act" and village.resident_states[inbound].phase == "act":
			break
	_check(village.resident_states[outbound].phase == "act" and village.resident_states[outbound].action == "home"
		and village.resident_states[inbound].phase == "act" and village.resident_states[inbound].action == "rain_shelter",
		"opposed trips reach home and the shade")
	print("CENTRAL FACILITY OPPOSING TRIPS: minimum foot gap %.2fpx" % minimum)
	_check(is_finite(minimum) and minimum >= FOOT_CLEARANCE * 2.0 and minimum < 65.0,
		"opposed trips keep 16px of foot clearance (minimum %.2f)" % minimum)


func _check_shade_pair(village: Node) -> void:
	var first := 0
	var second := 1
	_place(village, first, 8, "dwell")
	_place(village, second, 7, "dwell")
	village.restoration_stage = village.content.restoration.stage_costs.size()
	village._request_pair(first, "shared_shade")
	_check(village.pair_session.get("indices") == [first, second], "shade recruits two available neighbors")
	var minimum := INF
	for _step in 600:
		if village.pair_session.is_empty() or village.pair_session.phase == "act":
			break
		village.game_seconds += STEP
		village._tick_pair_session(STEP)
		minimum = minf(minimum, village.resident_nodes[first].position.distance_to(village.resident_nodes[second].position))
	_check(village.pair_session.get("phase") == "act"
		and village.resident_nodes[first].position == Vector2(565, 228)
		and village.resident_nodes[second].position == Vector2(655, 228),
		"shade pair walks to both designated seats and settles together")
	print("CENTRAL FACILITY SHADE PAIR: minimum foot gap %.2fpx" % minimum)
	_check(is_finite(minimum) and minimum >= FOOT_CLEARANCE * 2.0,
		"paired approach keeps 16px foot clearance (minimum %.2f)" % minimum)
	if village.pair_session.get("phase") == "act":
		village._tick_pair_session(float(village.resident_states[first].remaining))
	_check(village.pair_metrics.completed == 1 and village.discovered_scenes.has("shared_shade"),
		"observing the finished shade visit records the scene")


func _run() -> void:
	var path := "/private/tmp/idle-central-facility-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.settings_path = path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.observing_enabled = true
	village.window_lifecycle.focused = true
	village.game_seconds = 150.0
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for mode in ["base", "east", "full"]:
		_check(village._apply_map_mode(mode), "map opens: " + mode)
		_check_graph(village, mode)
	for index in village.resident_states.size():
		_place(village, index, int(village.content.residents[index].home_node))
	village.pair_session.clear()
	village.pair_action = ""
	_check_pochette_visit(village)
	_check_shade_pair(village)
	_check_crossing(village)
	village.free()
	for suffix in ["", ".cfg", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("CENTRAL FACILITY ROUTES: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
