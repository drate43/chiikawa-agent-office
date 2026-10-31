extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	var workers := []
	for index in range(world.CHARACTER_CAST.size() + 1):
		workers.append({"dispatchId": "ctx_orca_test_%d" % index, "taskId": "task_orca_test", "agent": "codex",
			"workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "unknown"})
	workers[0]["requiresAction"] = true
	workers[0]["attentionCategories"] = ["unverifiable"]
	var run := {"id": "run_orca_test", "objective": "read-only test", "derivedStatus": "running",
		"tasks": [{"id": "task_orca_test", "title": "읽기 전용 작업", "status": "dispatched", "parentId": null}],
		"workers": workers}
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.orca_slots.size() != world.CHARACTER_CAST.size() or world.agents.size() != world.CHARACTER_CAST.size() or not world.registry.records.has("orca:ctx_orca_test_8"):
		_fail("Orca workers exceeded the three-character pool or disappeared from the monitor")
		return
	for index in range(world.CHARACTER_CAST.size()):
		var key := "orca:ctx_orca_test_%d" % index
		var slot: int = world.orca_slots[key]
		if world.registry.records[key].currentActivity != "unknown" or world.controllers[slot].action_point != null or world.actor_keys[slot] != key:
			_fail("Unknown Orca activity was inferred or assigned to the wrong actor")
			return
	if world.agent_badges[0].text.find("마을 산책 중") == -1 or world.registry.records["orca:ctx_orca_test_0"].lastEventAt != 0.0 or world.registry.records["orca:ctx_orca_test_0"].has("activitySource"):
		_fail("Unknown activity or unobserved event time was shown as confirmed data")
		return
	if world.registry.records["orca:ctx_orca_test_0"].lifecycle != "running":
		_fail("Coordinator liveness attention was mistaken for a blocked Worker")
		return
	world.input_router.select_actor_at(world.agents[0].global_position + Vector2(0, -48))
	if world.monitor_panel.selected_key != "orca:ctx_orca_test_0":
		_fail("Clicking an Orca character did not open its Worker detail")
		return
	if world.monitor_panel.detail_view.detail.text.find("활동 근거:") != -1:
		_fail("Unknown Orca activity acquired Provider provenance")
		return
	if world.monitor_panel.detail_view.detail.text.find("조치 필요: 상태 확인 권장") == -1:
		_fail("Unverifiable liveness was displayed as a user approval request")
		return
	workers[0]["activity"] = "researching"
	workers[0]["activityEvidence"] = {"source": "official_worker_transcript", "tool": "read"}
	workers[0]["lastEventAt"] = 1730000000000.0
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.registry.records["orca:ctx_orca_test_0"].currentActivity != "researching" or world.controllers[0].agent_activity != "researching":
		_fail("Verified Orca reading did not start the existing foraging behavior")
		return
	world.monitor_panel.show_agent("orca:ctx_orca_test_0")
	if world.monitor_panel.detail_view.detail.text.find("확인된 활동: researching · 근거: Orca Worker 기록의 read") == -1:
		_fail("Verified Orca activity evidence is missing from Worker detail")
		return
	workers[0]["activity"] = "testing"
	workers[0]["activityEvidence"] = {"source": "official_worker_transcript", "tool": "shell"}
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.registry.records["orca:ctx_orca_test_0"].currentActivity != "testing" or world.controllers[0].agent_activity != "testing":
		_fail("Verified Orca test command did not start the existing exam behavior")
		return
	workers[0]["activity"] = "unknown"
	workers[0]["activityEvidence"] = null
	workers[0]["lastEventAt"] = null
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.registry.records["orca:ctx_orca_test_0"].currentActivity != "unknown" or world.controllers[0].agent_activity != "idle":
		_fail("Unverified Orca activity did not return to neutral behavior")
		return
	var provider := {"key": "codex:unmatched", "provider": "codex", "sessionId": "unmatched", "state": "coding",
		"currentActivity": "coding", "lifecycle": "running", "connected": true, "connectionStatus": "connected",
		"lastEvent": "tool_started", "lastEventAt": Time.get_unix_time_from_system() * 1000.0, "eventSequence": 1}
	world.agent_slots.on_live_session(provider)
	if world.live_sessions.has(provider.key) or not world.registry.records.has(provider.key):
		_fail("Unverified Codex session created a duplicate character")
		return
	world.monitor_panel.filters.orca_run_filter.select(1)
	world.monitor_panel.refresh()
	if world.monitor_panel.detail_view.orca_run_detail.text.find("run_orca_test") == -1 or world.monitor_panel.agent_list.item_count != world.CHARACTER_CAST.size() + 1:
		_fail("Orca Run group or overflow Worker list is missing")
		return
	var key := "orca:ctx_orca_test_1"
	var sequence: int = world.registry.records[key].eventSequence
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.registry.records[key].eventSequence != sequence:
		_fail("Duplicate Orca snapshot changed the event history")
		return
	world.agent_slots.on_orca_snapshot([run], "disconnected")
	if world.registry.status(key) != "disconnected":
		_fail("Orca connection loss became a completed Worker")
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.registry.records[key].eventSequence != sequence + 1 or world.registry.records[key].connectionStatus != "connected":
		_fail("Orca reconnect did not restore the same Worker")
		return
	workers[1]["requiresAction"] = true
	workers[1]["attentionCategories"] = ["question"]
	world.agent_slots.on_orca_snapshot([run], "connected")
	# D4: a confirmed question/approval/input wait waits at the request board (waiting_approval), not at rest.
	if world.registry.records[key].lifecycle != "waiting" or world.registry.records[key].taskProgress.blockedReason.find("question") == -1 or world.controllers[1].agent_activity != "waiting_approval":
		_fail("Orca attention did not remain visible while the actor waited")
		return
	if world.agent_badges[1].text.find("조치 필요") == -1:
		_fail("Orca attention was absent from the character bubble")
		return
	workers[2]["workerState"] = "failed"
	workers[2]["outcome"] = "failed"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.registry.status("orca:ctx_orca_test_2") != "failed" or world.agent_badges[2].text.find("오류 발생") == -1:
		_fail("Failed Worker was shown as success")
		return
	workers[2]["workerState"] = "ready"
	workers[2]["outcome"] = "in_progress"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.registry.status("orca:ctx_orca_test_2") != "failed":
		_fail("Older Worker status reversed a terminal result")
		return
	workers[0]["workerState"] = "succeeded"
	workers[0]["dispatchStatus"] = "completed"
	workers[0]["outcome"] = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.registry.status("orca:ctx_orca_test_0") != "completed" or not world.agent_slots.orca_completion_elapsed.has("orca:ctx_orca_test_0"):
		_fail("Confirmed Worker completion did not start the reward reaction")
		return
	var actor = world.agents[0]
	var point = world.controllers[0].action_point
	actor.route_index = actor.route.size() - 1
	actor.global_position = point.action_position
	actor._arrive()
	await create_timer(0.35).timeout
	for _frame in range(180):
		await physics_frame
		if world.agent_slots.reward_return_targets.has("orca:ctx_orca_test_0"):
			break
	if not world.agent_slots.reward_return_targets.has("orca:ctx_orca_test_0") or actor.carry_kind != "reward":
		_fail("Completed Worker did not carry a collected reward home")
		return
	actor.global_position = world.agent_slots.reward_return_targets["orca:ctx_orca_test_0"]
	actor._arrive()
	world._process(0.1)
	if world.orca_slots.has("orca:ctx_orca_test_0") or world.registry.status("orca:ctx_orca_test_0") != "completed" or world.actor_keys[0] != "":
		_fail("Completed Worker did not return its actor to Idle while preserving history")
		return
	print("ORCA WORLD PASS: three actors, overflow list, unknown activity/time, click detail, no duplicate actor, Run group, dedup, disconnect/reconnect, attention, failed vs success, terminal order, completion-to-idle")
	quit(0)


func _fail(message: String) -> void:
	push_error("ORCA WORLD FAIL: " + message)
	quit(1)
