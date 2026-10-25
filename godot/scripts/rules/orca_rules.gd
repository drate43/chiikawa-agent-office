extends RefCounted

# Pure Orca Worker decisions (no scene, no state). Callers: agent_slots.gd, agent_monitor_panel.gd,
# camera_director.gd. Tests: tests/test_rules_unit.gd.
const USER_ACTION_CATEGORIES := ["question", "approval", "input_required"]
const TERMINAL := ["completed", "failed", "interrupted"]
const INTERRUPTED := ["stopped", "abandoned", "cancelled"]


# First attention category that needs a person, or "". Other categories (e.g. unverifiable) never count.
static func user_action_category(categories: Array) -> String:
	for category in USER_ACTION_CATEGORIES:
		if categories.has(category):
			return category
	return ""


static func needs_user(requires_action: bool, categories: Array) -> bool:
	return requires_action and not user_action_category(categories).is_empty()


static func is_waiting(worker_state: String, needs_user_action: bool) -> bool:
	return worker_state == "blocked" or needs_user_action


static func lifecycle(outcome: String, worker_state: String, waiting: bool) -> String:
	if outcome == "succeeded":
		return "completed"
	if outcome == "failed" or worker_state == "failed":
		return "failed"
	if outcome in INTERRUPTED or worker_state in INTERRUPTED:
		return "interrupted"
	return "waiting" if waiting else "running"


static func event_name(lifecycle_value: String, first_seen: bool) -> String:
	match lifecycle_value:
		"completed":
			return "worker_completed"
		"failed":
			return "worker_failed"
		"interrupted":
			return "worker_interrupted"
		"waiting":
			return "worker_blocked"
	return "worker_started" if first_seen else "worker_activity"


static func is_terminal(lifecycle_value: Variant) -> bool:
	return lifecycle_value in TERMINAL


# Connected and not finished: the shared "still active" test for monitor filters and the camera tour.
static func is_active(record: Dictionary) -> bool:
	return record.get("connectionStatus", "") == "connected" and not is_terminal(record.get("lifecycle", ""))
