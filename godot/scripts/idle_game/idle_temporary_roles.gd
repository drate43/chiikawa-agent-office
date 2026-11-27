extends RefCounted

const LiveRules := preload("res://scripts/rules/idle_live_session_rules.gd")
const CAPACITY := 2

var slots := {}


# Input is idle_live_sessions.snapshot(); does not mutate the source or acquire resident leases.
func reconcile(snapshot: Dictionary) -> Dictionary:
	var records: Dictionary = snapshot.get("records", {})
	var resident_keys := {}
	for lease in snapshot.get("slots", {}).values():
		if lease is Dictionary:
			resident_keys[String(lease.get("key", ""))] = true
	var candidates := {}
	var active_sessions := 0
	for key in records:
		var record: Dictionary = records[key]
		var provider := String(record.get("provider", ""))
		if provider not in ["claude", "codex", "orca"]:
			continue
		if provider != "orca" and (not bool(snapshot.get("connected", false)) or bool(snapshot.get("awaiting_snapshot", true))):
			continue
		var state := LiveRules.classify(record)
		if not state.active:
			continue
		active_sessions += 1
		var parent := String(record.get("parentAgentId", "")).strip_edges()
		var agent := String(record.get("agentId", "")).strip_edges()
		if parent.is_empty() or (not agent.is_empty() and parent == agent) or resident_keys.has(String(key)):
			continue
		candidates[String(key)] = {"key": String(key), "provider": provider,
			"parent_agent_id": parent, "status": String(state.status)}
	var next_slots := {}
	var departed: Array[String] = []
	for index in slots:
		var key: String = slots[index].key
		if candidates.has(key):
			next_slots[index] = candidates[key]
			candidates.erase(key)
		else:
			departed.append(key)
	var waiting: Array = candidates.keys()
	waiting.sort()
	for index in CAPACITY:
		if not next_slots.has(index) and not waiting.is_empty():
			var key: String = waiting.pop_front()
			next_slots[index] = candidates[key]
	slots = next_slots
	return {"slots": slots.duplicate(true), "departed": departed, "waiting": waiting,
		"active_sessions": active_sessions}
