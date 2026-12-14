extends SceneTree

const Sessions := preload("res://scripts/idle_game/idle_live_sessions.gd")
const Adapter := preload("res://scripts/idle_game/idle_orca_session_adapter.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var sessions := Sessions.new()
	root.add_child(sessions)
	sessions.configure(2)
	sessions.on_connection(true)
	sessions.on_snapshot([])
	var adapter := Adapter.new()
	adapter.configure(sessions)
	var parent := {"dispatchId": "parent", "taskId": "t", "workerState": "ready", "outcome": "in_progress", "activity": "coding"}
	var child := {"dispatchId": "child", "parentDispatchId": "parent", "workerState": "ready", "outcome": "in_progress", "activity": "researching"}
	var run := {"id": "run", "tasks": [{"id": "t", "title": "secret prompt"}], "workers": [child, parent]}
	adapter.on_snapshot([run], "connected")
	check(sessions.records.size() == 2 and sessions.records["orca:child"].parentAgentId == "parent", "baseline and verified parent")
	check(sessions.records["orca:parent"].provider == "orca" and sessions.records["orca:parent"].taskTitle == "", "provider and private title")
	check(sessions.slots.size() == 1 and sessions.slots.get(0, {}).get("key") == "orca:parent"
		and sessions.queue.is_empty() and sessions.history_for("orca:parent").is_empty(),
		"baseline assigns only the active parent without replaying history")
	parent.workerState = "blocked"
	parent["requiresAction"] = true
	parent["attentionCategories"] = ["approval"]
	adapter.on_snapshot([run], "connected")
	check(sessions.slots.size() == 1 and sessions.slots.get(0, {}).get("key") == "orca:parent"
		and sessions.records["orca:parent"].lastEvent == "approval", "confirmed approval keeps the same owner")
	var seq: int = sessions.records["orca:parent"].eventSequence
	adapter.on_snapshot([run], "connected")
	check(sessions.records["orca:parent"].eventSequence == seq and sessions.history_for("orca:parent").size() == 1, "duplicate snapshot ignored")
	parent.outcome = "succeeded"
	adapter.on_snapshot([run], "connected")
	check(sessions.records["orca:parent"].lifecycle == "completed" and sessions.slots.values()[0].phase == "releasing", "observed completion releases")
	var slot: int = sessions.slots.keys()[0]
	sessions.actor_released(slot, "orca:parent")
	adapter.on_connection(false)
	sessions.on_connection(false)
	sessions.on_connection(true)
	sessions.on_snapshot([])
	adapter.on_snapshot([run], "connected")
	check(sessions.slots.is_empty() and sessions.records["orca:child"].connected, "reconnect baseline does not replay")
	adapter.on_snapshot([], "connected")
	check(not sessions.records["orca:child"].connected, "missing worker disconnected")
	adapter.on_snapshot([run], "connected")
	check(sessions.records["orca:child"].connected, "returning worker reconnects")
	adapter.on_snapshot([], "disconnected")
	check(not sessions.records["orca:child"].connected, "orca connection loss")
	sessions.queue_free()
	print("IDLE ORCA SESSIONS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
