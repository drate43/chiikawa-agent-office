extends RefCounted

# Pure Live-list predicates for agent_monitor_panel.gd (filters, search, Orca action label).
# Tests: tests/test_rules_unit.gd.
const OrcaRules := preload("res://scripts/rules/orca_rules.gd")


# query must already be stripped and lower-cased. Matches only observed Worker/Task/Run IDs.
static func matches_live_search(record: Dictionary, query: String) -> bool:
	if query.is_empty():
		return true
	var task_id: Variant = record.get("orcaTaskId")
	if record.get("provider") != "orca":
		task_id = record.get("taskProgress", {}).get("taskId")
		# Registry fallback keys and provider session IDs are not observed Task/Worker IDs.
		if task_id == record.get("key"):
			task_id = null
	for value in [record.get("dispatchId"), task_id, record.get("runId")]:
		if value != null and not String(value).is_empty() and String(value).to_lower().contains(query):
			return true
	return false


static func is_running(record: Dictionary) -> bool:
	if not OrcaRules.is_active(record):
		return false
	if record.get("provider") == "mock":
		return false
	if record.get("provider") == "orca":
		# Orca's fallback lifecycle can be running even when Worker state is unknown.
		return record.get("orcaWorkerState", "unknown") in ["running", "working", "busy"]
	return record.get("lifecycle", "unknown") == "running"


# Category/event that needs a person, or "" when nothing is confirmed.
static func confirmed_attention(record: Dictionary) -> String:
	if not OrcaRules.is_active(record):
		return ""
	if record.get("provider") == "orca" and bool(record.get("orcaRequiresAction", false)):
		return OrcaRules.user_action_category(record.get("orcaAttentionCategories", []))
	elif record.get("provider") in ["claude", "codex"] and record.get("currentActivity") == "waiting_approval" and record.get("lastEvent") in ["approval", "input_required"]:
		return String(record.get("lastEvent"))
	return ""


static func orca_action_label(requires_action: bool, categories: Array) -> String:
	return "입력 필요" if OrcaRules.needs_user(requires_action, categories) else "상태 확인 권장" if requires_action else "없음"
