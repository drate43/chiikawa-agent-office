extends SceneTree

# Session presence source (docs/SESSION_PRESENCE_PLAN_2026-10-31.md 6절 5단계): the detail panel marks
# sessions the Bridge only estimated from log times with "추정"; registered and hook sessions get no mark.
var failures := 0
var sequence := 0


func _initialize() -> void:
	call_deferred("_run")


func _session(id: String, source: String) -> Dictionary:
	sequence += 1
	var now := Time.get_unix_time_from_system() * 1000.0
	var record := {"key": "claude:%s" % id, "provider": "claude", "sessionId": id, "agentId": "", "parentAgentId": "",
		"projectName": "office", "state": "idle", "currentActivity": "idle", "lifecycle": "waiting",
		"connected": true, "connectionStatus": "connected", "lastEvent": "session_idle", "eventSequence": sequence,
		"lastEventAt": now - 60000.0,
		"taskProgress": {"projectName": "office", "taskTitle": "출처 검사", "lifecycle": "waiting", "lastEventAt": now - 60000.0}}
	if not source.is_empty():
		record["presenceSource"] = source
	return record


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("SESSION PRESENCE SOURCE FAIL: " + message)


func _detail_of(world, record: Dictionary) -> String:
	world.agent_slots.on_live_session(record.duplicate(true))
	for _frame in range(3):
		await physics_frame
	world.monitor_panel.selected_key = record.key
	world.monitor_panel.refresh()
	return world.monitor_panel.detail_view.detail.text


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(8):
		await physics_frame
	var estimated: String = await _detail_of(world, _session("est", "estimated"))
	_expect(estimated.contains("추정"), "Estimated session lacks the mark: " + estimated.right(80))
	var registered: String = await _detail_of(world, _session("reg", "registered"))
	_expect(not registered.contains("추정"), "Registered session was marked estimated")
	var hook: String = await _detail_of(world, _session("hook", ""))
	_expect(not hook.contains("추정"), "Hook session (no source) was marked estimated")
	if failures == 0:
		print("SESSION PRESENCE SOURCE PASS: estimated marked, registered and hook unmarked")
	quit(1 if failures else 0)
