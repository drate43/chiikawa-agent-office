extends SceneTree

const CAPTURE := "/private/tmp/chiikawa-task06-fixture-gui.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	root.size = Vector2i(1280, 720)
	var fixture_label := Label.new()
	fixture_label.text = "TEST FIXTURE · 실제 Codex 세션 아님"
	fixture_label.position = Vector2(300, 8)
	fixture_label.add_theme_color_override("font_color", Color("#9c2828"))
	var fixture_layer := CanvasLayer.new()
	fixture_layer.layer = 100
	root.add_child(fixture_layer)
	fixture_layer.add_child(fixture_label)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	var key := "codex:fixture-provider"
	var session := {"key": key, "provider": "codex", "sessionId": "fixture-provider",
		"state": "testing", "currentActivity": "testing", "lifecycle": "running",
		"connected": true, "connectionStatus": "connected", "lastEvent": "tool_started",
		"lastEventAt": Time.get_unix_time_from_system() * 1000.0, "eventSequence": 1,
		"activitySource": {"event": "tool_started", "provider": "codex", "sessionId": "fixture-provider", "observedAt": Time.get_unix_time_from_system() * 1000.0}}
	world.agent_slots.on_live_session(session.duplicate(true))
	if not world.live_sessions.has(key):
		_fail("Fixture Provider session did not receive a character")
		return
	var index: int = world.live_sessions[key]
	var actor = world.agents[index]
	var controller = world.controllers[index]
	controller._process(2.0)
	if controller.action_point == null or controller.action_point.kind != "ExamDesk":
		_fail("Testing did not reserve an exam action")
		return
	world.input_router.select_agent(index)
	if world.monitor_panel.detail_view.detail.text.find("활동 근거: tool_started · codex · fixture-provider") == -1 or world.monitor_panel.detail_view.progress_bar.visible:
		_fail("Confirmed source was missing or an unobserved plan was inferred")
		return
	for result in ["failed", "passed"]:
		session.eventSequence += 1
		session.lastEvent = "tool_failed" if result == "failed" else "tool_completed"
		session.testResult = result
		world.agent_slots.on_live_session(session.duplicate(true))
		if result == "failed":
			var point = controller.action_point
			actor.route.clear()
			actor.global_position = point.action_position
			actor._arrive()
			controller._process(0.3)
		if controller.behavior_state == "Arriving":
			controller._process(0.3)
		if controller.behavior_state != "Reacting" or actor.reaction_kind != "test_" + result:
			_fail("Verified %s result did not play its reaction: %s / %s / %s" % [result, controller.behavior_state, actor.reaction_kind, controller.pending_test_result])
			return
		await create_timer(1.0).timeout
	session.erase("testResult")
	session.eventSequence += 1
	session.lastEvent = "tool_completed"
	world.agent_slots.on_live_session(session.duplicate(true))
	if actor.reaction_kind in ["test_passed", "test_failed"] or controller.current_animation in ["exam_passed", "exam_failed"]:
		_fail("Unknown result reused a verified test reaction")
		return
	session.eventSequence += 1
	session.lastEvent = "turn_completed"
	session.state = "completed"
	session.currentActivity = "completed"
	session.lifecycle = "completed"
	session.activitySource = {"event": "turn_completed", "provider": "codex", "sessionId": "fixture-provider"}
	controller.dwell_remaining = 0.0
	world.agent_slots.on_live_session(session.duplicate(true))
	controller._process(2.0)
	if controller.agent_activity != "completed" or controller.action_point == null or controller.zone_name != "central":
		_fail("Testing to Completed did not select the reward action")
		return
	session.eventSequence += 1
	session.lastEvent = "tool_started"
	session.state = "testing"
	session.currentActivity = "testing"
	session.lifecycle = "running"
	session.activitySource = {"event": "tool_started", "provider": "codex", "sessionId": "fixture-provider"}
	controller.dwell_remaining = 0.0
	world.agent_slots.on_live_session(session.duplicate(true))
	controller._process(2.0)
	session.eventSequence += 1
	session.state = "debugging"
	session.currentActivity = "debugging"
	session.activitySource = {"event": "tool_started", "provider": "codex", "sessionId": "fixture-provider"}
	controller.dwell_remaining = 0.0
	world.agent_slots.on_live_session(session.duplicate(true))
	controller._process(2.0)
	controller.dwell_remaining = 0.0
	controller._process(2.0)
	if controller.agent_activity != "debugging" or controller.action_point == null or controller.action_point.kind != "TrainingMonster":
		_fail("Testing to Debugging did not select the hunting action: %s / %s / %s" % [controller.agent_activity, controller.behavior_state, controller.action_point.kind if controller.action_point != null else "none"])
		return
	if DisplayServer.get_name() == "headless":
		print("PROVIDER FIXTURE HEADLESS PASS: verified failed/passed, unknown result, testing to completed/debugging, source panel")
		quit(0)
		return
	world.input_router.select_agent(index)
	await process_frame
	var scroll: ScrollContainer = world.monitor_panel.detail_view.detail.get_parent().get_parent()
	scroll.scroll_vertical = 10000
	await process_frame
	RenderingServer.force_draw()
	if root.get_texture().get_image().save_png(CAPTURE) != OK:
		_fail("Fixture GUI screenshot could not be saved")
		return
	print("PROVIDER FIXTURE GUI PASS: verified failed/passed, unknown result, testing to completed/debugging, source panel; " + CAPTURE)
	quit(0)


func _fail(message: String) -> void:
	push_error("PROVIDER FIXTURE GUI FAIL: " + message)
	quit(1)
