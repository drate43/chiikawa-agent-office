extends "res://tests/test_idle_exploration_world.gd"


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _spawn(61)
	var actor: Node2D = village.resident_nodes[0]
	var state: Dictionary = village.resident_states[0]
	_check(_until(village, func(): return state.phase == "explore_pause" and _off_node(village)), "normal walking arrival enters a contextual pause")
	_check(actor.current_action == "explore_look" and state.remaining >= 1.0 and state.remaining <= 4.5, "arrival uses directional idle and bounded dwell")
	var arrival: Vector2 = actor.position
	var before := [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]
	var duration: float = state.remaining
	actor.action_clock = 0.4
	_tick(village, 0.1)
	_check(actor.position == arrival and is_equal_approx(state.remaining, duration - 0.1), "pause remains at its real arrival position and counts down")
	_check(is_equal_approx(actor.action_clock, 0.4), "pause tick does not restart the idle animation")
	_check([village.materials, village.discovered_scenes, village.journal.entry_count()] == before, "looking grants no materials album or journal rewards")
	observations.append({"case": "arrival", "interest": state.exploration_interest, "duration": duration, "animation": actor.sprite.animation})

	# Controlled perception fixture: an isolated nearby resident is the only subject.
	village.content.activities = {}
	actor.position = Vector2(710, 480)
	for other in range(1, village.resident_nodes.size()):
		village.resident_nodes[other].position = Vector2(1300, 1000)
	village.resident_nodes[1].position = Vector2(680, 480)
	village._begin_exploration_pause(0)
	_check(state.exploration_interest == "resident:hachiware" and actor.sprite.animation == "idle_W", "visible friend to the left receives a west-facing look")
	village.resident_nodes[1].position = Vector2(710, 450)
	village._begin_exploration_pause(0)
	_check(actor.sprite.animation == "idle_N", "friend above receives a north-facing look")
	village.resident_nodes[1].visible = false
	actor.play_action("walk", Vector2.RIGHT)
	village._begin_exploration_pause(0)
	_check(state.exploration_interest == "heading" and actor.sprite.animation == "idle_E", "without a visible subject the incoming heading is preserved")

	# The same two nearby activity locations expose the existing preference data.
	village.content.activities = {"rest": {"goal": [680, 480]}, "eat": {"goal": [740, 480]}}
	var selected := {}
	var original: Dictionary = village.content.residents[0].duplicate(true)
	for preference in ["rest", "eat"]:
		village.content.residents[0].preference = preference
		village._begin_exploration_pause(0)
		selected[preference] = state.exploration_interest
	_check(selected.rest == "place:rest" and selected.eat == "place:eat", "existing preference changes attention between equally near real places")
	village.content.residents[0] = original
	var durations := {}
	for visits in range(8):
		state.visits = visits
		village._begin_exploration_pause(0)
		durations[snappedf(state.remaining, 0.01)] = true
	_check(durations.size() > 1, "successive visits have different bounded pause durations")
	village.content.residents[0].preference = "work"
	village._begin_exploration_pause(0)
	var short_pause: float = state.remaining
	village.content.residents[0].preference = "rest"
	village._begin_exploration_pause(0)
	_check(state.remaining > short_pause, "rest preference uses longer dwell than the existing work preference")
	_dispose(village)

	village = _spawn(2015)
	state = village.resident_states[0]
	_check(_until(village, func(): return state.phase == "explore_pause" and _off_node(village)), "river arrival also selects a contextual pause")
	_check(String(state.exploration_interest).begins_with("view:") or String(state.exploration_interest).begins_with("place:"), "river pause targets an actual nearby map feature")
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.preferences["codex:exploration-fixture"] = 0
	village.live_sessions.on_session(_record(1, "running"))
	_tick(village)
	_check(state.phase == "explore_exit" or state.phase.begins_with("live_"), "actual AI task preempts contextual dwell immediately")
	_dispose(village)

	village = _spawn(61)
	village.content.activities = {}
	for resident_actor in village.resident_nodes:
		resident_actor.visible = false
	for index in village.resident_nodes.size():
		var resident_actor: Node2D = village.resident_nodes[index]
		var resident_state: Dictionary = village.resident_states[index]
		resident_actor.visible = true
		resident_actor.position = Vector2(710, 480)
		resident_state.exploration_choices = 1
		var facings := []
		for direction: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			resident_actor.play_action("walk", direction)
			village._begin_exploration_pause(index)
			facings.append(String(resident_actor.sprite.animation))
		_check(facings == ["idle_N", "idle_E", "idle_S", "idle_W"],
			"all four incoming headings survive pause for " + String(resident_state.id))
		observations.append({"case": "cast_headings", "resident": resident_state.id, "animations": facings})
		resident_actor.visible = false
	_dispose(village)

	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	var failures := checks.filter(func(check: Dictionary): return not check.ok)
	var path := "/private/tmp/idle-exploration-pause-%d.json" % OS.get_process_id()
	var report := FileAccess.open(path, FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "observations": observations, "passed": checks.size() - failures.size(), "total": checks.size()}, "\t"))
	report.close()
	print("IDLE EXPLORATION PAUSE: %s (%d/%d); report=%s" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size(), path])
	quit(0 if failures.is_empty() else 1)
