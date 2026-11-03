extends SceneTree

# Long rest (docs/SESSION_PRESENCE_PLAN_2026-10-31.md 5절): an open session idle past 15 min walks
# home on every long rest and naps inside (one extra walk if pulled away, then an F2 fallback nap in place), with a dimmed name tag and "쉬는 중 · N분째" detail; real activity, approval,
# disconnect and end take over at once. The clock is injected through the record's lastEventAt.
const AssignmentRules := preload("res://scripts/rules/assignment_rules.gd")
const MINUTE := 60.0 * 1000.0
var failures := 0
var sequence := 0


func _initialize() -> void:
	call_deferred("_run")


func _now() -> float:
	return Time.get_unix_time_from_system() * 1000.0


func _session(provider: String, id: String, event: String, state: String, lifecycle: String, minutes_ago: float) -> Dictionary:
	sequence += 1
	return {"key": "%s:%s" % [provider, id], "provider": provider, "sessionId": id, "agentId": "", "parentAgentId": "",
		"projectName": "office", "state": state, "currentActivity": state, "lifecycle": lifecycle,
		"connected": true, "connectionStatus": "connected", "lastEvent": event, "eventSequence": sequence,
		"lastEventAt": _now() - minutes_ago * MINUTE,
		"taskProgress": {"projectName": "office", "taskTitle": "휴식 검사", "lifecycle": lifecycle, "lastEventAt": _now() - minutes_ago * MINUTE}}


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("SESSION LONG REST FAIL: " + message)


func _frames(count: int) -> void:
	for _frame in range(count):
		await physics_frame


func _rules() -> void:
	var now := _now()
	var base := {"connected": true, "connectionStatus": "connected", "lastEvent": "session_idle", "state": "idle", "lifecycle": "waiting"}
	var at := func(minutes: float) -> Dictionary:
		var record := base.duplicate()
		record.lastEventAt = now - minutes * MINUTE
		return record
	_expect(not AssignmentRules.long_rest(at.call(15.0), now), "Exactly 15 min counted as long rest")
	_expect(AssignmentRules.long_rest(at.call(15.1), now), "15+ min idle was not long rest")
	_expect(not AssignmentRules.long_rest(base, now), "Missing lastEventAt counted as long rest")
	var failed: Dictionary = at.call(30.0)
	failed.lifecycle = "failed"
	_expect(not AssignmentRules.long_rest(failed, now), "Failed session counted as long rest")
	var approval: Dictionary = at.call(30.0)
	approval.lastEvent = "approval"
	approval.state = "waiting_approval"
	_expect(not AssignmentRules.long_rest(approval, now), "Approval wait counted as long rest")
	var working: Dictionary = at.call(30.0)
	working.lastEvent = "tool_started"
	working.state = "coding"
	_expect(not AssignmentRules.long_rest(working, now), "Working session counted as long rest")
	var ended: Dictionary = at.call(30.0)
	ended.lastEvent = "session_end"
	ended.connected = false
	_expect(not AssignmentRules.long_rest(ended, now), "Ended session counted as long rest")


func _walk_until_home(world, index: int) -> bool:
	for _frame in range(4800):
		await physics_frame
		if world.agents[index].route.is_empty():
			return true
	return false


func _run() -> void:
	_rules()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	await _frames(8)
	var slots = world.agent_slots

	# Recent idle keeps the existing stroll.
	var recent := _session("claude", "recent", "session_idle", "idle", "waiting", 1.0)
	slots.on_live_session(recent.duplicate(true))
	var recent_index: int = world.live_sessions[recent.key]
	await _frames(4)
	_expect(not slots.long_resting.has(recent.key) and world.cast.waiting_roam.has(recent_index), "Idle under 15 min did not keep strolling")

	# 15+ min idle: walks home, naps, dimmed tag, detail line; no lifecycle/progress change.
	var idle := _session("claude", "sleepy", "session_idle", "idle", "waiting", 16.0)
	slots.on_live_session(idle.duplicate(true))
	var index: int = world.live_sessions[idle.key]
	var record_before: Dictionary = world.registry.records[idle.key].duplicate(true)
	await _frames(2)
	_expect(slots.long_resting.has(idle.key) and not world.cast.waiting_roam.has(index), "Long idle did not leave the stroll for home")
	_expect(not world.agents[index].route.is_empty() and not slots.long_rest_walked.has(idle.key), "Long idle did not walk home (or used up its extra walk)")
	_expect(world.agent_labels[index].self_modulate.a < 0.9 and world.agent_labels[index].text.contains("쉬는 중"), "Name tag not dimmed / labeled: " + world.agent_labels[index].text)
	var arrived: bool = await _walk_until_home(world, index)
	await _frames(3)
	_expect(arrived and world.agents[index].sleeping and world.agents[index].reaction_kind == "nap", "Did not nap at home with the nap bubble")
	var homes: Array = world.ZONE_INFO.hamlet.interactionPositions
	_expect(world.agents[index].global_position.distance_to(homes[index % homes.size()] + Vector2(0, -24)) < 24.0, "Did not rest at the character's own home")
	await _frames(30)
	_expect(world.agents[index].sleeping, "Nap was cancelled by the controller outside a RestSpot")
	var record_after: Dictionary = world.registry.records[idle.key]
	_expect(record_after.lifecycle == record_before.lifecycle and record_after.taskProgress == record_before.taskProgress and int(record_after.eventSequence) == int(record_before.eventSequence), "Rest staging changed the real record")
	world.monitor_panel.selected_key = idle.key
	world.monitor_panel.refresh()
	_expect(world.monitor_panel.detail_view.detail.text.contains("쉬는 중 · 16분째"), "Detail lacks rest minutes: " + world.monitor_panel.detail_view.detail.text.right(80))
	# The same snapshot again (no new event) keeps the nap.
	slots.on_live_session(world.registry.records[idle.key].duplicate(true))
	await _frames(2)
	_expect(slots.long_resting.has(idle.key) and world.agents[index].sleeping, "A repeated snapshot woke the long rest")
	_expect(world.venue_visits.seated(index), "First long rest did not sleep inside the home")

	# Pulled away mid-rest (event or greeting style): one extra walk home, then inside again.
	var central: Vector2 = world.ZONES.central
	world.venue_visits.release(index)
	world.agents[index].position = central
	world.agents[index].set_sleeping(false)
	await _frames(2)
	_expect(not world.agents[index].route.is_empty() and slots.long_rest_walked.has(idle.key), "Rest pulled away from home did not walk home again")
	arrived = await _walk_until_home(world, index)
	await _frames(3)
	_expect(arrived and world.agents[index].sleeping and world.venue_visits.seated(index), "Extra walk home did not end inside")
	# Extra walk used up (e.g. the walk gave up twice): naps where it stopped, F2 home_sleep 폴백.
	world.venue_visits.release(index)
	world.agents[index].position = central
	world.agents[index].set_sleeping(false)
	await _frames(3)
	var last_row: Dictionary = world.debug_overlay.village_events.back()
	_expect(world.agents[index].route.is_empty() and world.agents[index].sleeping and world.agents[index].visible and not world.venue_visits.seated(index), "Used-up walk did not nap in place")
	_expect(last_row.event_id == "home_sleep" and last_row.reason == "집 지점에 못 감", "No F2 fallback row for the nap away from home: %s" % [last_row])

	# New tool activity: leaves home for the work zone at once.
	var work := _session("claude", "sleepy", "tool_started", "coding", "running", 0.0)
	slots.on_live_session(work.duplicate(true))
	_expect(not slots.long_resting.has(idle.key) and not world.controllers[index].long_rest and world.agent_labels[index].self_modulate.a == 1.0, "New work did not end the rest immediately")
	_expect(world.controllers[index].agent_activity == "coding" and not world.agents[index].sleeping, "New work did not send the character to work")

	# Long idle again: walks home again (every long rest, not once per session); new work cancels the walk at once.
	var again := _session("claude", "sleepy", "session_idle", "idle", "waiting", 20.0)
	slots.on_live_session(again.duplicate(true))
	await _frames(2)
	_expect(slots.long_resting.has(idle.key) and not world.agents[index].route.is_empty(), "Second long rest did not walk home")
	slots.on_live_session(_session("claude", "sleepy", "tool_started", "coding", "running", 0.0))
	_expect(not slots.long_resting.has(idle.key) and world.controllers[index].agent_activity == "coding" and not world.agents[index].sleeping, "New work did not cancel the walk home")
	slots.on_live_session(_session("claude", "sleepy", "session_idle", "idle", "waiting", 20.0))
	await _frames(2)
	_expect(slots.long_resting.has(idle.key) and not world.agents[index].route.is_empty(), "Third long rest did not walk home")
	arrived = await _walk_until_home(world, index)
	await _frames(3)
	_expect(arrived and world.agents[index].sleeping and world.venue_visits.seated(index), "Repeated long rest did not sleep inside the home")
	# Rest resumed while standing at the home spot: no walk, straight back inside.
	slots.exit_long_rest(idle.key)
	await _frames(1)
	_expect(slots.long_resting.has(idle.key) and world.agents[index].route.is_empty(), "Rest at the home spot walked again")
	await _frames(3)
	_expect(world.agents[index].sleeping and world.venue_visits.seated(index), "Rest at the home spot did not go inside")

	# Approval wait takes over immediately.
	var approval := _session("claude", "sleepy", "approval", "waiting_approval", "waiting", 0.0)
	slots.on_live_session(approval.duplicate(true))
	_expect(not slots.long_resting.has(idle.key) and world.controllers[index].agent_activity == "waiting_approval", "Approval did not end the rest immediately")

	# Disconnect ends the nap and freezes as before.
	slots.on_live_session(_session("claude", "sleepy", "session_idle", "idle", "waiting", 25.0))
	await _frames(2)
	_expect(slots.long_resting.has(idle.key), "Fixture: long rest not re-entered before disconnect")
	slots.on_bridge_connection(false)
	_expect(not slots.long_resting.has(idle.key) and world.agent_labels[index].text.contains("연결 끊김"), "Disconnect did not end the rest / show outage")
	slots.on_bridge_connection(true)

	# Close: interrupted end leaves at once and forgets the rest's extra walk.
	var ended: Dictionary = _session("claude", "sleepy", "session_end", "idle", "disconnected", 0.0)
	ended.connected = false
	ended.connectionStatus = "disconnected"
	slots.on_live_session(ended)
	_expect(not world.live_sessions.has(idle.key) and not slots.long_resting.has(idle.key) and not slots.long_rest_walked.has(idle.key), "Closed session did not leave")

	# Codex turn completed but still open for 15+ min: rests at home, not strolling or visiting.
	var codex := _session("codex", "done_turn", "turn_completed", "idle", "completed", 40.0)
	slots.on_live_session(codex.duplicate(true))
	var codex_index: int = world.live_sessions[codex.key]
	await _frames(2)
	_expect(slots.long_resting.has(codex.key) and not world.cast.waiting_roam.has(codex_index), "Open completed Codex session did not rest at home")
	_expect(world.live_sessions.has(codex.key), "Resting Codex session lost its character while open")
	var codex_idle := _session("codex", "idle_turn", "session_idle", "idle", "waiting", 40.0)
	slots.on_live_session(codex_idle.duplicate(true))
	await _frames(2)
	_expect(not world._confirmed_live_npc_idle(world.live_sessions[codex_idle.key]), "Long-resting Codex is still offered to idle visits/events")

	if failures == 0:
		print("SESSION LONG REST PASS: 15 min rule, walk home every rest, inside, extra walk, fallback, nap, dim tag, detail minutes, work/approval/disconnect/end, Codex completed rest")
	quit(1 if failures else 0)
