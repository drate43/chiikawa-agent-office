extends SceneTree

const MonitorRules := preload("res://scripts/rules/monitor_rules.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	# World._ready assigns initial activities after four physics frames.
	# Wait for that producer before measuring a user-driven history transition.
	for _frame in range(6):
		await physics_frame
	await process_frame
	if world.agents.size() != world.CHARACTER_CAST.size() or world.registry.records.size() != world.CHARACTER_CAST.size():
		_fail("Three Mock actors/records missing")
		return
	if not world.input_router.select_actor_at(world.agents[1].global_position + Vector2(0, -48)):
		_fail("World actor click missed")
		return
	if world.selected_agent != 1 or not world.monitor_panel.visible or world.monitor_panel.selected_key != "mock:1":
		_fail("Click did not open selected Mock detail")
		return
	# Overview replacement uses queue_free; inspect after deferred deletion.
	await process_frame
	if world.overview_rows.get_child_count() != world.CHARACTER_CAST.size() or world.agent_badges[1].text.is_empty():
		_fail("Compact dashboard or character badge missing")
		return
	world.monitor_panel.hide()
	world.control_panel.controls_panel.show()
	world.selected_agent = 0
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = world.agents[1].get_global_transform_with_canvas().origin + Vector2(0, -48) * world.camera.zoom.x
	root.push_input(click, true)
	await process_frame
	if world.selected_agent != 0:
		_fail("Viewport left press selected actor before release")
		return
	click.pressed = false
	root.push_input(click, true)
	await process_frame
	if world.selected_agent != 1 or not world.monitor_panel.visible:
		_fail("Viewport mouse click did not select actor")
		return
	world.monitor_panel.follow_button.button_pressed = true
	await process_frame
	await process_frame
	world._process(0.0)
	if world.camera.global_position.distance_to(world.agents[1].global_position) > 0.1:
		_fail("Selected actor camera follow failed")
		return
	var previous_events: int = world.registry.recent("mock:1").size()
	var other_events: int = world.registry.recent("mock:0").size()
	world.cast.assign_agent_state(1, "coding")
	await process_frame
	await process_frame
	print("MONITOR MEASURE expected_events=%d actual_events=%d activity=%s selected=%s/%s history=%s" % [
		previous_events + 1, world.registry.recent("mock:1").size(), world.registry.records["mock:1"].currentActivity,
		world.selected_agent, world.monitor_panel.selected_key, world.registry.recent("mock:1")])
	if world.registry.records["mock:1"].currentActivity != "coding" or world.registry.recent("mock:1").size() != previous_events + 1:
		_fail("Mock activity/history did not update independently")
		return
	world.overview.refresh_monitor()
	if world.registry.recent("mock:0").size() != other_events or world.monitor_panel.detail_view.detail.text.find("coding") == -1:
		_fail("Mock history leaked or detail did not update")
		return
	mode.select(0)
	mode.item_selected.emit(0)
	var time := Time.get_unix_time_from_system() * 1000.0
	var parent := {"key": "claude:parent", "provider": "claude", "sessionId": "parent", "agentId": "", "parentAgentId": "", "projectName": "sample", "state": "coding", "currentActivity": "coding", "lifecycle": "running", "connected": true, "connectionStatus": "connected", "lastEvent": "tool_started", "lastEventAt": time, "eventSequence": 1}
	var child := parent.duplicate(true)
	child.key = "claude:parent:child"
	child.sessionId = "parent:child"
	child.agentId = "child"
	child.parentAgentId = "parent"
	child.currentActivity = "researching"
	child.state = "researching"
	world.agent_slots.on_live_session(parent)
	var fillers := []
	for index in range(world.CHARACTER_CAST.size() - 1):
		fillers.append({"dispatchId": "monitor_main_%d" % index, "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
	world.agent_slots.on_orca_snapshot([{ "id": "monitor_cast_fill", "workers": fillers}], "connected")
	world.agent_slots.on_live_session(child)
	if not world.live_sessions.has(parent.key) or world.live_sessions.has(child.key) or not world.resident_manager.orca_residents.has(child.key):
		_fail("Parent/child sessions missing")
		return
	var count: int = world.resident_manager.orca_residents.size()
	world.agent_slots.on_live_session(child)
	if world.resident_manager.orca_residents.size() != count or world.registry.recent(child.key).size() != 1:
		_fail("Duplicate child session or event")
		return
	world.monitor_panel.show_agent(child.key)
	if world.monitor_panel.detail_view.detail.text.find("부모: parent") == -1:
		_fail("Observed parent relationship missing")
		return
	var plan_session := parent.duplicate(true)
	plan_session.eventSequence = 2
	plan_session.lastEvent = "plan"
	plan_session.taskProgress = {"taskId": "claude:parent:task", "provider": "claude", "sessionId": "parent",
		"parentAgentId": null, "projectName": "sample", "taskTitle": "실제 계획 작업", "currentActivity": "planning",
		"currentStep": "구현", "steps": [{"step": "조사", "status": "completed"}, {"step": "설계", "status": "completed"},
			{"step": "구현", "status": "in_progress"}, {"step": "검증", "status": "pending"}],
		"completedSteps": 2, "totalSteps": 4, "progressType": "explicit_plan", "lifecycle": "running",
		"startedAt": time, "updatedAt": time, "lastEventAt": time, "latestTool": "Read",
		"latestToolResult": "completed", "blockedReason": null, "connectionStatus": "connected"}
	world.agent_slots.on_live_session(plan_session)
	world.input_router.select_agent(world.live_sessions[parent.key])
	if world.monitor_panel.detail_view.detail.text.find("확인된 계획 단계 완료: 2/4 (50%)") == -1 or not world.monitor_panel.detail_view.progress_bar.visible:
		_fail("Observed plan progress missing")
		return
	if world.monitor_panel.detail_view.detail.text.find("✓ 조사") == -1 or world.monitor_panel.detail_view.detail.text.find("다음 단계: 검증") == -1:
		_fail("Checklist or next step missing")
		return
	world.monitor_panel.show_agent(child.key)
	if world.monitor_panel.detail_view.progress_bar.visible or world.monitor_panel.detail_view.detail.text.find("진행률 없음") == -1:
		_fail("Event-only session showed a percentage")
		return
	var approval := child.duplicate(true)
	approval.eventSequence = 2
	approval.lastEvent = "approval"
	approval.currentActivity = "waiting_approval"
	approval.state = "waiting_approval"
	approval.lifecycle = "waiting"
	approval.taskProgress = {"taskId": "claude:child:task", "provider": "claude", "sessionId": "parent:child",
		"currentActivity": "waiting_approval", "currentStep": null, "steps": [], "completedSteps": null,
		"totalSteps": null, "progressType": "event_only", "lifecycle": "waiting", "startedAt": time,
		"lastEventAt": time, "latestTool": "Bash", "latestToolResult": "running",
		"blockedReason": "승인 필요", "connectionStatus": "connected"}
	world.agent_slots.on_live_session(approval)
	if world.monitor_panel.detail_view.detail.text.find("승인 필요") == -1 or world.monitor_panel.detail_view.detail.text.find("해당 Claude Code 또는 Codex 세션") == -1:
		_fail("Approval action was not emphasized")
		return
	var updated := child.duplicate(true)
	updated.eventSequence = 3
	updated.lastEvent = "tool_failed"
	updated.currentActivity = "debugging"
	world.agent_slots.on_live_session(updated)
	world.agent_slots.on_live_session(child)
	if world.registry.records[child.key].currentActivity != "debugging" or world.registry.recent(child.key).size() != 3 or world.registry.status(child.key) == "failed":
		_fail("Out-of-order event or tool failure became whole-task failure")
		return
	world.agent_slots.on_bridge_connection(false)
	if world.registry.status(child.key) != "disconnected" or not world.resident_manager.orca_residents.has(child.key):
		_fail("Disconnected actor was removed")
		return
	var restored := updated.duplicate(true)
	restored.eventSequence = 4
	restored.lastEvent = "tool_started"
	restored.currentActivity = "testing"
	world.agent_slots.on_live_session(restored)
	if world.registry.status(child.key) != "working" or world.registry.recent(child.key).size() != 4:
		_fail("Reconnected snapshot did not restore state")
		return
	world.monitor_panel.filters.provider_filter.select(1)
	world.monitor_panel.refresh()
	if world.monitor_panel.live_list.list_keys.size() != 2:
		_fail("Provider filter failed")
		return
	world.monitor_panel.filters.status_filter.select(1)
	world.monitor_panel.refresh()
	if world.monitor_panel.live_list.list_keys.size() != 1 or world.monitor_panel.live_list.list_keys[0] != child.key:
		_fail("Status filter failed")
		return
	var ended := restored.duplicate(true)
	ended.eventSequence = 5
	ended.lastEvent = "session_end"
	ended.lifecycle = "disconnected"
	ended.connected = false
	ended.connectionStatus = "disconnected"
	world.agent_slots.on_live_session(ended)
	# Explicit session_end now walks to the gate (TASK68); retain the record.
	if not world.resident_manager.orca_residents.has(child.key) or world.resident_manager.orca_residents[child.key].passage_phase != "departing":
		_fail("Ended child did not begin its confirmed departure")
		return
	var departing = world.resident_manager.orca_residents[child.key]
	departing.set_process(false)
	for _tick in range(1000):
		if not world.resident_manager.orca_residents.has(child.key):
			break
		var before: Vector2 = departing.position
		departing._process(0.1)
		if departing.position.distance_to(before) > 10.51:
			_fail("Ended child exceeded natural departure speed")
			return
	if world.registry.status(child.key) != "disconnected" or world.resident_manager.orca_residents.has(child.key) or not world.live_sessions.has(parent.key):
		_fail("Ended child did not leave with retained record and parent actor")
		return
	var history_record := parent.duplicate(true)
	history_record.key = "codex:history"
	history_record.provider = "codex"
	history_record.sessionId = "history"
	for sequence in range(1, 206):
		history_record.eventSequence = sequence
		world.registry.upsert_live(history_record)
	if world.registry.histories[history_record.key].size() != 200 or world.registry.before(history_record.key, 200, 5).size() != 5:
		_fail("Timeline retention or older-event query failed")
		return
	var orca_key := "orca:ctx_monitor_test"
	world.registry.upsert_live({"key": orca_key, "provider": "orca", "sessionId": "ctx_monitor_test",
		"dispatchId": "ctx_monitor_test", "orcaTaskId": "task_monitor_test", "runId": "run_monitor_test",
		"taskTitle": "확인된 Orca 작업", "orcaWorkerState": "blocked", "orcaOutcome": "in_progress",
		"orcaRequiresAction": true, "orcaAttentionCategories": ["question"],
		"providerSessionId": "unverified-provider-session", "currentActivity": "unknown", "lifecycle": "waiting",
		"connected": true, "connectionStatus": "connected", "lastEvent": "worker_blocked",
		"lastEventAt": time, "eventSequence": 1})
	var orca_run := {"id": "run_monitor_test", "derivedStatus": "running",
		"tasks": [{"id": "task_monitor_test", "title": "확인된 Orca 작업", "status": "in_progress"}],
		"workers": [{"dispatchId": "ctx_monitor_test", "taskId": "task_monitor_test", "workerState": "blocked",
			"outcome": "in_progress", "lastEventAt": null}]}
	world.monitor_panel.set_orca_runs([orca_run], "connected")
	world.monitor_panel.show_agent(orca_key)
	var orca_detail: String = world.monitor_panel.detail_view.detail.text
	if orca_detail.find("Worker: ctx_monitor_test\nTask: task_monitor_test\nRun: run_monitor_test") == -1 \
		or orca_detail.find("현재 작업: 확인된 Orca 작업") == -1 or orca_detail.find("Worker 상태: blocked") == -1 \
		or orca_detail.find("결과: in_progress") == -1 or orca_detail.find("조치 필요: 입력 필요\n주의 항목: question") == -1:
		_fail("Confirmed Orca Worker detail is missing")
		return
	if orca_detail.find("마지막 활동: 정보 없음") == -1 or orca_detail.find("Provider 세션") != -1 \
		or orca_detail.find("unverified-provider-session") != -1 or orca_detail.find("경과") != -1 \
		or world.monitor_panel.detail_view.progress_bar.visible or world.monitor_panel.detail_view.timeline.text.begins_with(MonitorRules.format_time(time)):
		_fail("Orca detail invented activity time, provider match, or plan progress")
		return
	orca_run.workers[0].lastEventAt = "2026-10-24T04:05:06Z"
	world.monitor_panel.set_orca_runs([orca_run], "connected")
	if world.monitor_panel.detail_view.detail.text.find("마지막 활동: 2026-10-24T04:05:06Z") == -1:
		_fail("Official Orca activity timestamp is missing")
		return
	# Wrong Run and wrong Worker must never supply another Worker's timestamp.
	var wrong_run := orca_run.duplicate(true)
	wrong_run.id = "run_wrong"
	var wrong_worker := orca_run.duplicate(true)
	wrong_worker.workers[0].dispatchId = "ctx_wrong"
	world.monitor_panel.set_orca_runs([wrong_run, wrong_worker], "connected")
	if world.monitor_panel.detail_view.detail.text.find("마지막 활동: 정보 없음") == -1 or world.monitor_panel.detail_view.detail.text.find("2026-10-24T04:05:06Z") != -1:
		_fail("Wrong Worker/Run reused a previously selected activity timestamp")
		return
	world.monitor_panel.set_orca_runs([], "disconnected")
	if world.monitor_panel.detail_view.detail.text.find("마지막 활동: 정보 없음") == -1 or world.registry.records[orca_key].currentActivity != "unknown":
		_fail("Missing snapshot inferred stale activity")
		return
	world.monitor_panel.set_orca_runs([orca_run], "connected")
	world.monitor_panel.show_agent(orca_key)
	world.monitor_panel.filters.provider_filter.select(3)
	world.monitor_panel.refresh()
	if DisplayServer.get_name() != "headless":
		world.control_panel.resize_ui()
		var fixture_label := Label.new()
		fixture_label.text = "FIXTURE Monitor · actual Live NOT_TESTED"
		fixture_label.position = Vector2(12, 560)
		var fixture_layer := CanvasLayer.new()
		main.add_child(fixture_layer)
		fixture_layer.add_child(fixture_label)
		for _frame in range(3):
			await process_frame
		var detail_scroll: ScrollContainer = world.monitor_panel.detail_view.detail.get_parent().get_parent()
		detail_scroll.scroll_vertical = 92
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image.get_size() != Vector2i(900, 600) or DisplayServer.window_get_size() != Vector2i(900, 600):
			_fail("Monitor GUI is not actual 900x600")
			return
		if image.save_png("res://../docs/images/captures/ui/monitor/task78-monitor-900x600.png") != OK:
			_fail("Monitor GUI capture failed")
			return
		print("MONITOR GUI PASS: actual 900x600; FIXTURE; actual Live NOT_TESTED")
	print("AGENT MONITOR PASS: compact list, badge, click, follow, 2/4 plan, event-only, approval, parent/child, dedup, order, disconnect, reconnect, filters")
	quit(0)


func _fail(message: String) -> void:
	push_error("AGENT MONITOR FAIL: " + message)
	quit(1)
