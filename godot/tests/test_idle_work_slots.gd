extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE WORK SLOTS FAIL: " + message)


func _point(pair: Array) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1]))


func _check_work_approach(village: Node, approaches: Array) -> void:
	var actor: Node2D = village.resident_nodes[0]
	var original := actor.position
	for counter: int in village.content.live_manager.approaches:
		var origin: Vector2 = village.path_graph.get_point_position(counter)
		actor.position = origin
		for plot: int in approaches:
			var road: PackedVector2Array = village.path_graph.get_point_path(counter, plot)
			road.remove_at(0)
			var route: PackedVector2Array = village._walking_route(0, road)
			var previous := origin
			var nearest := INF
			for point in route:
				for other: int in approaches:
					if other != plot:
						var foot: Vector2 = village.path_graph.get_point_position(other)
						nearest = minf(nearest, foot.distance_to(Geometry2D.get_closest_point_to_segment(foot, previous, point)))
				previous = point
			_check(not route.is_empty() and route[-1] == village.path_graph.get_point_position(plot) and nearest >= 64.99,
				"counter %d to work plot %d clears other workers by %.2f px" % [counter, plot, nearest])
	actor.position = original


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var work: Dictionary = content.activities.work
	var approaches: Array = work.approaches
	var visuals: Array = work.get("visual_slots", [])
	_check(approaches.size() == 8, "expanded field has eight reservable plots")
	_check(visuals.size() == approaches.size(), "every work approach has its own visible prop")
	if visuals.size() != approaches.size():
		quit(1)
		return
	var save_path := "/private/tmp/idle-work-slots-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(work.field_tufts.size() >= visuals.size() * 4, "loose ground grass is independent of work reservations")
	for index in range(visuals.size()):
		var prop_position := _point(village.content.activities.work.visual_slots[index])
		var approach_position: Vector2 = village.path_graph.get_point_position(int(approaches[index]))
		_check(prop_position.distance_to(approach_position) <= 40.0,
			"work prop is close enough to its actor approach")
		for other_index in range(index):
			var other_approach: Vector2 = village.path_graph.get_point_position(int(approaches[other_index]))
			_check(approach_position.distance_to(other_approach) >= 110.0,
				"workers keep physical spacing without a visible grass grid")
			_check(prop_position.distance_to(_point(visuals[other_index])) >= 50.0,
				"harvest targets stay visually distinct")
	var original_states: Array[Dictionary] = village.resident_states.duplicate(true)
	for index in range(approaches.size()):
		village.resident_states[index].action = "work"
		village.resident_states[index].phase = "act"
		village.resident_states[index].goal_id = int(approaches[index])
	# Probe a new applicant without excluding any of the eight assigned workers.
	var applicant: Dictionary = original_states[0].duplicate(true)
	village.resident_states.append(applicant)
	_check(village._choose_goal_id(village.resident_states.size() - 1, "work", true) == -1,
		"a ninth applicant cannot take an already assigned plot")
	village.resident_states = original_states
	var simultaneous := 0
	var unsafe_crossings := 0
	var reservation_conflicts := 0
	var minimum_work_clearance := INF
	var pending_departures := {}
	var departed_slots := {}
	for step in range(1200):
		for index in village.resident_states.size():
			var state: Dictionary = village.resident_states[index]
			if state.action == "work" and state.phase == "act":
				pending_departures[index] = {"slot": int(state.goal_id), "work_visits": state.work_visits}
		village.tick_game(0.25)
		for index in pending_departures.keys():
			var previous: Dictionary = pending_departures[index]
			var state: Dictionary = village.resident_states[index]
			var work_place: Vector2 = village.path_graph.get_point_position(previous.slot)
			if state.work_visits > previous.work_visits and village.resident_nodes[index].position.distance_to(work_place) > 15.0:
				departed_slots[previous.slot] = true
				pending_departures.erase(index)
		for index in range(village.resident_states.size()):
			for other_index in range(index):
				var current: Dictionary = village.resident_states[index]
				var other: Dictionary = village.resident_states[other_index]
				if current.action in ["work", "rest", "eat"] and current.action == other.action \
						and current.phase in ["travel", "act", "dwell"] and other.phase in ["travel", "act", "dwell"] \
						and int(current.goal_id) == int(other.goal_id):
					reservation_conflicts += 1
				var current_work: bool = current.action == "work" and current.phase == "act"
				var other_work: bool = other.action == "work" and other.phase == "act"
				if current_work and other_work:
					simultaneous += 1
					_check(int(current.goal_id) != int(other.goal_id), "simultaneous workers reserve different approaches")
					_check(village.resident_nodes[index].position.distance_to(village.resident_nodes[other_index].position) >= 100.0,
						"simultaneous workers keep separate body positions")
				if (current_work and other.phase == "travel") or (other_work and current.phase == "travel"):
					var distance: float = village.resident_nodes[index].position.distance_to(village.resident_nodes[other_index].position)
					minimum_work_clearance = minf(minimum_work_clearance, distance)
					if distance < 65.0:
						unsafe_crossings += 1
	_check(simultaneous > 0, "two occupied work points are exercised across the full roster in five minutes")
	_check(unsafe_crossings == 0, "travel stays at least 65 px from active workers; closest %.2f px" % minimum_work_clearance)
	_check(departed_slots.size() >= 2, "multiple work points are reached, completed and departed in ordinary play")
	_check(reservation_conflicts == 0, "no residents reserve the same solo activity point")
	_check_work_approach(village, approaches)
	for index in range(village.resident_states.size()):
		village.resident_states[index].phase = "recover"
		village.resident_states[index].remaining = 100.0
	var worker_index: int = village.resident_states.size() - 1
	var worker: Node2D = village.resident_nodes[worker_index]
	village.resident_states[worker_index].action = "work"
	village.resident_states[worker_index].goal_id = int(approaches[0])
	village._finish_action(worker_index)
	worker.play_action("walk", Vector2.LEFT)
	_check(worker.carrying_material and worker.carried_material.visible
		and worker.carried_material.position.x < 0.0,
		"a completed worker carries the existing weed art on the next walk")
	_check(village.work_trace_until.has(int(approaches[0])),
		"finished work leaves a temporary trace at its approach")
	village.live_requests[worker_index] = {"key": "fixture-worker", "state": {"status": "working", "activity": "coding"}}
	village._start_live_route(worker_index, int(content.live_workstation.approaches[0]), false)
	_check(not worker.carrying_material and not worker.carried_material.visible,
		"a real session visit clears the virtual material prop")
	village.live_requests.erase(worker_index)
	village.resident_states[worker_index].phase = "recover"
	village.resident_states[worker_index].remaining = 100.0
	village.work_trace_until[int(approaches[0])] = village.game_seconds + 0.25
	village.tick_game(0.5)
	_check(not village.work_trace_until.has(int(approaches[0])),
		"the visual work trace expires without changing game rewards")
	village.queue_free()
	DirAccess.remove_absolute(save_path)
	print("IDLE WORK SLOTS: %s, simultaneous_steps=%d, unsafe_crossings=%d, closest_work_clearance=%.2f px" % [
		"PASS" if failures == 0 else "%d FAIL" % failures, simultaneous, unsafe_crossings, minimum_work_clearance])
	quit(0 if failures == 0 else 1)
