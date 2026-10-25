extends RefCounted

const MAX_EVENTS := 200

var records := {}
var histories := {}


func upsert_mock(index: int, activity: String = "idle") -> String:
	var key := "mock:%d" % index
	var previous: Dictionary = records.get(key, {})
	if not previous.is_empty() and previous.get("currentActivity") == activity:
		return key
	var sequence := int(previous.get("eventSequence", 0)) + 1
	var event_name := "mock_started" if previous.is_empty() else "mock_activity_changed"
	var now := Time.get_unix_time_from_system() * 1000.0
	records[key] = {"key": key, "provider": "mock", "sessionId": "mock-%d" % (index + 1),
		"agentId": "", "parentAgentId": "", "projectName": "", "taskTitle": "",
		"characterName": "Agent %d" % (index + 1),
		"activity": activity, "currentActivity": activity, "lifecycle": "running", "connected": true,
		"connectionStatus": "connected", "lastEvent": event_name,
		"lastEventAt": now, "eventSequence": sequence,
		"taskProgress": {"taskId": key, "provider": "mock", "sessionId": "mock-%d" % (index + 1),
			"parentAgentId": "", "projectName": "", "taskTitle": "", "currentActivity": activity,
			"currentStep": "", "steps": [], "completedSteps": null, "totalSteps": null,
			"progressType": "event_only", "lifecycle": "running",
			"startedAt": previous.get("taskProgress", {}).get("startedAt", now), "updatedAt": now,
			"lastEventAt": now, "latestTool": "", "latestToolResult": "",
			"blockedReason": "", "connectionStatus": "connected"}}
	_append(key, sequence, now, event_name, activity, true)
	return key


func upsert_live(session: Dictionary) -> bool:
	var key := String(session.get("key", ""))
	if key.is_empty() or not String(session.get("provider", "")) in ["claude", "codex", "orca"]:
		return false
	var sequence := int(session.get("eventSequence", 0))
	var previous: Dictionary = records.get(key, {})
	var normalized := session.duplicate(true)
	for field in ["agentId", "parentAgentId", "projectName", "taskTitle"]:
		if not normalized.has(field):
			normalized[field] = ""
	normalized["activity"] = String(session.get("currentActivity", session.get("state", "unknown")))
	if typeof(normalized.get("taskProgress")) != TYPE_DICTIONARY:
		normalized["taskProgress"] = {"taskId": key, "provider": session.get("provider", ""),
			"sessionId": session.get("sessionId", ""), "parentAgentId": session.get("parentAgentId", ""),
			"projectName": session.get("projectName", ""), "taskTitle": session.get("taskTitle", ""),
			"currentActivity": normalized["activity"], "currentStep": "", "steps": [],
			"completedSteps": null, "totalSteps": null, "progressType": "event_only",
			"lifecycle": session.get("lifecycle", "running"),
			"startedAt": session.get("lastEventAt", 0), "updatedAt": session.get("updatedAt", 0),
			"lastEventAt": session.get("lastEventAt", 0), "latestTool": "", "latestToolResult": "",
			"blockedReason": "", "connectionStatus": session.get("connectionStatus", "connected")}
	if not previous.is_empty() and sequence < int(previous.get("eventSequence", 0)):
		return false
	if not previous.is_empty() and sequence == int(previous.get("eventSequence", 0)):
		# A reconnect snapshot may restore the same last event without duplicating history.
		records[key] = normalized
		if previous.has("characterName"):
			records[key]["characterName"] = previous.characterName
		return true
	records[key] = normalized
	if previous.has("characterName"):
		records[key]["characterName"] = previous.characterName
	_append(key, sequence, float(session.get("lastEventAt", 0)), String(session.get("lastEvent", "unknown")),
		String(session.get("currentActivity", "unknown")), false)
	return true


func mark_disconnected(key: String) -> void:
	if not records.has(key) or records[key].get("connectionStatus") == "disconnected":
		return
	var record: Dictionary = records[key].duplicate(true)
	record["connected"] = false
	record["connectionStatus"] = "disconnected"
	var progress: Dictionary = record.get("taskProgress", {}).duplicate(true)
	progress["connectionStatus"] = "disconnected"
	progress["blockedReason"] = "연결 끊김"
	record["taskProgress"] = progress
	records[key] = record


func status(key: String) -> String:
	var record: Dictionary = records.get(key, {})
	if record.is_empty():
		return "unknown"
	if record.get("connectionStatus") == "disconnected":
		return "disconnected"
	match String(record.get("lifecycle", "unknown")):
		"completed": return "completed"
		"failed": return "failed"
		"interrupted": return "interrupted"
	if record.get("currentActivity") == "waiting_approval":
		return "waiting_approval"
	if record.get("currentActivity") in ["idle", "unknown"]:
		return "unknown"
	if record.get("lifecycle") == "running":
		return "working"
	return "unknown"


func recent(key: String, limit: int = 20) -> Array:
	var history: Array = histories.get(key, [])
	return history.slice(maxi(0, history.size() - limit))


func before(key: String, sequence: int, limit: int = 20) -> Array:
	var result := []
	for event in histories.get(key, []):
		if int(event.sequence) < sequence:
			result.append(event)
	return result.slice(maxi(0, result.size() - limit))


func _append(key: String, sequence: int, at: float, kind: String, activity: String, simulated: bool) -> void:
	if not histories.has(key):
		histories[key] = []
	var history: Array = histories[key]
	history.append({"sequence": sequence, "at": at, "kind": kind, "activity": activity, "simulated": simulated})
	if history.size() > MAX_EVENTS:
		history.pop_front()
