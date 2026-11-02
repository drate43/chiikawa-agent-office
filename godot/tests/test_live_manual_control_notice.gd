extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	var notice: Label = main.find_child("ManualControlNotice", true, false)
	await process_frame
	# Live mode (default since 03d0963) hides an unassigned Agent 1, so it is neither controllable nor noticed.
	if not _expect(not notice.visible and not world.agents[0].controlled, "Unassigned Agent 1 needs no notice in Live mode"):
		return
	var first := _session("first")
	world.agent_slots.on_live_session(first)
	await process_frame
	if not _expect(world.live_sessions.get(first.key) == 0 and not world.agents[0].controlled and notice.is_visible_in_tree() and world.control_panel.controls_host.get_global_rect().encloses(notice.get_global_rect()) and "조작할 수 없습니다" in notice.text, "Live Agent 1 needs a visible manual-control notice at 900x600"):
		return
	var second := _session("second")
	world.agent_slots.on_live_session(second)
	world.agent_slots.release_live_session(first.key)
	await process_frame
	if not _expect(world.live_sessions.get(second.key) == 1 and not notice.visible, "An Agent 2 session must not show the Agent 1 notice"):
		return
	world.orca_slots["orca:fixture"] = 0
	world.agents[0].controlled = false
	await process_frame
	if not _expect(notice.visible, "An Orca Live assignment in slot 0 needs the same notice"):
		return
	world.orca_slots.erase("orca:fixture")
	world.agents[0].controlled = true
	await process_frame
	if not _expect(not notice.visible, "Notice must clear after the live assignment is released"):
		return
	print("LIVE MANUAL CONTROL NOTICE PASS: unassigned, Agent 1 Live, Agent 2 Live, Orca slot, release")
	quit(0)


func _session(id: String) -> Dictionary:
	return {"key": "claude:" + id, "provider": "claude", "sessionId": id, "agentId": "", "parentAgentId": "",
		"projectName": "office", "state": "idle", "currentActivity": "idle", "lifecycle": "running",
		"connected": true, "connectionStatus": "connected", "lastEvent": "session_started", "eventSequence": 1,
		"taskProgress": {"projectName": "office", "taskTitle": "조작 안내", "lifecycle": "running"}}


func _expect(ok: bool, message: String) -> bool:
	if ok:
		return true
	push_error("LIVE MANUAL CONTROL NOTICE FAIL: " + message)
	quit(1)
	return false
