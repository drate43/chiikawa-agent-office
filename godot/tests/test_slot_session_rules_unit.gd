extends SceneTree

# Scene-free unit tests for the session decisions split out of agent_slots.gd (rules/slot_session_rules.gd).
const Rules := preload("res://scripts/rules/slot_session_rules.gd")
const ZONES := {"idle": "", "coding": "", "testing": "", "waiting_approval": "", "completed": ""}
var failures := 0


func _eq(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		failures += 1
		push_error("SLOT SESSION RULES FAIL %s: got %s want %s" % [label, str(got), str(want)])


func _initialize() -> void:
	_eq("known zone kept", Rules.zone_activity("coding", ZONES), "coding")
	_eq("completed is not a place", Rules.zone_activity("completed", ZONES), "unknown")
	_eq("unknown zone", Rules.zone_activity("dancing", ZONES), "unknown")
	_eq("task titles skip non-dicts", Rules.task_titles({"tasks": [{"id": "t1", "title": "A"}, 3]}), {"t1": "A"})
	# Parents first: c (child of a) moves after the parent and the unrelated b; an outside parent stays in place.
	var workers := [{"dispatchId": "c", "parentDispatchId": "a"}, {"dispatchId": "a"}, "bad", {"dispatchId": "b", "parentDispatchId": "elsewhere"}]
	var ids := Rules.worker_ids(workers)
	_eq("worker ids", ids, {"c": true, "a": true, "b": true})
	_eq("parents before children", Rules.ordered_workers(workers, ids).map(func(w): return w.dispatchId), ["a", "b", "c"])
	var run := {"id": "run1", "tasks": [{"id": "t1", "title": "Fix"}]}
	var titles := Rules.task_titles(run)
	var worker := {"dispatchId": "c", "parentDispatchId": "a", "workerState": "running", "outcome": "unknown", "activity": "coding", "taskId": "t1", "agentType": "tester"}
	var view := Rules.orca_worker_session(worker, run, {}, "orca:c", false, ZONES, titles, ids)
	_eq("first sight is a change", view.changed, true)
	_eq("first sight event", view.session.lastEvent, "worker_started")
	_eq("confirmed child keeps parent", view.session.parentAgentId, "a")
	_eq("child without a slot is a resident", view.session.worldRole, "resident")
	_eq("task title", view.session.taskTitle, "Fix")
	_eq("sequence starts at 1", view.session.eventSequence, 1)
	_eq("child with a slot", Rules.orca_worker_session(worker, run, {}, "orca:c", true, ZONES, titles, ids).session.worldRole, "cast_child")
	var again := Rules.orca_worker_session(worker, run, view.session, "orca:c", false, ZONES, titles, ids)
	_eq("same signature is no change", again.changed, false)
	_eq("same signature keeps sequence", again.session.eventSequence, 1)
	_eq("repeat event", again.session.lastEvent, "worker_activity")
	var reconnect: Dictionary = view.session.duplicate()
	reconnect.connectionStatus = "disconnected"
	_eq("reconnect counts as change", Rules.orca_worker_session(worker, run, reconnect, "orca:c", false, ZONES, titles, ids).changed, true)
	_eq("parent outside the run is not a child", Rules.orca_worker_session(worker, run, {}, "orca:c", false, ZONES, titles, {}).session.worldRole, "worker")
	_eq("remembered parent from same run", Rules.orca_worker_session(worker, run, {"runId": "run1", "parentAgentId": "a"}, "orca:c", false, ZONES, titles, {}).session.parentAgentId, "a")
	_eq("own id as parent is not a child", Rules.orca_worker_session({"dispatchId": "a", "parentDispatchId": "a"}, run, {}, "orca:a", false, ZONES, titles, ids).session.parentAgentId, "")
	var question := {"dispatchId": "q", "workerState": "running", "requiresAction": true, "attentionCategories": ["question"]}
	var asked := Rules.orca_worker_session(question, run, {}, "orca:q", false, ZONES, titles, ids)
	_eq("question needs the user", [asked.needs_user, asked.waiting, asked.session.lifecycle], [true, true, "waiting"])
	_eq("completed activity reads unknown", Rules.orca_worker_session({"dispatchId": "d", "activity": "completed"}, run, {}, "orca:d", false, ZONES, titles, ids).session.currentActivity, "unknown")
	_eq("finished worker keeps its first outcome", Rules.orca_worker_session({"dispatchId": "d", "outcome": "failed"}, run, {"lifecycle": "completed"}, "orca:d", false, ZONES, titles, ids), {})
	_eq("same terminal outcome still updates", Rules.orca_worker_session({"dispatchId": "d", "outcome": "succeeded"}, run, {"lifecycle": "completed"}, "orca:d", false, ZONES, titles, ids).is_empty(), false)
	# Live sessions.
	_eq("claude child", Rules.live_is_child({"provider": "claude", "agentId": "x", "parentAgentId": "p"}), true)
	_eq("blank parent is no child", Rules.live_is_child({"provider": "codex", "agentId": "x", "parentAgentId": "  "}), false)
	_eq("orca never a live child", Rules.live_is_child({"provider": "orca", "agentId": "x", "parentAgentId": "p"}), false)
	_eq("idle waits", Rules.live_waiting({"state": "idle"}, ZONES), true)
	_eq("turn end waits while coding", Rules.live_waiting({"state": "coding", "lastEvent": "turn_completed"}, ZONES), true)
	_eq("unknown zone waits", Rules.live_waiting({"state": "dancing"}, ZONES), true)
	_eq("working does not wait", Rules.live_waiting({"state": "coding"}, ZONES), false)
	_eq("failed never waits", Rules.live_waiting({"state": "idle", "lifecycle": "failed"}, ZONES), false)
	_eq("observed failure", Rules.live_failed_now({"lifecycle": "running"}, {"lifecycle": "failed"}, true), true)
	_eq("first sight failure", Rules.live_failed_now({}, {"lifecycle": "failed"}, false), false)
	_eq("repeated failure", Rules.live_failed_now({"lifecycle": "failed"}, {"lifecycle": "failed"}, true), false)
	_eq("turn done after work", Rules.live_turn_done_now({"state": "coding"}, {"lastEvent": "turn_completed"}, true, ZONES), true)
	_eq("turn done by completion", Rules.live_turn_done_now({"state": "testing"}, {"lifecycle": "completed"}, true, ZONES), true)
	_eq("no turn done from idle", Rules.live_turn_done_now({"state": "idle"}, {"lastEvent": "turn_completed"}, true, ZONES), false)
	_eq("no turn done from approval", Rules.live_turn_done_now({"state": "waiting_approval"}, {"lastEvent": "turn_completed"}, true, ZONES), false)
	_eq("no turn done on first sight", Rules.live_turn_done_now({}, {"lastEvent": "turn_completed"}, false, ZONES), false)
	if failures > 0:
		quit(1)
		return
	print("SLOT SESSION RULES PASS")
	quit(0)
