extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	root.size = Vector2i(1280, 720)
	var world: Node = main.get_node("World")
	await create_timer(0.5).timeout
	var now := Time.get_unix_time_from_system() * 1000.0
	world.agent_slots.on_live_session({"key": "codex:dashboard-gui", "provider": "codex", "sessionId": "dashboard-gui",
		"projectName": "chiikawa_agent_office", "state": "testing", "currentActivity": "testing",
		"lifecycle": "running", "connected": true, "connectionStatus": "connected",
		"lastEvent": "plan", "lastEventAt": now, "eventSequence": 1,
		"taskProgress": {"taskId": "codex:dashboard-gui:turn-1", "provider": "codex",
			"sessionId": "dashboard-gui", "projectName": "chiikawa_agent_office",
			"taskTitle": "대시보드 검증", "currentActivity": "testing", "currentStep": "UI 구현",
			"steps": [{"step": "현황 조사", "status": "completed"}, {"step": "이벤트 연결", "status": "completed"},
				{"step": "UI 구현", "status": "in_progress"}, {"step": "실행 검증", "status": "pending"}],
			"completedSteps": 2, "totalSteps": 4, "progressType": "explicit_plan", "lifecycle": "running",
			"startedAt": now, "updatedAt": now, "lastEventAt": now,
			"latestTool": "commandExecution", "latestToolResult": "running",
			"blockedReason": null, "connectionStatus": "connected"}})
	world.input_router.select_agent(world.live_sessions["codex:dashboard-gui"])
	for frame in range(5):
		await process_frame
	if not world.overview_panel.visible or not world.monitor_panel.visible or not world.monitor_panel.detail_view.progress_bar.visible:
		push_error("TASK DASHBOARD GUI FAIL: overview or plan detail missing")
		quit(1)
		return
	var output := "/private/tmp/chiikawa-task-dashboard.png"
	if root.get_texture().get_image().save_png(output) != OK:
		push_error("TASK DASHBOARD GUI FAIL: screenshot could not be saved")
		quit(1)
		return
	print("TASK DASHBOARD GUI PASS: " + output)
	quit(0)
