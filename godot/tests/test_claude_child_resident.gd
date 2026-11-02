extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _session(id: String, agent_id: String = "", parent_id: String = "") -> Dictionary:
	return {"key": "claude:" + id, "provider": "claude", "sessionId": id,
		"agentId": agent_id, "parentAgentId": parent_id, "state": "unknown",
		"currentActivity": "unknown", "lifecycle": "running", "connected": true,
		"connectionStatus": "connected", "lastEvent": "session_started",
		"lastEventAt": Time.get_unix_time_from_system() * 1000.0, "eventSequence": 1}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("CLAUDE CHILD RESIDENT FAIL: " + message)


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(12):
		await physics_frame
	var parent := _session("fixture_parent")
	var filler_a := _session("fixture_filler_a")
	var filler_b := _session("fixture_filler_b")
	var child := _session("fixture_parent:fixture_child", "fixture_child", "fixture_parent")
	var key: String = child.key
	world.agent_slots.on_live_session(parent.duplicate(true))
	var parent_slot: int = world.live_sessions[parent.key]
	world.agent_slots.on_live_session(filler_a.duplicate(true))
	world.agent_slots.on_live_session(filler_b.duplicate(true))
	for index in range(3, world.CHARACTER_CAST.size()):
		world.agent_slots.on_live_session(_session("fixture_filler_%d" % index))
	world.agent_slots.on_live_session(child.duplicate(true))
	_expect(world.live_sessions.size() == world.CHARACTER_CAST.size() and not world.live_sessions.has(key), "Full cast assigned a child")
	_expect(world.agents.size() == world.CHARACTER_CAST.size() and world.controllers.size() == world.CHARACTER_CAST.size(), "Child expanded canon actors")
	_expect(world.resident_manager.orca_residents.has(key), "Child did not enter the temporary resident system")
	if not world.resident_manager.orca_residents.has(key):
		quit(1)
		return
	var resident = world.resident_manager.orca_residents[key]
	if not _finish_passage(resident, "arriving"):
		return
	_expect(world.registry.records[key].worldRole == "resident", "Registry role is missing")
	_expect(resident.zone_name == "hamlet" and resident.strolling, "Unknown activity did not stay neutral")
	var history_size: int = world.registry.recent(key).size()
	world.agent_slots.on_live_session(child.duplicate(true))
	_expect(world.resident_manager.orca_residents[key] == resident and world.registry.recent(key).size() == history_size, "Duplicate event changed resident/history")
	_expect(world.input_router.select_actor_at(resident.global_position + Vector2(0, -24)) and world.monitor_panel.selected_key == key, "Click did not select child detail")
	_expect(world.monitor_panel.detail_view.detail.text.contains("부모: fixture_parent") and world.monitor_panel.detail_view.detail.text.contains("에이전트: fixture_child") and world.monitor_panel.detail_view.detail.text.contains("임시 주민"), "Detail lost observed identity")
	world.monitor_panel.show_agent(parent.key)
	_expect(world.monitor_panel.detail_view.detail.text.contains("자식: fixture_child"), "Parent detail lost child link")
	# An Orca-only outage cannot stop an independently connected Claude child.
	world.agent_slots.on_orca_snapshot([], "disconnected")
	_expect(resident.strolling and world.registry.records[key].connected, "Orca outage changed Claude resident")
	child.eventSequence = 2
	child.lastEvent = "tool_started"
	child.state = "coding"
	child.currentActivity = "coding"
	world.agent_slots.on_live_session(child.duplicate(true))
	_expect(resident.zone_name == "meadow" and not resident.route.is_empty(), "Observed coding did not route to work")
	world.camera_director.follow_selected = false
	world.agent_slots.on_live_snapshot([parent.key])
	_expect(world.resident_manager.orca_residents[key] == resident and resident.route.is_empty() and world.registry.status(key) == "disconnected" and world.registry.records[key].lifecycle == "running", "Missing snapshot invented an outcome or kept moving")
	world.agent_slots.on_live_session(child.duplicate(true))
	_expect(world.resident_manager.orca_residents[key] == resident and not resident.route.is_empty() and world.registry.status(key) != "disconnected", "Same-sequence reconnect failed")
	world.agent_slots.on_bridge_connection(false)
	_expect(resident.route.is_empty() and world.registry.status(key) == "disconnected", "Bridge disconnect left child active")
	world.agent_slots.on_live_session(parent.duplicate(true))
	world.agent_slots.on_live_session(child.duplicate(true))
	_expect(world.resident_manager.orca_residents[key] == resident and not resident.route.is_empty(), "Bridge reconnect duplicated or froze child")
	child.eventSequence = 3
	child.lifecycle = "waiting"
	child.state = "waiting_approval"
	child.currentActivity = "waiting_approval"
	world.agent_slots.on_live_session(child.duplicate(true))
	# Approval waiting walks to the plaza request board (docs/D4_ACTIVITY_MAPPING.md).
	_expect(not resident.strolling and resident.zone_name == "central" and resident.status_label.text.contains("조치 필요"), "Approval did not stop work/stroll")
	# Late relationship metadata releases a previously assigned child slot.
	filler_b.eventSequence = 2
	filler_b.lastEvent = "session_end"
	filler_b.lifecycle = "disconnected"
	filler_b.connected = false
	filler_b.connectionStatus = "disconnected"
	world.agent_slots.on_live_session(filler_b.duplicate(true))
	var late := _session("fixture_late")
	world.agent_slots.on_live_session(late.duplicate(true))
	_expect(world.live_sessions.has(late.key), "Ordinary Claude session did not get a canon slot")
	late.eventSequence = 2
	late.agentId = "fixture_late_child"
	late.parentAgentId = "fixture_parent"
	world.agent_slots.on_live_session(late.duplicate(true))
	_expect(world.live_sessions.has(late.key) and world.registry.records[late.key].parentAgentId == "fixture_parent", "Late metadata moved an active child")
	var later_main := _session("fixture_later_main")
	world.agent_slots.on_live_session(later_main.duplicate(true))
	_expect(not world.live_sessions.has(late.key) and world.resident_manager.orca_residents.has(late.key) and world.live_sessions[parent.key] == parent_slot, "New main did not preempt late child")
	_expect(world.resident_manager.orca_residents[late.key].placement_index != resident.placement_index, "Two children overlap their placement")
	# A same-provider Orca record stays independent and cannot suppress a Claude child.
	var run := {"id": "fixture_orca_run", "workers": [
		{"dispatchId": "fixture_orca_parent", "agent": "claude", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "fixture_orca_child", "parentDispatchId": "fixture_orca_parent", "agent": "claude", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]}
	world.agent_slots.on_orca_snapshot([run], "connected")
	var sibling := _session("fixture_parent:fixture_sibling", "fixture_sibling", "fixture_parent")
	world.agent_slots.on_live_session(sibling.duplicate(true))
	_expect(world.resident_manager.orca_residents.has(sibling.key) and world.resident_manager.orca_residents.has("orca:fixture_orca_child") and world.registry.records.has(parent.key) and world.registry.records.has("orca:fixture_orca_parent"), "Provider and Orca records were merged or suppressed")
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	_expect(world.resident_manager.orca_residents.is_empty() and world.registry.status(key) == "disconnected", "Mock mode retained a Live child")
	world.agent_slots.on_live_session(child.duplicate(true))
	_expect(world.resident_manager.orca_residents.is_empty(), "Mock incoming event spawned a resident")
	mode.select(0)
	mode.item_selected.emit(0)
	world.agent_slots.on_live_session(parent.duplicate(true))
	world.agent_slots.on_live_session(filler_a.duplicate(true))
	world.agent_slots.on_live_session(later_main.duplicate(true))
	for index in range(3, world.CHARACTER_CAST.size()):
		world.agent_slots.on_live_session(_session("fixture_restored_filler_%d" % index))
	world.agent_slots.on_live_session(child.duplicate(true))
	world.agent_slots.on_live_session(sibling.duplicate(true))
	_expect(world.resident_manager.orca_residents.has(key) and world.live_sessions.has(parent.key), "Live mode did not restore parent and child")
	# Optional GUI evidence uses these synthetic sessions, never a Live E2E claim.
	if OS.get_cmdline_user_args().has("--fixture-gui"):
		root.size = Vector2i(900, 600)
		world.status_label.text = "Claude 자식 주민 fixture · 합성 이벤트 검증"
		world.camera.global_position = world.resident_manager.orca_residents[key].global_position + Vector2(120, 0)
		world.camera.zoom = Vector2.ONE * 1.55
		world.camera.force_update_scroll()
		world.monitor_panel.show_agent(key)
		for _frame in range(20):
			await process_frame
		_expect(root.get_texture().get_image().save_png("/private/tmp/chiikawa-claude-child-fixture.png") == OK, "Fixture GUI capture failed")
	if not _finish_passage(world.resident_manager.orca_residents[key], "arriving"):
		return
	# SubagentStop is session_end/disconnected, not confirmed success.
	child.eventSequence = 4
	child.lastEvent = "session_end"
	child.lifecycle = "disconnected"
	child.connected = false
	child.connectionStatus = "disconnected"
	world.agent_slots.on_live_session(child.duplicate(true))
	if not _finish_passage(world.resident_manager.orca_residents[key], "departing"):
		return
	_expect(not world.resident_manager.orca_residents.has(key) and world.registry.records[key].lifecycle == "disconnected" and world.registry.status(key) != "completed", "session_end invented success or retained resident")
	world.agent_slots.on_live_session(child.duplicate(true))
	var stale := child.duplicate(true)
	stale.eventSequence = 3
	stale.lastEvent = "tool_started"
	stale.lifecycle = "running"
	stale.connected = true
	world.agent_slots.on_live_session(stale.duplicate(true))
	_expect(not world.resident_manager.orca_residents.has(key), "Stale event respawned ended child")
	_expect(world.live_sessions.has(parent.key), "Child end released parent")
	for lifecycle in ["completed", "failed", "interrupted"]:
		var terminal := _session("fixture_" + lifecycle, "child_" + lifecycle, "fixture_parent")
		world.agent_slots.on_live_session(terminal.duplicate(true))
		terminal.eventSequence = 2
		terminal.lifecycle = lifecycle
		terminal.lastEvent = "turn_" + lifecycle
		world.agent_slots.on_live_session(terminal.duplicate(true))
		if lifecycle == "completed" and not _finish_passage(world.resident_manager.orca_residents[terminal.key], "departing"):
			return
		_expect(not world.resident_manager.orca_residents.has(terminal.key) and world.registry.records[terminal.key].lifecycle == lifecycle, "Explicit terminal lifecycle was changed or retained")
	for identity in [["agent_only", ""], ["", "parent_only"]]:
		var unconfirmed := _session("fixture_unconfirmed_" + identity[0] + identity[1], identity[0], identity[1])
		world.agent_slots.on_live_session(unconfirmed)
		_expect(not world.resident_manager.orca_residents.has(unconfirmed.key), "Incomplete child identity was treated as a resident")
	if failures == 0:
		print("CLAUDE CHILD RESIDENT PASS: parent/child slots, click/detail, duplicates, activity, disconnect/reconnect, session_end, outcomes, Mock/Live, independent Orca residents")
	quit(1 if failures else 0)


# Advance the real passage route with a bounded synthetic clock; never teleport.
func _finish_passage(actor, phase: String) -> bool:
	if actor.passage_phase != phase:
		push_error("CLAUDE CHILD RESIDENT FAIL: Expected " + phase + " passage")
		quit(1)
		return false
	var was_processing: bool = actor.is_processing()
	actor.set_process(false)
	for _tick in range(1000):
		if actor.passage_phase != phase:
			actor.set_process(was_processing)
			return true
		var before: Vector2 = actor.position
		actor._process(0.1)
		if actor.position.distance_to(before) > 10.51:
			push_error("CLAUDE CHILD RESIDENT FAIL: Passage exceeded natural walking speed")
			quit(1)
			return false
	push_error("CLAUDE CHILD RESIDENT FAIL: " + phase + " passage exceeded 100 synthetic seconds")
	quit(1)
	return false
