extends "res://tests/test_idle_armor_requests_world.gd"


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var w := _spawn()
	w.environment_elapsed_offset = 180.0
	w._update_environment()
	for i in w.resident_nodes.size():
		var actor: Node2D = w.resident_nodes[i]
		var state: Dictionary = w.resident_states[i]
		for action in ["rest", "leisure", "look", "home", "walk"]:
			actor.play_action(action, Vector2.LEFT)
			_check(actor.sprite.animation == ("walk_W" if action == "walk" else "idle_W"),
				state.id + " upright on " + action)
		for phase in ["recover", "pair_wait", "dwell"]:
			state.phase = phase
			actor.play_action("sleep", Vector2.DOWN)
			w._tick_resident(i, STEP)
			_check(actor.sprite.animation == "idle_S", state.id + " drops a stale sleeping pose in " + phase)
		state.action = "rest"
		state.phase = "travel"
		state.night_mat_sleeping = true
		state.route = PackedVector2Array([actor.position])
		state.route_index = 0
		w._tick_resident(i, STEP)
		_check(not state.night_mat_sleeping and actor.sprite.animation.begins_with("idle_"),
			state.id + " cannot carry a sleeping pose to an ordinary stop")
		state.action = "home"
		state.phase = "act"
	w.environment_elapsed_offset = 560.0
	w._update_environment()
	for i in w.resident_nodes.size():
		var actor: Node2D = w.resident_nodes[i]
		var state: Dictionary = w.resident_states[i]
		_check(actor.visible and actor.sprite.animation != actor.sleep_animation(), state.id + " stays up before entering")
		state.phase = "travel"
		state.route = PackedVector2Array([actor.position])
		state.route_index = 0
		w._tick_resident(i, STEP)
		_check(not actor.visible and actor.sprite.animation != actor.sleep_animation(), state.id + " only sleeps in the room")
		w._finish_action(i)
		_check(actor.visible and actor.sprite.animation != actor.sleep_animation() and not actor.cue_label.visible,
			state.id + " leaves the room upright")
	_dispose(w)
	_dawn()
	print("SLEEP LOCATIONS: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _dawn() -> void:
	var w := _spawn()
	var actor: Node2D = w.resident_nodes[0]
	var state: Dictionary = w.resident_states[0]
	state.action = "rest"
	state.phase = "act"
	state.goal_id = int(w.content.activities.rest.sleep_bays[0])
	state.position = w.path_graph.get_point_position(state.goal_id)
	actor.position = state.position
	state.remaining = 5.0
	state.night_mat_sleeping = true
	actor.play_action("sleep", Vector2.DOWN)
	w.environment_elapsed_offset = 560.0
	w._tick_resident(0, STEP)
	_check(w._at_bedding(0) and not w._world_event_projection("X01").residents[0].available,
		"nighttime sleep cannot trigger a morning wake")
	w.environment_elapsed_offset = 60.0
	w.world_event_next_attempt = 10.0
	w._tick_resident(0, STEP)
	_check(w._world_event_projection("X01").residents[0].available and state.phase == "wake"
		and state.remaining == 2.0 and actor.current_action == "wake" and w.world_event_next_attempt == w.game_seconds,
		"dawn keeps a valid mat for the wake-up cue")
	actor.position += Vector2(9, 0)
	_check(not w._world_event_projection("X01").residents[0].available, "no wake on a nearby road")
	actor.position = state.position
	OS.set_environment("CHIIKAWA_WEATHER", "rain")
	_check(not w._world_event_projection("X01").residents[0].available, "no wake in the rain")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	for remaining in [0.0, 2.1]:
		state.remaining = remaining
		_check(not w._world_event_projection("X01").residents[0].available, "reject an invalid wake timer")
	state.remaining = 2.0
	state.night_mat_sleeping = false
	_check(not w._world_event_projection("X01").residents[0].available, "no wake without an existing mat")
	_dispose(w)
