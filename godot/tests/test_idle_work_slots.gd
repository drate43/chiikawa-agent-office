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


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var work: Dictionary = content.activities.work
	var approaches: Array = work.approaches
	var visuals: Array = work.get("visual_slots", [])
	_check(visuals.size() == approaches.size(), "every work approach has its own visible prop")
	if visuals.size() != approaches.size():
		quit(1)
		return
	var save_path := "/private/tmp/idle-work-slots-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	for index in range(visuals.size()):
		var prop_position := _point(visuals[index])
		var approach_position: Vector2 = village.path_graph.get_point_position(int(approaches[index]))
		_check(prop_position.distance_to(approach_position) <= 40.0,
			"work prop is close enough to its actor approach")
		for other_index in range(index):
			_check(prop_position.distance_to(_point(visuals[other_index])) >= 110.0,
				"two work props are visibly separate")
	var original_states: Array[Dictionary] = village.resident_states.duplicate(true)
	for index in range(approaches.size()):
		village.resident_states[index].action = "work"
		village.resident_states[index].phase = "act"
		village.resident_states[index].goal_id = int(approaches[index])
	_check(village._choose_goal_id(2, "work", true) == -1 and village._choose_next_action(2) != "work",
		"the third resident chooses another activity while both work points are occupied")
	village.resident_states = original_states
	var simultaneous := 0
	var unsafe_crossings := 0
	var reservation_conflicts := 0
	for step in range(1200):
		village.tick_game(0.25)
		for index in range(village.resident_states.size()):
			for other_index in range(index):
				var current: Dictionary = village.resident_states[index]
				var other: Dictionary = village.resident_states[other_index]
				if current.action in ["work", "rest", "eat"] and current.action == other.action \
						and current.phase in ["travel", "act", "dwell"] and other.phase in ["travel", "act", "dwell"] \
						and int(current.goal_id) == int(other.goal_id):
					reservation_conflicts += 1
		var first: Dictionary = village.resident_states[0]
		var second: Dictionary = village.resident_states[1]
		if (first.action == "work" and first.phase == "act" and second.phase == "travel") \
				or (second.action == "work" and second.phase == "act" and first.phase == "travel"):
			if village.resident_nodes[0].position.distance_to(village.resident_nodes[1].position) < 65.0:
				unsafe_crossings += 1
		if first.action == "work" and second.action == "work" and first.phase == "act" and second.phase == "act":
			simultaneous += 1
			_check(int(first.goal_id) != int(second.goal_id), "simultaneous workers reserve different approaches")
			_check(village.resident_nodes[0].position.distance_to(village.resident_nodes[1].position) >= 100.0,
				"simultaneous workers keep separate body positions")
	_check(simultaneous > 0, "the two-worker case is exercised in five minutes")
	_check(unsafe_crossings == 0, "a departing resident does not cross through an active worker")
	_check(reservation_conflicts == 0, "three residents do not reserve the same solo activity point")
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
	village._start_live_route(worker_index, int(content.live_workstation.approaches[0]), false)
	_check(not worker.carrying_material and not worker.carried_material.visible,
		"a real session visit clears the virtual material prop")
	village.resident_states[worker_index].phase = "recover"
	village.resident_states[worker_index].remaining = 100.0
	village.work_trace_until[int(approaches[0])] = village.game_seconds + 0.25
	village.tick_game(0.5)
	_check(not village.work_trace_until.has(int(approaches[0])),
		"the visual work trace expires without changing game rewards")
	village.queue_free()
	DirAccess.remove_absolute(save_path)
	print("IDLE WORK SLOTS: %s, simultaneous_steps=%d, unsafe_crossings=%d" % [
		"PASS" if failures == 0 else "%d FAIL" % failures, simultaneous, unsafe_crossings])
	quit(0 if failures == 0 else 1)
