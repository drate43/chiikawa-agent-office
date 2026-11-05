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
	var simultaneous := 0
	var unsafe_crossings := 0
	for step in range(1200):
		village.tick_game(0.25)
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
	village.queue_free()
	DirAccess.remove_absolute(save_path)
	print("IDLE WORK SLOTS: %s, simultaneous_steps=%d, unsafe_crossings=%d" % [
		"PASS" if failures == 0 else "%d FAIL" % failures, simultaneous, unsafe_crossings])
	quit(0 if failures == 0 else 1)
