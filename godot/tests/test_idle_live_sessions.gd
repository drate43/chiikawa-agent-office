extends SceneTree

const Sessions := preload("res://scripts/idle_game/idle_live_sessions.gd")
var failures := 0
var releases: Array[Dictionary] = []

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func record(id: String, sequence: int, event: String = "tool_started", lifecycle: String = "running") -> Dictionary:
	return {"key": "codex:" + id, "provider": "codex", "eventSequence": sequence,
		"lastEvent": event, "lifecycle": lifecycle, "currentActivity": "coding", "connected": true}

func _initialize() -> void:
	var sessions := Sessions.new()
	root.add_child(sessions)
	sessions.configure(2)
	sessions.release_requested.connect(func(slot, key, state): releases.append({"slot": slot, "key": key, "state": state}))
	sessions.on_connection(true)
	sessions.on_snapshot([])
	for id in ["a", "b", "c", "d"]:
		sessions.on_session(record(id, 1))
	check(sessions.slots.size() == 1 and sessions.queue == ["codex:b", "codex:c", "codex:d"], "one lease and ordered queue")
	sessions.on_session(record("d", 2, "approval"))
	sessions.on_session(record("d", 2, "approval"))
	sessions.on_session(record("d", 1))
	check(sessions.queue == ["codex:d", "codex:b", "codex:c"], "attention priority coalesces the same session")
	for sequence in range(2, 22):
		sessions.on_session(record("b", sequence))
		sessions.on_session(record("a", sequence))
	check(sessions.queue == ["codex:d", "codex:b", "codex:c"],
		"arrival order survives chatty tools and the resident in transit does not reserve a second visit")
	check(sessions.history_for("codex:a").size() == 20 and sessions.records["codex:b"].eventSequence == 21,
		"presentation coalescing preserves the latest facts and bounded history")
	sessions.on_session(record("e", 1))
	sessions.on_snapshot(["codex:a", "codex:b", "codex:c", "codex:d"])
	for id in ["a", "b", "c", "d"]:
		sessions.on_session(sessions.records["codex:" + id])
	check(sessions.queue == ["codex:d", "codex:b", "codex:c"] and not sessions.records["codex:e"].connected,
		"a missing snapshot key is retired before it can borrow a resident")
	var before := sessions.records.duplicate(true)
	var expected_slots := [0, 1, 0, 1]
	var visit_index := 0
	for expected in ["codex:a", "codex:d", "codex:b", "codex:c"]:
		var slot: int = sessions.slots.keys()[0]
		check(slot == expected_slots[visit_index], "new keys alternate, returning keys retain affinity")
		visit_index += 1
		check(sessions.slots[slot].key == expected, "visit order " + expected)
		sessions.actor_ready(slot, expected)
		sessions.presentation_finished(slot, expected)
		check(not releases.back().state.terminal and sessions.records == before, "presentation return preserves Provider facts")
		sessions.actor_released(slot, expected)
	check(sessions.slots.is_empty() and sessions.queue.is_empty(), "all events presented exactly once")
	sessions.on_session(record("a", 22))
	for sequence in range(22, 122):
		sessions.on_session(record("b", sequence))
	check(sessions.queue == ["codex:b"] and sessions.records["codex:b"].eventSequence == 121,
		"frequent working updates coalesce without changing the latest fact")
	var current_slot: int = sessions.slots.keys()[0]
	sessions.presentation_finished(current_slot, "codex:a")
	sessions.on_session(record("a", 23, "tool_completed"))
	check(sessions.queue == ["codex:b"] and sessions.records["codex:a"].eventSequence == 23,
		"tool updates during the return do not immediately call the resident back")
	sessions.actor_released(current_slot, "codex:a")
	current_slot = sessions.slots.keys()[0]
	sessions.presentation_finished(current_slot, "codex:b")
	sessions.actor_released(current_slot, "codex:b")
	sessions.on_connection(false)
	sessions.on_connection(true)
	sessions.on_snapshot(["codex:a"])
	sessions.on_session(record("a", 1))
	check(sessions.slots.is_empty(), "snapshot does not replay")
	sessions.on_session(record("a", 2))
	check(sessions.slots.size() == 1, "new transition after snapshot visits")
	var slot: int = sessions.slots.keys()[0]
	sessions.on_connection(false)
	sessions.tick(14.9)
	check(sessions.slots[slot].phase != "releasing", "disconnect grace preserved")
	sessions.tick(0.1)
	check(sessions.slots[slot].phase == "releasing" and releases.back().state.status == "disconnected", "disconnect releases after grace")
	sessions.actor_released(slot, "codex:a")
	sessions.on_connection(true)
	sessions.on_snapshot(["codex:a"])
	sessions.on_session(record("a", 2))
	check(sessions.slots.is_empty(), "reconnect snapshot does not replay")
	sessions.on_session(record("a", 3))
	sessions.on_session(record("a", 4, "turn_completed", "completed"))
	check(sessions.slots[slot].phase == "releasing" and releases.back().state.terminal, "real completion remains terminal")
	sessions.on_session(record("a", 5, "turn_started"))
	check(sessions.queue == ["codex:a"], "a new turn arriving during terminal reaction is never swallowed")
	sessions.actor_released(slot, "codex:a")
	check(sessions.slots.has(slot) and sessions.queue.is_empty(), "the new turn follows its predecessor")
	sessions.presentation_finished(slot, "codex:a")
	sessions.on_session(record("a", 6, "input_required"))
	check(sessions.queue == ["codex:a"], "an actionable request during a return is always queued")
	sessions.queue_free()
	print("IDLE LIVE SESSIONS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
