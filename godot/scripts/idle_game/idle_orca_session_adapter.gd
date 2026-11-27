extends RefCounted

const SessionRules := preload("res://scripts/rules/slot_session_rules.gd")
const OrcaRules := preload("res://scripts/rules/orca_rules.gd")
const ACTIVITIES := {"coding": true, "researching": true, "planning": true,
	"reviewing": true, "testing": true, "debugging": true, "waiting_approval": true}

var sessions: Node
var baseline := true


func configure(target: Node) -> void:
	sessions = target


func on_connection(connected: bool) -> void:
	if not connected:
		baseline = true


func on_snapshot(runs: Array, connection: String) -> void:
	if sessions == null:
		return
	if connection != "connected":
		baseline = true
		sessions.on_orca_absent([])
		return
	var present: Array = []
	for run in runs:
		if not run is Dictionary:
			continue
		var workers: Array = run.get("workers", []) if run.get("workers", []) is Array else []
		var ids := SessionRules.worker_ids(workers)
		for worker in SessionRules.ordered_workers(workers, ids):
			var dispatch_id := String(worker.get("dispatchId", ""))
			if dispatch_id.is_empty():
				continue
			var key := "orca:" + dispatch_id
			if present.has(key):
				continue
			present.append(key)
			var previous: Dictionary = sessions.records.get(key, {})
			# Task titles, roles and provider session IDs can contain private text.
			var view := SessionRules.orca_worker_session(worker, run, previous, key, false, ACTIVITIES, {}, ids)
			if view.is_empty():
				continue
			var record: Dictionary = view.session
			record.erase("agentType")
			record.erase("providerSessionId")
			record.erase("worldRole")
			var category := OrcaRules.user_action_category(record.orcaAttentionCategories)
			if record.orcaRequiresAction and not category.is_empty() and record.lifecycle == "waiting":
				record.lastEvent = "approval" if category == "approval" else "input_required"
			var changed: bool = view.changed or previous.get("parentAgentId", "") != record.parentAgentId or previous.get("runId", "") != record.runId
			if changed and not view.changed:
				record.eventSequence = int(previous.get("eventSequence", 0)) + 1
			if baseline:
				sessions.on_orca_baseline(record)
			elif changed:
				sessions.on_session(record)
	sessions.on_orca_absent(present)
	baseline = false
