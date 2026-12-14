extends RefCounted

const ACTIVITY_TITLES := {"coding": "코드 작성 중", "researching": "자료 확인 중", "planning": "계획 중",
	"reviewing": "검토 중", "testing": "테스트 중", "debugging": "문제 수정 중", "waiting_approval": "승인 확인 중"}

# Observed Provider facts only. No game rewards, album IDs or actor nodes.
static func classify(record: Dictionary) -> Dictionary:
	var event := String(record.get("lastEvent", ""))
	var lifecycle := String(record.get("lifecycle", "unknown"))
	var activity := String(record.get("currentActivity", record.get("state", "unknown")))
	var source: Dictionary = record.get("activitySource", {}) if record.get("activitySource") is Dictionary else {}
	var estimated: bool = source.get("confidence", "") == "heuristic"
	var status := "unknown"
	var text := "활동 확인 중"
	var gesture := "idle"
	var terminal := false
	if event == "session_end" or lifecycle == "disconnected" or not bool(record.get("connected", true)):
		status = "disconnected"
		text = "세션 연결 종료"
		terminal = true
	elif event == "turn_failed" or lifecycle == "failed":
		status = "failed"
		text = "실제 턴 실패"
		gesture = "failed"
		terminal = true
	elif event == "turn_interrupted" or lifecycle == "interrupted":
		status = "interrupted"
		text = "실제 턴 중단"
		gesture = "interrupted"
		terminal = true
	elif event == "turn_completed" or lifecycle == "completed":
		status = "completed"
		text = "응답을 마쳤어요"
		gesture = "turn_done"
		terminal = true
	elif event == "approval":
		status = "approval"
		text = "실제 승인 대기"
		gesture = "waiting"
	elif event == "input_required":
		status = "input"
		text = "실제 입력 대기"
		gesture = "waiting"
	elif event == "session_idle" or lifecycle == "waiting":
		status = "idle"
		text = "실제 세션 대기"
	elif lifecycle == "running" and event != "session_started":
		status = "working"
		text = "실제 " + String(ACTIVITY_TITLES.get(activity, "작업 중"))
		if estimated:
			text += " (추정)"
		gesture = "work"
	var test_result := String(record.get("testResult", ""))
	if test_result in ["passed", "failed"] and status not in ["disconnected", "interrupted"]:
		text = ("테스트 통과 · " if test_result == "passed" else "테스트 실패 · ") + text
	return {"status": status, "activity": activity, "text": text, "gesture": gesture,
		"terminal": terminal, "active": status in ["working", "approval", "input"],
		"estimated": estimated, "test_result": test_result, "record": record.duplicate(true)}


# The same identity check selects either a resident or a temporary role.
static func parent_agent_id(record: Dictionary) -> String:
	var parent: String = record.parentAgentId.strip_edges() if record.get("parentAgentId") is String else ""
	var agent: String = record.agentId.strip_edges() if record.get("agentId") is String else ""
	return parent if parent != agent else ""


static func resident_badge(record: Dictionary, confirming: bool) -> String:
	if record.is_empty():
		return ""
	var provider: String = {"codex": "Codex", "claude": "Claude", "orca": "Orca"}.get(record.get("provider", ""), "")
	if provider.is_empty():
		return ""
	if confirming:
		return "%s 확인 중" % provider
	var state := classify(record)
	if state.status == "working":
		var activity: String = ACTIVITY_TITLES.get(state.activity, "작업 중")
		return "%s %s%s" % [provider, activity, " (추정)" if state.estimated and ACTIVITY_TITLES.has(state.activity) else ""]
	var caption: String = {"approval": "승인 대기", "input": "입력 대기",
		"idle": "대기", "completed": "완료", "failed": "실패", "interrupted": "중단"}.get(state.status, "")
	return "%s %s" % [provider, caption] if not caption.is_empty() else ""


static func queue_before(first: Dictionary, second: Dictionary) -> bool:
	var first_progress: Dictionary = first.get("taskProgress", {}) if first.get("taskProgress") is Dictionary else {}
	var second_progress: Dictionary = second.get("taskProgress", {}) if second.get("taskProgress") is Dictionary else {}
	var first_time := float(first_progress.get("startedAt", first.get("lastEventAt", 0.0)))
	var second_time := float(second_progress.get("startedAt", second.get("lastEventAt", 0.0)))
	return String(first.key) < String(second.key) if first_time == second_time else first_time < second_time
