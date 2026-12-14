extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE LIVE DETAIL FAIL: " + message)


func _click(village: Node, index: int) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = village.get_viewport().get_canvas_transform() * village.resident_nodes[index].sprite_bounds().get_center()
	village._unhandled_input(event)
	event.pressed = false
	village._unhandled_input(event)


func _run() -> void:
	var save_path := "/private/tmp/idle-live-detail-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.orca_history_view.on_history({
		"entries": [{"source": "orca", "entityType": "worker", "runId": "r1",
			"taskId": "t1", "dispatchId": "d1", "lifecycle": "completed",
			"receivedAt": "2026-11-18T00:00:00.000Z", "rawPrompt": "do not expose"}],
		"pollingGaps": [{"startedAt": "2026-11-17T00:00:00.000Z", "endedAt": null}]})
	_check(village.live_sessions_button.visible and "Worker d1" in village.orca_history_view.output.text,
		"historical Orca workers can be viewed with no active sessions")
	_check(village.live_sessions.snapshot().records.is_empty() and village.live_requests.is_empty()
		and "do not expose" not in village.orca_history_view.output.text,
		"history never creates a lease and unlisted fields stay hidden")
	_click(village, 1)
	_check(village.live_detail_panel.visible and "연결된 실제 AI 세션이 없습니다" in village.live_detail_contents.text,
		"resident click explains an unassigned idle resident")
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session({"key": "codex:detail-fixture", "provider": "codex",
		"sessionId": "detail-fixture", "agentId": "worker-a",
		"projectName": "sample-project", "eventSequence": 1, "lastEvent": "tool_started",
		"lastEventAt": 1760000000000, "lifecycle": "running", "currentActivity": "testing",
		"activitySource": {"confidence": "heuristic"}, "connected": true,
		"rawPrompt": "never show this", "taskProgress": {"progressType": "explicit_plan",
			"taskTitle": "기능 확인", "currentStep": "테스트 실행", "completedSteps": 1, "totalSteps": 3,
			"currentActivity": "testing", "latestTool": "Bash", "startedAt": 1759999900000,
			"steps": [{"step": "준비", "status": "completed"}, {"step": "테스트 실행", "status": "in_progress"}]}})
	_check("Codex 테스트 중 (추정)" in village.resident_nodes[0].session_badge_label.text
		and not village.resident_nodes[1].session_badge_label.visible,
		"only the assigned resident shows the provider and live state")
	_click(village, 0)
	var detail: String = village.live_detail_contents.text
	_check(village.live_detail_panel.visible and "detail-fixture" in detail and "worker-a" in detail,
		"click shows the assigned Provider and agent identifiers")
	_check("sample-project" in detail and "기능 확인" in detail and "테스트 실행" in detail,
		"project, task and current step are visible")
	_check("1/3" in detail and "추정" in detail, "only explicit plan progress and activity confidence appear")
	_check("최근 도구: Bash" in detail and "수신 활동 분류: testing" in detail and "마지막 이벤트:" in detail,
		"existing Provider tool, activity and event times are visible")
	_check("준비" in detail and "시작:" in detail, "confirmed plan steps and turn start are visible")
	_check("never show this" not in detail, "unlisted raw fields are not exposed")
	village.save_read_only = true
	village.live_sessions.on_session({"key": "codex:detail-fixture", "provider": "codex",
		"sessionId": "detail-fixture", "parentAgentId": null, "eventSequence": 2, "lastEvent": "approval",
		"lastEventAt": 1760000010000, "lifecycle": "waiting", "currentActivity": "waiting_approval",
		"connected": true, "taskProgress": {"progressType": "event_only", "blockedReason": "승인 필요",
			"latestTool": null, "taskTitle": "기능 확인", "currentStep": null}})
	_check("Codex 승인 대기" in village.resident_nodes[0].session_badge_label.text,
		"the resident badge updates after approval is requested")
	_check("승인 대기" in village.live_detail_contents.text and "1/3" not in village.live_detail_contents.text,
		"live details update without a game tick and do not invent plan progress")
	_check("확인된 대기·오류: 승인 필요" in village.live_detail_contents.text and "<null>" not in village.live_detail_contents.text,
		"only a provided attention reason appears and absent tool data stays hidden")
	_check("Provider 수신 이벤트 · 앱 실행 중 최근 5건" in village.live_detail_contents.text
		and "tool_started" in village.live_detail_contents.text and "approval" in village.live_detail_contents.text,
		"the detail shows both observed events after approval arrives")
	_check("never show this" not in village.live_detail_contents.text,
		"history never exposes unlisted raw Provider fields")
	village._toggle_observation_mode()
	_check(not village.material_label.visible and village.live_queue_label.visible
		and "승인 필요 1건" in village.live_queue_label.text,
		"observation mode hides resources and keeps the pending approval visible")
	village._toggle_observation_mode()
	village._open_live_sessions()
	_check(village.live_session_list.item_count == 1, "session list includes the approval record")
	village.live_session_search.text = "not-present"
	village._refresh_live_session_list()
	_check(village.live_session_list.item_count == 0, "search narrows the visible records")
	village.live_session_search.text = "기능 확인"
	village.live_status_filter.select(2)
	village._refresh_live_session_list()
	_check(village.live_session_list.item_count == 1, "task title search and approval filter work together")
	village.live_provider_filter.select(1)
	village._refresh_live_session_list()
	_check(village.live_session_list.item_count == 0, "provider filter excludes another provider")
	village._reset_live_filters()
	_check(village.live_session_list.item_count == 1 and village.live_session_search.text.is_empty(),
		"reset restores the full filtered session list")
	village._step_live_selection(1)
	_check(village.selected_session_key == "codex:detail-fixture", "keyboard stepping selects a visible session")
	village.save_read_only = false
	village.live_sessions.on_session({"key": "codex:detail-child", "provider": "codex",
		"sessionId": "detail-child", "agentId": "worker-b", "parentAgentId": "detail-fixture",
		"eventSequence": 1, "lastEvent": "tool_started", "lifecycle": "running",
		"currentActivity": "researching", "connected": true})
	village.tick_game(0.25)
	village.live_session_search.text = "detail-child"
	village._refresh_live_session_list()
	village._select_live_session(0)
	detail = village.live_detail_contents.text
	_check("실제 세션 1개 진행" in village.live_queue_label.text and "하위 1건" in village.live_queue_label.text
		and "하위 세션" in village.live_session_list.get_item_text(0),
		"the HUD and session list distinguish a child from its active parent")
	_check(village.selected_session_key == "codex:detail-child" and "하위 세션" in detail
		and "부모: detail-fixture" in detail and "담당 · " + village.content.residents[0].name not in detail
		and village.camera_follow_button.disabled, "a child opens its own details without borrowing the parent's follow target: " + detail.replace("\n", " | "))
	_check(village.temporary_roles.slots.values().any(func(role): return role.key == "codex:detail-child")
		and village.live_sessions.slots.size() == 1 and village.live_sessions.slots[0].key == "codex:detail-fixture"
		and village.live_sessions.queue.is_empty(), "child roles never duplicate the parent's resident or join the resident queue")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE LIVE DETAIL: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
