extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE LIVE ROUTES FAIL: " + message)


func _contains_id(approaches: Array, target: int) -> bool:
	for value in approaches:
		if int(value) == target:
			return true
	return false


func _run() -> void:
	var save_path := "/private/tmp/idle-live-routes-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	for activity in ["coding", "researching", "planning", "reviewing", "testing", "debugging"]:
		village.live_requests[0] = {"key": "fixture", "state": {"status": "working", "activity": activity}}
		var target: int = village._live_target_id(0)
		_check(_contains_id(village.content.live_activity_stations[activity].approaches, target),
			activity + " selects its planned station")
		_check(not village.path_graph.get_point_path(int(village.content.residents[0].home_node), target).is_empty(),
			activity + " is reachable on the village graph")
		village._start_live_route(0, target, false)
		_check(int(village.resident_states[0].goal_id) == target and village.resident_states[0].phase == "live_travel",
			activity + " starts a route to its station")
	village.live_requests[0] = {"key": "fixture", "state": {"status": "approval", "activity": "coding"}}
	_check(_contains_id(village.content.live_activity_stations.waiting.approaches, village._live_target_id(0)),
		"approval uses the waiting station regardless of the previous work activity")
	village.live_requests[0] = {"key": "fixture", "state": {"status": "working", "activity": "unknown"}}
	_check(_contains_id(village.content.live_workstation.approaches, village._live_target_id(0)),
		"unclassified work uses the neutral fallback station")
	var occupied: Dictionary = village.resident_states[1]
	occupied.goal_id = int(village.content.live_activity_stations.coding.approaches[0])
	village.resident_states[1] = occupied
	village.live_requests[0] = {"key": "fixture", "state": {"status": "working", "activity": "coding"}}
	var alternate_target: int = village._live_target_id(0)
	_check(alternate_target == int(village.content.live_activity_stations.coding.approaches[1]),
		"occupied first approach selects the other coding spot")
	village._start_live_route(0, alternate_target, false)
	occupied.goal_id = int(village.content.residents[1].home_node)
	village.resident_states[1] = occupied
	village.resident_nodes[0].position = village.path_graph.get_point_position(alternate_target)
	village._arrive_live_route(0)
	_check(village.resident_states[0].phase == "live_act" and int(village.resident_states[0].goal_id) == alternate_target,
		"a vacated neighboring spot does not restart the same activity route")
	village.live_requests[0].state.activity = "testing"
	village._start_live_route(0, alternate_target, false)
	village.live_requests[0].state.activity = "debugging"
	village._arrive_live_route(0)
	_check(_contains_id(village.content.live_activity_stations.debugging.approaches,
		int(village.resident_states[0].goal_id)), "a changed activity retargets on arrival")
	var reached: Vector2 = village.resident_states[0].goal
	village.resident_nodes[0].position = reached
	village.live_requests[0].state.activity = "researching"
	village._arrive_live_route(0)
	_check(village.resident_states[0].phase == "live_act" and village.resident_nodes[0].position == reached,
		"repeated activity changes do not send the resident chasing workstations forever")
	village.live_requests[0].state = {"status": "working", "activity": "coding", "text": "작업 중"}
	village.resident_nodes[0].position = village.path_graph.get_point_position(int(village.content.residents[0].home_node))
	village._start_live_route(0, alternate_target, false)
	var position_before: Vector2 = village.resident_nodes[0].position
	village._on_live_state(0, "fixture", {"status": "approval", "activity": "coding", "text": "승인 필요"})
	_check(village.resident_nodes[0].position == position_before, "approval does not teleport the resident")
	village._tick_live_travel(0, 30.0)
	_check(village.resident_states[0].live_route_activity == "waiting", "approval redirects at the next waypoint")
	village._on_live_release(0, "fixture", {"status": "completed", "text": "완료", "gesture": "idle"})
	if village.resident_states[0].phase == "live_travel":
		village._tick_live_travel(0, 30.0)
	_check(village.resident_states[0].phase == "live_react", "completion stops the pending route at a waypoint")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE LIVE ROUTES: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
