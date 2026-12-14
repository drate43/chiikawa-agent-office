extends "res://tests/test_idle_resident_habits_world.gd"


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var w := _habit_world()
	var usagi := _index(w, "usagi")
	var friend := _index(w, "chiikawa")
	for index in w.resident_states.size():
		var actor: Node2D = w.resident_nodes[index]
		_place_for_habit(w, index, "rest")
		_check(String(actor.sprite.animation).begins_with("idle_"), actor.character_id + " has empty hands during ordinary rest")
		var state: Dictionary = w.resident_states[index]
		for action in ["rest", "event_walk", "meadow_rest", "river_lookout", "southeast_rest", "east_walk"]:
			state.action = action
			for option in Rules.choices(state, 0, 0, true):
				_check(option.key not in ["pudding_scoop", "parfait", "cake_fork", "rice_ball", "rice_plate", "apple_offer"],
					actor.character_id + " cannot produce food during " + action)
		state.phase = "recover"
	var kuri := _index(w, "kurimanju")
	_place_for_habit(w, kuri, "east_walk")
	_check(Rules.choices(w.resident_states[kuri], 0, 0, false).any(func(m): return m.key == "sausage_sip"),
		"Kurimanju still carries his own roadside snack")
	w.resident_states[kuri].phase = "recover"
	w.materials = 3
	_check(w.place_prop("snack_basket"), "a snack basket is available")
	_place_for_habit(w, usagi, "snack_basket")
	_place_for_habit(w, friend, "snack_basket", 1)
	w.pair_session = {"action": "snack_basket", "phase": "travel", "indices": [usagi, friend]}
	var peer: Node2D = w.resident_nodes[friend]
	var seat: Vector2 = peer.position
	peer.position = w.path_graph.get_point_position(53)
	_check(not w._food_pair_ready("snack_basket"), "a partner still on the road cannot start a meal")
	peer.position = seat
	w._start_pair(usagi, friend)
	_check(w._food_pair_ready("snack_basket"), "both residents reach their own seats")
	for i in [usagi, friend]:
		w.resident_nodes[i].show_cue("", 0.0)
	var habits: RefCounted = w.resident_habits
	habits.tick(w)
	w.game_seconds += Rules.MIN_IDLE_SECONDS + 0.1
	habits.tick(w)
	_check(habits._active.get("habit", {}).get("key") == "pudding_scoop", "Usagi scoops pudding only with company")
	peer.hide()
	habits.tick(w)
	w._tick_pair_session(0.1)
	_check(habits._active.is_empty() and w.pair_session.is_empty() and not w.discovered_scenes.has("snack_share"),
		"no invisible partner or completion after interruption")
	_dispose(w)
	print("IDLE CONTEXTUAL MEALS: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
