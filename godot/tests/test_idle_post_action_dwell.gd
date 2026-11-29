extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE POST ACTION DWELL FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-post-action-dwell-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.settings_path = save_path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.tick_game(600.0)
	var dwell_count := 0
	for entry: Dictionary in village.activity_log:
		if entry.action != "dwell":
			continue
		dwell_count += 1
		_check(entry.after_action in ["rest", "eat"], "only safe rest and meal spots hold a resident")
		_check(float(entry.duration) >= 2.0 and float(entry.duration) <= 4.0,
			"the local pause lasts two to four seconds")
	_check(dwell_count >= 2, "natural ten-minute play contains completed local pauses")
	# Give the independent transition case a fresh scene without active assignments.
	village.free()
	DirAccess.remove_absolute(save_path)
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	village = SCENE.instantiate()
	village.save_path = save_path + ".transitions"
	village.settings_path = save_path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var before_materials: int = village.materials
	var actor = village.resident_nodes[0]
	var state: Dictionary = village.resident_states[0]
	state.action = "rest"
	state.phase = "act"
	state.remaining = 0.0
	state.goal_id = int(village.content.activities.rest.approaches[0])
	village.resident_states[0] = state
	actor.position = village.path_graph.get_point_position(int(state.goal_id))
	actor.play_action("rest", Vector2.DOWN)
	var rest_animation: String = actor.sprite.animation
	village._tick_resident(0, 0.25)
	_check(village.resident_states[0].phase == "dwell", "rest completion enters a local pause")
	_check(actor.sprite.animation != rest_animation, "rest changes into the existing look clip during the pause")
	var after_action_scenes: Dictionary = village.discovered_scenes.duplicate(true)
	village._tick_resident(0, 0.25)
	_check(village.materials == before_materials and village.discovered_scenes == after_action_scenes,
		"the pause adds no virtual materials or album entries")
	village.live_requests[0] = {"key": "test-live", "state": {}}
	village._tick_resident(0, 0.25)
	_check(village.resident_states[0].phase == "live_travel", "a live request interrupts the local pause immediately")
	village.live_requests.clear()
	state = village.resident_states[0]
	state.action = "rest"
	state.phase = "dwell"
	state.remaining = 3.0
	village.resident_states[0] = state
	var other: Dictionary = village.resident_states[1]
	other.action = "rest"
	other.phase = "act"
	other.remaining = 5.0
	village.resident_states[1] = other
	village.pair_session.clear()
	village.pair_action = ""
	for index in range(2, village.resident_states.size()):
		village.resident_states[index].phase = "travel"
	state.last_meal_at = -300.0
	village._request_pair(1, "friend")
	_check(village.pair_session.is_empty(), "urgent hunger prevents a dwell invitation")
	state.last_meal_at = village.game_seconds
	village._request_pair(1, "friend")
	_check(not village.pair_session.is_empty() and bool(village.pair_session.ready.get(0, false)),
		"a resting resident accepts a friend invitation without waiting out the pause")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path + ".transitions")
	print("IDLE POST ACTION DWELL: %s, pauses=%d" % ["PASS" if failures == 0 else "%d FAIL" % failures, dwell_count])
	quit(0 if failures == 0 else 1)
