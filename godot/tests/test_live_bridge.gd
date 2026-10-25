extends SceneTree

var test_keys: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world: Node = main.get_node("World")
	await create_timer(0.5).timeout
	var bridge: Node = null
	for child in world.get_children():
		if child.get_script() == load("res://scripts/live_agent_bridge.gd"):
			bridge = child
			break
	if bridge == null or not bridge.was_open:
		_fail("WebSocket did not connect")
		return
	var suffix := str(Time.get_ticks_usec())
	var claude_key := "claude:test-a-" + suffix
	var codex_key := "codex:test-b-" + suffix
	test_keys = [claude_key, codex_key]
	await _send(claude_key, "coding")
	await _send(codex_key, "researching")
	await create_timer(0.5).timeout
	if not world.live_sessions.has(claude_key) or not world.live_sessions.has(codex_key):
		_fail("Expected two live sessions")
		return
	var a: int = world.live_sessions[claude_key]
	var b: int = world.live_sessions[codex_key]
	world.input_router.select_agent(a)
	if world.monitor_panel.selected_key != claude_key or world.monitor_panel.detail_view.detail.text.find("claude") == -1 or world.registry.recent(claude_key).is_empty():
		_fail("Authenticated Live event did not reach the selected monitor")
		return
	if a == b or world.agents[a].task_state != "coding" or world.agents[b].task_state != "researching":
		_fail("Sessions did not route independently")
		return
	if world.agents[a].route.is_empty() or world.agents[b].route.is_empty():
		_fail("Live event did not create zone routes")
		return
	var start_position: Vector2 = world.agents[a].global_position
	await create_timer(1.0).timeout
	if world.agents[a].global_position.distance_to(start_position) < 1.0:
		_fail("Live agent did not move toward the assigned zone: index=%d position=%s route_index=%d velocity=%s sessions=%s" % [a, world.agents[a].global_position, world.agents[a].route_index, world.agents[a].velocity, world.live_sessions])
		return
	if world.agent_labels[a].text.find("Live") == -1 or world.agent_labels[b].text.find("Live") == -1:
		_fail("Live mode labels missing")
		return
	await _send(codex_key, "testing")
	await create_timer(0.2).timeout
	if world.agent_slots.live_records[codex_key].get("currentActivity") != "testing" or world.agent_labels[b].text.find("testing") == -1:
		_fail("Live status UI did not update immediately")
		return
	if world.agents[b].task_state == "testing":
		_fail("Live movement changed before aggregation and arrival")
		return
	var current_route: PackedVector2Array = world.agents[b].route
	world.agents[b].route_index = current_route.size() - 1
	world.agents[b].global_position = current_route[-1]
	await physics_frame
	await create_timer(0.3).timeout
	world.controllers[b].dwell_remaining = 0.0
	await create_timer(1.7).timeout
	if world.agents[b].task_state != "testing":
		_fail("Aggregated testing event did not reach the exam zone")
		return
	bridge.socket.close()
	await create_timer(0.2).timeout
	if world.registry.status(claude_key) != "disconnected" or not world.live_sessions.has(claude_key):
		_fail("Monitor removed a Live actor on connection loss")
		return
	await create_timer(3.0).timeout
	await create_timer(0.3).timeout
	if not bridge.was_open or not world.live_sessions.has(claude_key) or not world.live_sessions.has(codex_key):
		_fail("Live sessions did not restore after WebSocket reconnect")
		return
	if world.registry.status(claude_key) != "working":
		_fail("Monitor snapshot did not restore Live status")
		return
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	if world.live_sessions.has(claude_key) or world.live_sessions.has(codex_key):
		_fail("Mock mode did not release Live agents")
		return
	mode.select(0)
	mode.item_selected.emit(0)
	await create_timer(3.0).timeout
	if not world.live_sessions.has(claude_key) or not world.live_sessions.has(codex_key):
		_fail("Live mode did not restore sessions from snapshot")
		return
	await _send(claude_key, "")
	await _send(codex_key, "")
	test_keys.clear()
	print("LIVE BRIDGE PASS: authenticated WebSocket, independent sessions, movement targets, immediate UI, dwell, Mock/Live switch, reconnect")
	quit(0)


func _send(key: String, state: String) -> void:
	var request := HTTPRequest.new()
	root.add_child(request)
	var token := FileAccess.get_file_as_string("res://.agent_bridge_token").strip_edges()
	var kind := "session_end" if state.is_empty() else "tool_started"
	var tool := "Edit" if state == "coding" else "Bash" if state == "testing" else "Read"
	var parts := key.split(":")
	var body := JSON.stringify({"provider": parts[0], "sessionId": parts[1], "kind": kind, "tool": tool, "commandKind": "test" if state == "testing" else "other"})
	request.request("http://127.0.0.1:8765/event", ["Authorization: Bearer " + token, "Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	await request.request_completed
	request.queue_free()


func _fail(message: String) -> void:
	push_error("LIVE BRIDGE FAIL: " + message)
	call_deferred("_cleanup_failure")


func _cleanup_failure() -> void:
	for key in test_keys:
		await _send(key, "")
	quit(1)
