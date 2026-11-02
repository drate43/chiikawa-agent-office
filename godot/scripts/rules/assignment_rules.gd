extends RefCounted

# Pure character assignment decisions. Caller: agent_slots.gd (slot choice, name labels) and
# cast_director.gd (initial labels). Rule source: docs/CHARACTER_ASSIGNMENT.md; preference table:
# data/character_role_preferences.json. Tests: tests/test_rules_unit.gd.


# Ordered character ids preferred for a sub-agent type; [] when unknown or empty.
static func preferred_characters(agent_type: String, table: Dictionary) -> Array:
	var role := agent_type.to_lower()
	if role.is_empty():
		return []
	for category in table:
		if not table[category] is Dictionary:
			continue
		for keyword in table[category].get("keywords", []):
			if role.contains(String(keyword)):
				return table[category].get("characters", [])
	return []


# cast_ids[i] is slot i's character id; available[i] is true when it is free and has walk art.
# Popularity order wins for appearance; role preference is the legacy fallback when no order is supplied.
static func pick_index(cast_ids: Array, available: Array, preferred: Array = [], appearance_order: Array = []) -> int:
	var order := appearance_order if not appearance_order.is_empty() else preferred
	for character_id in order:
		var index := cast_ids.find(character_id)
		if index >= 0 and available[index]:
			return index
	return available.find(true)


# A main arriving to a full cast takes a sub's character. holders[i] is "main", "sub",
# "sub_preferred" (a sub on its preferred character) or "". Non-preferred subs yield first,
# choosing the least popular held character first; mains never yield. -1 when only mains hold the cast.
static func yield_index(holders: Array, cast_ids: Array = [], appearance_order: Array = []) -> int:
	for kind in ["sub", "sub_preferred"]:
		if not appearance_order.is_empty():
			var reverse_order := appearance_order.duplicate()
			reverse_order.reverse()
			for character_id in reverse_order:
				var ranked_index := cast_ids.find(character_id)
				if ranked_index >= 0 and ranked_index < holders.size() and holders[ranked_index] == kind:
					return ranked_index
		var index := holders.rfind(kind)
		if index >= 0:
			return index
	return -1


# Name label: free villagers say so; assigned characters show project and task title when known.
static func label(display_name: String, record: Dictionary) -> String:
	if String(record.get("provider", "mock")) == "mock":
		return "%s · 자유 주민" % display_name
	var parts := PackedStringArray([display_name])
	var progress = record.get("taskProgress", {})
	for field in ["projectName", "taskTitle"]:
		var value = record.get(field)
		if typeof(value) != TYPE_STRING or String(value).is_empty():
			value = progress.get(field) if progress is Dictionary else null
		if typeof(value) == TYPE_STRING and not String(value).is_empty():
			parts.append(String(value))
	return " · ".join(parts)


# Open session idle longer than this goes home to rest (docs/SESSION_PRESENCE_PLAN_2026-10-31.md 5절, user-approved 15 min).
const LONG_REST_MS := 15.0 * 60.0 * 1000.0


# Long rest is judged in Godot from the record alone (no Bridge event): still connected, not ended or failed,
# waiting with no action needed (same waiting signal agent_slots uses for the stroll), last event older than 15 min.
static func long_rest(record: Dictionary, now_ms: float) -> bool:
	var at := float(record.get("lastEventAt", 0))
	if at <= 0.0 or now_ms - at <= LONG_REST_MS:
		return false
	if not record.get("connected", false) or record.get("connectionStatus") != "connected" or record.get("lastEvent") == "session_end":
		return false
	if String(record.get("lifecycle", "running")) == "failed" or record.get("requiresAction", false):
		return false
	return record.get("lastEvent") in ["session_idle", "turn_completed", "turn_interrupted"] or String(record.get("state", record.get("currentActivity", "unknown"))) in ["idle", "unknown"]


# A completed turn this old is history, not a session at work: it gives up its cast character and is
# listed only (docs/CHARACTER_ASSIGNMENT.md, exception to "a session keeps its character"). Idle/waiting
# open sessions are not affected. Initial value 6 h; tune here only.
const STALE_COMPLETED_MS := 6.0 * 60.0 * 60.0 * 1000.0


static func stale_completed(record: Dictionary, now_ms: float) -> bool:
	var progress = record.get("taskProgress", {})
	var lifecycle := String(record.get("lifecycle", progress.get("lifecycle", "") if progress is Dictionary else ""))
	var at := float(record.get("lastEventAt", 0))
	return lifecycle == "completed" and at > 0.0 and now_ms - at > STALE_COMPLETED_MS


# Delegation: a main Claude/Codex session whose child sessions (same provider, parentAgentId = its
# sessionId) are still open and not completed counts as working, so it neither strolls nor naps
# (docs/CHARACTER_ASSIGNMENT.md). Read-only over the registry records; nothing is written back.
static func active_children(records: Dictionary, parent: Dictionary) -> int:
	var id := String(parent.get("sessionId", ""))
	if id.is_empty() or not String(parent.get("parentAgentId", "")).is_empty() or not parent.get("provider") in ["claude", "codex"]:
		return 0
	var count := 0
	for record in records.values():
		if record.get("provider") == parent.get("provider") and String(record.get("parentAgentId", "")) == id and record.get("connectionStatus") == "connected" and record.get("lastEvent") != "session_end" and String(record.get("lifecycle", "running")) != "completed":
			count += 1
	return count
