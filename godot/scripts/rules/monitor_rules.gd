extends RefCounted

# Pure monitor decisions for the monitor_*.gd components (filters, search, row labels, highlight, copy text, History text).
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


static func value_or_unknown(value: Variant) -> String:
	if value == null:
		return "정보 없음"
	var result := String(value)
	return "정보 없음" if result.is_empty() else result


static func format_time(milliseconds: float) -> String:
	if milliseconds <= 0.0:
		return "정보 없음"
	var parts := Time.get_datetime_dict_from_unix_time(int(milliseconds / 1000.0))
	return "%02d:%02d:%02d" % [parts.hour, parts.minute, parts.second]


static func orca_activity_time(value: Variant) -> String:
	if value == null:
		return "정보 없음"
	if typeof(value) in [TYPE_INT, TYPE_FLOAT]:
		return format_time(float(value))
	var label := str(value)
	return "정보 없음" if label.is_empty() else label


# provider/wanted_status are "all" or a value; run_id is "" for every Run.
static func passes_live_filters(record: Dictionary, status: String, run_id: String, provider: String, wanted_status: String, query: String) -> bool:
	if not run_id.is_empty() and record.get("runId", "") != run_id:
		return false
	if provider != "all" and record.get("provider") != provider:
		return false
	if wanted_status != "all" and status != wanted_status:
		return false
	return matches_live_search(record, query)


static func live_row_label(record: Dictionary, status: String) -> String:
	var progress: Dictionary = record.get("taskProgress", {})
	var task_title := value_or_unknown(record.get("taskTitle", "")) if record.get("provider") == "orca" else value_or_unknown(progress.get("taskTitle", ""))
	return "%s · %s · %s" % [record.get("characterName", record.get("sessionId", "?")),
		record.get("provider", "?"), task_title if task_title != "정보 없음" else status]


# Snapshot of the fields whose change makes a row flash (see should_highlight).
static func observe_record(record: Dictionary) -> Dictionary:
	var provider := String(record.get("provider", ""))
	return {"provider": provider, "connected": record.get("connectionStatus", "connected") == "connected",
		"lifecycle": String(record.get("lifecycle", "unknown")),
		"workerState": String(record.get("orcaWorkerState", "unknown")) if provider == "orca" else "unknown",
		"outcome": String(record.get("orcaOutcome", "unknown")) if provider == "orca" else "unknown",
		"attention": confirmed_attention(record)}


# previous is empty on the first observation of a record.
static func should_highlight(previous: Dictionary, current: Dictionary) -> bool:
	if previous.is_empty() or not previous.connected or not current.connected:
		return false
	var provider: String = current.provider
	var lifecycle: String = current.lifecycle
	var worker_state: String = current.workerState
	var started: bool = (lifecycle == "running" and previous.lifecycle != "running") or (provider == "orca" and worker_state in ["running", "working", "busy"] and previous.workerState != worker_state)
	var completed: bool = lifecycle == "completed" and previous.lifecycle != "completed" and (provider != "orca" or current.outcome == "succeeded")
	var failed: bool = lifecycle == "failed" and previous.lifecycle != "failed"
	var needs_action: bool = not current.attention.is_empty() and previous.attention != current.attention
	return started or completed or failed or needs_action


# Text copied by the "정보 복사" button. key is the registry fallback for Task IDs.
static func selected_info_text(record: Dictionary, status: String, key: String) -> String:
	var provider := String(record.get("provider", ""))
	var lines := PackedStringArray()
	if not provider.is_empty():
		lines.append("Provider: " + provider)
	# Provider session IDs are not confirmed Orca Worker mappings.
	var worker_id: Variant = record.get("dispatchId")
	var task_id: Variant = record.get("orcaTaskId")
	if provider != "orca":
		task_id = record.get("taskProgress", {}).get("taskId")
		# Registry fallback task IDs repeat the record key, not an observed Task ID.
		if task_id == record.get("key", key):
			task_id = null
	for field in [["Worker", worker_id], ["Task", task_id], ["Run", record.get("runId")]]:
		if field[1] != null and not String(field[1]).strip_edges().is_empty():
			lines.append("%s: %s" % [field[0], field[1]])
	var status_text := status
	if provider == "orca":
		status_text = value_or_unknown(record.get("orcaWorkerState", "unknown"))
	lines.append("Status: " + status_text)
	var activity: Variant = record.get("currentActivity", "unknown")
	if activity == null or String(activity).is_empty():
		activity = "unknown"
	lines.append("Activity: " + String(activity))
	lines.append("Source: " + ("FIXTURE" if provider == "mock" else "LIVE"))
	return "\n".join(lines)


# Empty run/worker mean no filter.
static func history_matches(event: Dictionary, run_id: String, worker_id: String) -> bool:
	if not run_id.is_empty() and String(event.get("runId", "")) != run_id:
		return false
	if not worker_id.is_empty() and (event.get("entityType") != "worker" or String(event.get("dispatchId", "")) != worker_id):
		return false
	return true


static func history_row_text(event: Dictionary) -> String:
	var identity := value_or_unknown(event.get("dispatchId")) if event.get("entityType") == "worker" else value_or_unknown(event.get("taskId")) if event.get("entityType") == "task" else value_or_unknown(event.get("runId"))
	var time_text := String(event.get("receivedAt", ""))
	if time_text.length() >= 19:
		time_text = time_text.substr(11, 8)
	return "%s · %s %s · %s" % [time_text, event.get("entityType", "unknown"), identity, event.get("eventType", "unknown")]


static func same_history_event(a: Dictionary, b: Dictionary) -> bool:
	for field in ["entityType", "runId", "taskId", "dispatchId", "eventType", "receivedAt"]:
		if a.get(field) != b.get(field):
			return false
	return true


static func history_gap_text(gaps: Array) -> String:
	if gaps.is_empty():
		return ""
	var latest: Dictionary = gaps.back()
	return "Orca 조회 공백 %d건 · 최근 %s ~ %s (이 구간의 상태 변화는 확인할 수 없습니다.)" % [gaps.size(), value_or_unknown(latest.get("startedAt")), value_or_unknown(latest.get("endedAt")) if latest.get("endedAt") != null else "현재"]


static func history_detail_text(event: Dictionary) -> String:
	return "확인 시각: %s\n마지막 확인: %s\n대상: %s\nRun: %s\nTask: %s\nWorker: %s\nAgent: %s\n변화: %s\n수명 상태: %s\nWorker 상태: %s\n결과: %s\n원본 관측 시각: %s\n출처: %s" % [
		value_or_unknown(event.get("receivedAt")), value_or_unknown(event.get("lastReceivedAt")), value_or_unknown(event.get("entityType")),
		value_or_unknown(event.get("runId")), value_or_unknown(event.get("taskId")), value_or_unknown(event.get("dispatchId")),
		value_or_unknown(event.get("agent")), value_or_unknown(event.get("eventType")), value_or_unknown(event.get("lifecycle")),
		value_or_unknown(event.get("workerState")), value_or_unknown(event.get("outcome")), value_or_unknown(event.get("observedAt")),
		value_or_unknown(event.get("source"))]
