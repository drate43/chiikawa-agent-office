extends RefCounted

# Selected-agent detail of agent_monitor_panel.gd: Orca Run summary, detail text, plan progress, timeline, info copy.
const MonitorRules := preload("res://scripts/rules/monitor_rules.gd")
const AssignmentRules := preload("res://scripts/rules/assignment_rules.gd")
const COPY_FEEDBACK_MS := 1500

var panel
var orca_run_detail: Label
var copy_info_button: Button
var copy_feedback: Label
var copy_feedback_until := 0
var detail: Label
var timeline: Label
var progress_bar: ProgressBar


func build(live_view: VBoxContainer) -> void:
	var copy_row := HBoxContainer.new()
	live_view.add_child(copy_row)
	copy_info_button = Button.new()
	copy_info_button.name = "CopyAgentInfo"
	copy_info_button.text = "정보 복사"
	copy_info_button.add_theme_font_size_override("font_size", 12)
	copy_info_button.disabled = true
	copy_info_button.pressed.connect(on_copy_pressed)
	copy_row.add_child(copy_info_button)
	copy_feedback = Label.new()
	copy_feedback.name = "CopyAgentInfoFeedback"
	copy_feedback.add_theme_font_size_override("font_size", 12)
	copy_row.add_child(copy_feedback)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 100)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	live_view.add_child(scroll)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(info)
	orca_run_detail = Label.new()
	orca_run_detail.name = "OrcaRunDetail"
	orca_run_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(orca_run_detail)
	detail = Label.new()
	detail.name = "MonitorDetail"
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(detail)
	progress_bar = ProgressBar.new()
	progress_bar.name = "PlanProgress"
	progress_bar.show_percentage = false
	progress_bar.max_value = 100
	info.add_child(progress_bar)
	var history_title := Label.new()
	history_title.text = "최근 이벤트 (최대 20건)"
	info.add_child(history_title)
	timeline = Label.new()
	timeline.name = "AgentTimeline"
	timeline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(timeline)


func tick_copy_feedback() -> void:
	if copy_feedback_until > 0 and Time.get_ticks_msec() >= copy_feedback_until:
		copy_feedback.text = ""
		copy_feedback_until = 0


func render_orca_run() -> void:
	var filters = panel.filters
	if filters.orca_run_filter.selected <= 0 or filters.orca_run_filter.selected - 1 >= filters.orca_runs.size():
		orca_run_detail.text = "Orca 연결: %s · Run %d개" % [filters.orca_connection, filters.orca_runs.size()]
		return
	var run: Dictionary = filters.orca_runs[filters.orca_run_filter.selected - 1]
	var lines := PackedStringArray(["Run: %s · 집계 상태: %s" % [run.get("id", ""), run.get("derivedStatus", "unknown")]])
	for task in run.get("tasks", []):
		lines.append("Task %s · %s · %s" % [task.get("id", ""), task.get("title", ""), task.get("status", "unknown")])
	for worker in run.get("workers", []):
		var categories := PackedStringArray()
		for category in worker.get("attentionCategories", []):
			categories.append(String(category))
		var attention := " · 조치 필요: %s" % ", ".join(categories) if worker.get("requiresAction", false) else ""
		lines.append("Worker %s · %s · %s · 결과 %s · 마지막 활동 %s%s" % [worker.get("dispatchId", ""), MonitorRules.value_or_unknown(worker.get("agent")),
			worker.get("workerState", "unknown"), worker.get("outcome", "unknown"), MonitorRules.orca_activity_time(worker.get("lastEventAt")), attention])
	orca_run_detail.text = "\n".join(lines)


func selected_info_text() -> String:
	var registry = panel.registry
	var key: String = panel.selected_key
	if registry == null or panel.view_mode.selected != 0 or not registry.records.has(key):
		return ""
	return MonitorRules.selected_info_text(registry.records[key], registry.status(key), key)


func on_copy_pressed() -> void:
	var text := selected_info_text()
	if text.is_empty():
		return
	DisplayServer.clipboard_set(text)
	copy_feedback.text = "복사했습니다."
	copy_feedback_until = Time.get_ticks_msec() + COPY_FEEDBACK_MS


func render(behavior: String, zone: String) -> void:
	var registry = panel.registry
	if not registry.records.has(panel.selected_key):
		detail.text = "캐릭터를 선택하세요."
		progress_bar.hide()
		timeline.text = "이벤트 없음"
		return
	var record: Dictionary = registry.records[panel.selected_key]
	if record.get("provider") == "orca":
		_render_orca(record)
		return
	var progress: Dictionary = record.get("taskProgress", {})
	var name_text := String(record.get("characterName", "정보 없음"))
	var parent := String(record.get("parentAgentId", ""))
	var children := PackedStringArray()
	for other_key in registry.records:
		var other: Dictionary = registry.records[other_key]
		if not String(other.get("parentAgentId", "")).is_empty() and other.get("parentAgentId") in [record.get("agentId"), record.get("sessionId")]:
			children.append(String(other.get("agentId", other.get("sessionId", ""))))
	var plan_lines := PackedStringArray()
	var next_step := "정보 없음"
	for step in progress.get("steps", []):
		var step_status := String(step.get("status", "pending"))
		var mark := "✓" if step_status == "completed" else "▶" if step_status == "in_progress" else "○"
		plan_lines.append("%s %s (%s)" % [mark, step.get("step", ""), step_status])
		if next_step == "정보 없음" and step_status == "pending":
			next_step = String(step.get("step", ""))
	var has_plan: bool = progress.get("progressType") == "explicit_plan" and progress.get("totalSteps") != null and int(progress.get("totalSteps")) > 0
	progress_bar.visible = has_plan
	if has_plan:
		progress_bar.value = 100.0 * float(progress.get("completedSteps", 0)) / float(progress.get("totalSteps", 1))
	var progress_text := "확인된 계획 단계 완료: %d/%d (%.0f%%)" % [int(progress.get("completedSteps", 0)),
		int(progress.get("totalSteps", 0)), progress_bar.value] if has_plan else "계획 단계 미관측 · 진행률 없음"
	var elapsed := maxi(0, int((Time.get_unix_time_from_system() * 1000.0 - float(progress.get("startedAt", 0))) / 1000.0))
	var blocked := "" if progress.get("blockedReason") == null else String(progress.get("blockedReason"))
	var action := "\n사용자 조치: 해당 Claude Code 또는 Codex 세션에서 확인해 주세요." if not blocked.is_empty() and record.get("provider") != "mock" else ""
	var source: Dictionary = record.get("activitySource", {})
	var source_text := ""
	if not source.is_empty():
		source_text = "\n활동 근거: %s · %s · %s" % [MonitorRules.value_or_unknown(source.get("event")), MonitorRules.value_or_unknown(source.get("provider")), MonitorRules.value_or_unknown(source.get("sessionId"))]
		if source.has("observedAt"):
			source_text += " · 관측 %s" % MonitorRules.format_time(float(source.observedAt))
	var detail_text := "이름: %s\n구분: %s%s\n세션: %s\n에이전트: %s\n부모: %s\n자식: %s\n프로젝트: %s\n현재 작업: %s\n현재 단계: %s\n다음 단계: %s\n%s\n%s\n활동: %s · 상태: %s\n월드 행동: %s · %s\n최근 도구: %s · 결과: %s\n마지막 활동: %s · 경과 %d초\n연결: %s\n%s%s" % [
		name_text, record.get("provider", "정보 없음"), " (시뮬레이션)" if record.get("provider") == "mock" else "",
		MonitorRules.value_or_unknown(record.get("sessionId", "")), MonitorRules.value_or_unknown(record.get("agentId", "")), MonitorRules.value_or_unknown(parent), MonitorRules.value_or_unknown(", ".join(children)),
		MonitorRules.value_or_unknown(progress.get("projectName", record.get("projectName", ""))), MonitorRules.value_or_unknown(progress.get("taskTitle", "")),
		MonitorRules.value_or_unknown(progress.get("currentStep", "")), next_step, progress_text,
		"\n".join(plan_lines) if has_plan else "완료 이벤트: 최근 이벤트 타임라인에서 확인해 주세요.",
		MonitorRules.value_or_unknown(progress.get("currentActivity", "")), MonitorRules.value_or_unknown(progress.get("lifecycle", "")), behavior, zone,
		MonitorRules.value_or_unknown(progress.get("latestTool", "")), MonitorRules.value_or_unknown(progress.get("latestToolResult", "")),
		MonitorRules.format_time(float(progress.get("lastEventAt", 0))), elapsed,
		MonitorRules.value_or_unknown(progress.get("connectionStatus", "")), blocked, action]
	detail_text += source_text
	var now := Time.get_unix_time_from_system() * 1000.0
	var delegated := AssignmentRules.active_children(registry.records, record)
	if delegated > 0:
		detail_text += "\n서브 %d개 작업 중" % delegated
	elif record.get("worldRole") != "resident" and AssignmentRules.long_rest(record, now):
		detail_text += "\n쉬는 중 · %d분째" % int((now - float(record.get("lastEventAt", 0))) / 60000.0)
	if String(record.get("presenceSource", "")) == "estimated":
		detail_text += "\n추정 · 열림 확인 없이 기록 시간으로 판단"
	_set_detail(detail_text)


func _render_orca(record: Dictionary) -> void:
	progress_bar.hide()
	var worker: Dictionary = {}
	for run in panel.filters.orca_runs:
		if run.get("id") != record.get("runId"):
			continue
		for item in run.get("workers", []):
			if item.get("dispatchId") == record.get("dispatchId"):
				worker = item
				break
		break
	var categories := PackedStringArray()
	for category in record.get("orcaAttentionCategories", []):
		categories.append(String(category))
	var action := MonitorRules.orca_action_label(bool(record.get("orcaRequiresAction", false)), record.get("orcaAttentionCategories", []))
	var role := "세계관 주민 (확인된 자식 Worker)" if record.get("worldRole") == "resident" else "Worker"
	var detail_text := "이름: %s\n구분: Orca\n월드 역할: %s\nWorker: %s\nTask: %s\nRun: %s\n현재 작업: %s\nWorker 상태: %s\n결과: %s\n조치 필요: %s\n주의 항목: %s\n마지막 활동: %s\n연결: %s" % [
		MonitorRules.value_or_unknown(record.get("characterName")), role, MonitorRules.value_or_unknown(record.get("dispatchId")),
		MonitorRules.value_or_unknown(record.get("orcaTaskId")), MonitorRules.value_or_unknown(record.get("runId")),
		MonitorRules.value_or_unknown(record.get("taskTitle")), MonitorRules.value_or_unknown(record.get("orcaWorkerState")),
		MonitorRules.value_or_unknown(record.get("orcaOutcome")), action, MonitorRules.value_or_unknown(", ".join(categories)),
		MonitorRules.orca_activity_time(worker.get("lastEventAt")), MonitorRules.value_or_unknown(record.get("connectionStatus"))]
	if record.get("worldRole") == "resident":
		detail_text += "\n부모 Worker: " + MonitorRules.value_or_unknown(record.get("parentAgentId"))
	var activity := String(record.get("currentActivity", "unknown"))
	if activity != "unknown":
		detail_text += "\n확인된 활동: " + activity
		var evidence: Variant = worker.get("activityEvidence")
		if typeof(evidence) == TYPE_DICTIONARY and evidence.get("source") == "official_worker_transcript":
			detail_text += " · 근거: Orca Worker 기록의 " + String(evidence.get("tool", "unknown"))
	_set_detail(detail_text)


# Shared tail of both detail kinds: social note, write only on change, timeline.
func _set_detail(detail_text: String) -> void:
	if not panel.social_reaction.is_empty():
		detail_text += "\n소셜 연출 (게임 효과): " + panel.social_reaction
	if detail.text != detail_text:
		detail.text = detail_text
	_render_timeline()


func _render_timeline() -> void:
	var registry = panel.registry
	var lines := PackedStringArray()
	var is_orca: bool = registry.records[panel.selected_key].get("provider") == "orca"
	for event in registry.recent(panel.selected_key, 20):
		var event_text := "%s · %s%s" % [event.kind, event.activity, " (시뮬레이션)" if event.simulated else ""]
		lines.append(event_text if is_orca else "%s %s" % [MonitorRules.format_time(float(event.at)), event_text])
	var timeline_text := "\n".join(lines) if not lines.is_empty() else "이벤트 없음"
	if timeline.text != timeline_text:
		timeline.text = timeline_text
