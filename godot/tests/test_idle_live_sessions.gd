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
	var requests: Array[Dictionary] = []
	sessions.control_requested.connect(func(slot, key, state): requests.append({"slot": slot, "key": key, "state": state}))
	sessions.release_requested.connect(func(slot, key, state): releases.append({"slot": slot, "key": key, "state": state}))
	sessions.on_connection(true)
	sessions.on_snapshot([])
	for id in ["a", "b", "c", "d", "e"]:
		sessions.on_session(record(id, 1))
	check(sessions.slots.size() == 2 and sessions.queue == ["codex:c", "codex:d", "codex:e"],
		"every free resident is assigned before overflow waits")
	sessions.on_session(record("e", 2, "approval", "waiting"))
	sessions.on_session(record("e", 2, "approval", "waiting"))
	sessions.on_session(record("e", 1))
	sessions.on_session(record("d", 2, "input_required", "waiting"))
	check(sessions.queue == ["codex:e", "codex:d", "codex:c"], "attention requests coalesce in arrival order")
	sessions.actor_ready(0, "codex:a")
	for sequence in range(2, 122):
		sessions.on_session(record("a", sequence))
		sessions.on_session(record("c", sequence))
	sessions.on_session(record("b", 2, "approval", "waiting"))
	sessions.on_session(record("b", 3, "input_required", "waiting"))
	sessions.tick(90.0)
	check(sessions.slots.get(0, {}).get("phase") == "ready" and sessions.slots.get(1, {}).get("key") == "codex:b"
		and requests.size() == 2 and releases.is_empty(), "tools and changing requests retain both assigned residents")
	check(sessions.queue == ["codex:e", "codex:d", "codex:c"] and sessions.history_for("codex:a").size() == 20
		and sessions.records["codex:c"].eventSequence == 121, "updates keep queue order, latest facts and bounded history")
	sessions.on_session(record("e", 3))
	check(sessions.queue == ["codex:d", "codex:c", "codex:e"], "a resolved request rejoins the working queue at the back")
	sessions.on_snapshot(["codex:a", "codex:b", "codex:c", "codex:d"])
	for id in ["a", "b", "c", "d"]:
		sessions.on_session(sessions.records["codex:" + id])
	check(sessions.queue == ["codex:d", "codex:c"] and not sessions.records["codex:e"].connected,
		"a missing snapshot key is retired before assignment")
	sessions.on_session(record("a", 122, "turn_completed", "completed"))
	check(not releases.is_empty() and releases.back().state.terminal, "actual completion remains terminal")
	sessions.actor_released(0, "codex:a")
	check(sessions.slots.get(0, {}).get("key") == "codex:d" and sessions.queue == ["codex:c"],
		"the first free resident takes the pending input request")
	sessions.on_session(record("b", 4, "session_idle", "waiting"))
	sessions.actor_released(1, "codex:b")
	check(sessions.slots.get(1, {}).get("key") == "codex:c" and sessions.queue.is_empty(), "idle releases the next resident")
	sessions.on_session(record("a", 123, "turn_started"))
	sessions.configure(3)
	check(sessions.slots.get(2, {}).get("key") == "codex:a" and sessions.slots.get(0, {}).get("key") == "codex:d",
		"a newly available resident handles overflow without displacing the preferred resident's task")
	sessions.on_session(record("d", 3, "session_end", "disconnected"))
	sessions.actor_released(0, "codex:d")
	sessions.on_session(record("a", 124, "turn_completed", "completed"))
	sessions.on_session(record("a", 125, "turn_started"))
	sessions.on_session(record("a", 126, "input_required", "waiting"))
	check(sessions.queue == ["codex:a"] and not sessions.slots.has(0),
		"an outstanding release prevents duplicate owners even with another free resident")
	sessions.on_session(record("f", 1))
	check(sessions.slots.get(0, {}).get("key") == "codex:f", "a returning key does not block unrelated work")
	sessions.actor_released(2, "codex:a")
	check(sessions.slots.get(2, {}).get("key") == "codex:a" and sessions.queue.is_empty()
		and requests.back().state.status == "input", "the same resident takes the latest pending request after the reaction")
	sessions.queue_free()

	sessions = Sessions.new()
	root.add_child(sessions)
	sessions.configure(2)
	requests.clear()
	sessions.control_requested.connect(func(slot, key, state): requests.append({"slot": slot, "key": key, "state": state}))
	sessions.release_requested.connect(func(slot, key, state): releases.append({"slot": slot, "key": key, "state": state}))
	sessions.on_connection(true)
	sessions.on_snapshot(["codex:a", "codex:b", "codex:done", "codex:child", "codex:c"])
	sessions.on_session(record("a", 40))
	sessions.on_session(record("b", 50))
	sessions.on_session(record("done", 1, "turn_failed", "failed"))
	var child := record("child", 1)
	child.parentAgentId = "a"
	child.agentId = "child"
	sessions.on_session(child)
	check(sessions.slots.is_empty(), "a partial snapshot cannot assign residents")
	sessions.on_session(record("c", 1, "approval", "waiting"))
	check(requests.size() == 2 and requests[0].key == "codex:c" and requests[1].key == "codex:a"
		and requests[1].state.get("snapshot", false) and sessions.queue == ["codex:b"]
		and sessions.history_for("codex:a").is_empty(), "initial snapshot assigns active parents with priority and no replay")
	child.eventSequence = 2
	sessions.on_session(child)
	check(not sessions.queue.has("codex:child"), "temporary child roles never enter the resident queue")
	sessions.on_connection(false)
	sessions.tick(14.9)
	check(sessions.slots.get(1, {}).get("phase") == "requested" and sessions.queue.is_empty(), "disconnect grace preserves owners only")
	sessions.actor_ready(1, "codex:a")
	sessions.on_connection(true)
	sessions.on_snapshot(["codex:a", "codex:c"])
	sessions.on_session(record("a", 1))
	sessions.on_session(record("c", 2, "turn_failed", "failed"))
	check(sessions.records["codex:a"].eventSequence == 1 and requests.size() == 2
		and sessions.slots.get(1, {}).get("phase") == "ready" and releases.back().state.gesture == "idle",
		"restarted Bridge retains an owner who arrived during grace and does not replay a past failure")
	sessions.actor_released(0, "codex:c")
	sessions.on_connection(false)
	sessions.tick(15.0)
	check(sessions.slots.get(1, {}).get("phase") == "releasing" and releases.back().state.status == "disconnected",
		"a prolonged disconnect returns the resident")
	sessions.actor_released(1, "codex:a")
	sessions.on_connection(true)
	sessions.on_snapshot(["codex:a"])
	sessions.on_session(record("a", 1))
	check(requests.size() == 3 and sessions.slots.get(1, {}).get("key") == "codex:a",
		"an authoritative snapshot restores the same running session after grace")
	sessions.on_snapshot([])
	check(sessions.slots.get(1, {}).get("phase") == "releasing" and not sessions.records["codex:a"].connected,
		"an absent active session cannot reserve a resident forever")
	sessions.actor_released(1, "codex:a")
	sessions.on_session(record("a", 1))
	check(sessions.slots.is_empty(), "an old duplicate cannot revive a session missing from the snapshot")
	var updated := record("updated", 1)
	updated.agentId = "updated"
	updated.parentAgentId = null
	sessions.on_session(updated)
	updated.eventSequence = 2
	updated.parentAgentId = "updated"
	sessions.on_session(updated)
	check(sessions.slots.size() == 1 and requests.size() == 4,
		"a null or self parent does not classify a main session as a child")
	updated.eventSequence = 3
	updated.parentAgentId = "confirmed-parent"
	sessions.on_session(updated)
	check(sessions.slots.get(requests.back().slot, {}).get("phase") == "releasing" and sessions.queue.is_empty(),
		"late confirmation of a parent retires the resident before a temporary role can take over")
	sessions.queue_free()
	print("IDLE LIVE SESSIONS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
