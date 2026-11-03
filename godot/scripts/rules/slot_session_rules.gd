extends RefCounted

# Pure decisions agent_slots.gd makes from an observed session before it touches the world: Orca Worker ->
# registry record (parents before children, confirmed child, change signature) and the Live session signals
# (child identity, waiting, newly failed, turn just finished). Tests: tests/test_slot_session_rules_unit.gd.
const OrcaRules := preload("res://scripts/rules/orca_rules.gd")


# Activities the world has no zone for, and "completed" (a lifecycle, not a place), read as "unknown".
static func zone_activity(activity: String, state_zones: Dictionary) -> String:
	return "unknown" if not state_zones.has(activity) or activity == "completed" else activity


static func task_titles(run: Dictionary) -> Dictionary:
	var titles := {}
	for task in run.get("tasks", []):
		if typeof(task) == TYPE_DICTIONARY:
			titles[String(task.get("id", ""))] = String(task.get("title", ""))
	return titles


static func worker_ids(run_workers: Array) -> Dictionary:
	var ids := {}
	for item in run_workers:
		if typeof(item) == TYPE_DICTIONARY:
			ids[String(item.get("dispatchId", ""))] = true
	return ids


# Workers whose parent is in the same run come after every other worker, so a parent is placed first.
static func ordered_workers(run_workers: Array, ids: Dictionary) -> Array:
	var ordered := []
	for item in run_workers:
		if typeof(item) == TYPE_DICTIONARY and (typeof(item.get("parentDispatchId")) != TYPE_STRING or not ids.has(item.get("parentDispatchId"))):
			ordered.append(item)
	for item in run_workers:
		if typeof(item) == TYPE_DICTIONARY and typeof(item.get("parentDispatchId")) == TYPE_STRING and ids.has(item.get("parentDispatchId")):
			ordered.append(item)
	return ordered


# {} when a finished Worker reports a different outcome (the first terminal outcome stands); otherwise
# {session, changed, needs_user, waiting}. A confirmed child is a session with a non-empty parentAgentId.
static func orca_worker_session(worker: Dictionary, run: Dictionary, previous: Dictionary, key: String, has_slot: bool, state_zones: Dictionary, titles: Dictionary, ids: Dictionary) -> Dictionary:
	var dispatch_id := String(worker.get("dispatchId", ""))
	var worker_state := String(worker.get("workerState", "unknown"))
	var outcome := String(worker.get("outcome", "unknown"))
	var requires_action: bool = bool(worker.get("requiresAction", false))
	var attention_categories: Array = worker.get("attentionCategories", [])
	var needs_user := OrcaRules.needs_user(requires_action, attention_categories)
	var worker_waiting := OrcaRules.is_waiting(worker_state, needs_user)
	var lifecycle := OrcaRules.lifecycle(outcome, worker_state, worker_waiting)
	if OrcaRules.is_terminal(previous.get("lifecycle", "")) and lifecycle != previous.get("lifecycle"):
		return {}
	var activity := zone_activity(String(worker.get("activity", "unknown")), state_zones)
	var signature := "%s|%s|%s|%s|%s|%s" % [worker_state, worker.get("dispatchStatus", ""), outcome, activity, requires_action, worker.get("attentionCategories", [])]
	var changed: bool = previous.is_empty() or previous.get("orcaSignature", "") != signature or previous.get("connectionStatus") == "disconnected"
	var sequence := int(previous.get("eventSequence", 0)) + (1 if changed else 0)
	var last_event_at := float(worker.get("lastEventAt", 0.0)) if typeof(worker.get("lastEventAt")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	var event := OrcaRules.event_name(lifecycle, previous.is_empty())
	var task_id := String(worker.get("taskId", ""))
	var parent_id := String(worker.get("parentDispatchId")) if typeof(worker.get("parentDispatchId")) == TYPE_STRING else ""
	var run_id := String(run.get("id", ""))
	var confirmed_child: bool = not run_id.is_empty() and not parent_id.is_empty() and parent_id != dispatch_id and (ids.has(parent_id) or (previous.get("runId") == run_id and previous.get("parentAgentId") == parent_id))
	var session := {"key": key, "provider": "orca", "sessionId": dispatch_id,
		"agentId": dispatch_id, "parentAgentId": parent_id if confirmed_child else "",
		"agentType": String(worker.get("agentType", worker.get("role", ""))) if typeof(worker.get("agentType", worker.get("role", ""))) == TYPE_STRING else "",
		"worldRole": "cast_child" if confirmed_child and has_slot else "resident" if confirmed_child else "worker",
		"projectName": "Orca", "taskTitle": titles.get(task_id, ""),
		"runId": String(run.get("id", "")), "orcaTaskId": task_id, "dispatchId": dispatch_id,
		"providerSessionId": String(worker.get("sessionId", "")), "orcaSignature": signature,
		"orcaOutcome": outcome, "orcaWorkerState": worker_state,
		"orcaRequiresAction": requires_action, "orcaAttentionCategories": worker.get("attentionCategories", []),
		"state": activity, "currentActivity": activity, "lifecycle": lifecycle,
		"connected": true, "connectionStatus": "connected", "lastEvent": event,
		"lastEventAt": last_event_at, "eventSequence": sequence}
	return {"session": session, "changed": changed, "needs_user": needs_user, "waiting": worker_waiting}


# Claude hooks (or a Codex thread with a confirmed parent) provide the child identity; never join it to an Orca dispatch.
static func live_is_child(session: Dictionary) -> bool:
	return session.get("provider") in ["claude", "codex"] and not String(session.get("agentId", "")).strip_edges().is_empty() and not String(session.get("parentAgentId", "")).strip_edges().is_empty()


# Same waiting signal the stroll uses: idle/turn-ended/unknown and not failed.
static func live_waiting(session: Dictionary, state_zones: Dictionary) -> bool:
	var state := String(session.get("state", "idle"))
	return String(session.get("lifecycle", "running")) != "failed" and (session.get("lastEvent") in ["session_idle", "turn_completed", "turn_interrupted"] or not state_zones.has(state) or state in ["idle", "unknown"])


# Only an observed running/waiting -> failed change counts; a first sight ({} previous) or a repeated snapshot never does.
static func live_failed_now(previous: Dictionary, session: Dictionary, seen: bool) -> bool:
	return seen and previous.get("lifecycle", "running") != "failed" and session.get("lifecycle") == "failed"


# A seen session that was doing real work (a zone other than idle/unknown/approval) and now ended its turn.
static func live_turn_done_now(previous: Dictionary, session: Dictionary, seen: bool, state_zones: Dictionary) -> bool:
	var previous_activity := String(previous.get("state", "unknown"))
	return seen and previous_activity in state_zones and previous_activity not in ["idle", "unknown", "waiting_approval"] and (session.get("lastEvent") == "turn_completed" or String(session.get("lifecycle", "")) == "completed")
