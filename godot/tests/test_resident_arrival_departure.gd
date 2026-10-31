extends SceneTree

var _cast_fixture_filled := false

var world
var failures := 0
var child := {"dispatchId": "task68_child", "parentDispatchId": "task68_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
var run := {"id": "task68_fixture", "workers": [
	{"dispatchId": "task68_parent", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "task68_two", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "task68_three", "workerState": "ready", "activity": "unknown"}, child]}
const KEY := "orca:task68_child"

func _initialize() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("TASK68 FAIL: " + message)

func _snapshot() -> void:
	if not _cast_fixture_filled:
		# Occupy the current cast before testing overflow residents.
		var fixture_ids: Array = run.workers.map(func(worker): return worker.dispatchId)
		var fixture_mains: int = run.workers.filter(func(worker): return not fixture_ids.has(worker.get("parentDispatchId", ""))).size()
		for filler in range(fixture_mains, world.CHARACTER_CAST.size()):
			run.workers.append({"dispatchId": "cast_filler_%d" % filler, "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
		_cast_fixture_filled = true
	world.agent_slots.on_orca_snapshot([run], "connected")

func _walk(resident, phase: String) -> void:
	for _tick in range(1000):
		if resident.passage_phase != phase:
			return
		var before: Vector2 = resident.position
		resident._process(0.1)
		_expect(resident.position.distance_to(before) <= 10.51, "Passage teleported")
	_expect(false, "Passage never finished")

# Confirmed success visits the reward counter before leaving (docs/D4_ACTIVITY_MAPPING.md).
func _reward(resident) -> void:
	var received := false
	for _tick in range(1200):
		if resident.passage_phase == "departing":
			_expect(received, "Resident left without receiving the reward")
			return
		world.resident_manager.tick_resident_completion(0.1)
		received = received or world.resident_manager.resident_rewards.get(KEY, {}).get("phase") == "receiving"
		var before: Vector2 = resident.position
		resident._process(0.1)
		_expect(resident.position.distance_to(before) <= 10.51, "Reward trip teleported")
	_expect(false, "Reward visit never finished")

# Success waits for a reward slot; with no safe exit it is removed in place, never walked out.
func _removed_without_passage(key: String) -> bool:
	for _tick in range(1000):
		if not world.resident_manager.orca_residents.has(key):
			return true
		if not world.resident_manager.orca_residents[key].passage_phase.is_empty():
			return false
		world.resident_manager.tick_resident_completion(0.1)
	return false

func _run() -> void:
	var gui := "--gui" in OS.get_cmdline_user_args()
	if gui:
		root.size = Vector2i(900, 600)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	world.set_process(false)
	if gui:
		await _gui()
		return
	_snapshot()
	var resident = world.resident_manager.orca_residents[KEY]
	resident.set_process(false)
	_expect(world.ZONE_INFO.hamlet.entryPoints.has(resident.position), "Resident did not spawn at existing entrance")
	_expect(resident.passage_phase == "arriving" and not resident.strolling and not resident.foraging_enabled, "Arrival did not take visual priority")
	_expect(world.agents.size() == world.CHARACTER_CAST.size() and world.orca_slots.size() == world.CHARACTER_CAST.size() and world.WORLD_SIZE == Vector2i(2048, 1152), "Main slots/layout changed")
	var observed: Dictionary = world.registry.records[KEY].duplicate(true)
	var passage: PackedVector2Array = resident.passage_route.duplicate()
	_snapshot()
	_expect(world.resident_manager.orca_residents[KEY] == resident and resident.passage_route == passage, "Duplicate snapshot restarted arrival")
	resident._process(0.2)
	var frozen: Vector2 = resident.position
	world.agent_slots.on_orca_snapshot([], "disconnected")
	resident._process(10.0)
	_expect(resident.position == frozen and resident.passage_paused, "Disconnect did not freeze arrival")
	_snapshot()
	_expect(world.resident_manager.orca_residents[KEY] == resident and not resident.passage_paused, "Reconnect duplicated resident")
	_walk(resident, "arriving")
	_expect(resident.position == resident.stroll_anchor and resident.strolling, "Arrival did not resume existing stroll")
	_expect(world.registry.records[KEY].currentActivity == observed.currentActivity and world.registry.records[KEY].lifecycle == "running", "Visual arrival changed observed activity/outcome")
	# Confirmed work wins after entry, including activity received while entering.
	child.activity = "coding"
	_snapshot()
	_expect(resident.foraging_enabled and resident.foraging_point != null and not resident.strolling, "Work did not interrupt stroll")
	for _tick in range(1000):
		resident._process(0.1)
		if resident.forage_tween != null:
			break
	var point = resident.foraging_point
	_expect(point != null and resident.forage_tween != null, "Existing work was not reached naturally")
	child.outcome = "succeeded"
	_snapshot()
	_expect(world.registry.status(KEY) == "completed" and world.resident_manager.orca_residents.has(KEY), "Success disappeared before walking out")
	_expect(world.resident_manager.resident_rewards.has(KEY) and point.reserved_by == -1 and resident.forage_tween == null and resident.body_offset == Vector2.ZERO, "Departure did not tidy work")
	_reward(resident)
	_expect(resident.passage_phase == "departing", "Reward visit did not end in departure")
	passage = resident.passage_route.duplicate()
	_snapshot()
	_expect(resident.passage_route == passage, "Duplicate terminal snapshot restarted exit")
	world.agent_slots.on_bridge_connection(false)
	frozen = resident.position
	resident._process(10.0)
	_expect(resident.position == frozen, "Bridge outage did not freeze exit")
	_snapshot()
	_walk(resident, "departing")
	_expect(not world.resident_manager.orca_residents.has(KEY), "Completed exit retained resident")
	_snapshot()
	_expect(not world.resident_manager.orca_residents.has(KEY), "Terminal duplicate respawned resident")
	# Fail/cancel retain existing immediate removal policy, even during entry.
	for outcome in ["failed", "cancelled"]:
		child.dispatchId = "task68_" + outcome
		child.outcome = "in_progress"
		_snapshot()
		var key: String = "orca:" + child.dispatchId
		var visitor = world.resident_manager.orca_residents[key]
		visitor.set_process(false)
		child.outcome = outcome
		_snapshot()
		_expect(not world.resident_manager.orca_residents.has(key), "Failure/cancel policy changed")
	# Unrelated provider session ID and unknown parent cannot prove child identity.
	var unrelated := {"dispatchId": "task68_unrelated", "sessionId": "task68_parent", "parentDispatchId": "missing", "workerState": "ready"}
	run.workers.append(unrelated)
	_snapshot()
	_expect(not world.resident_manager.orca_residents.has("orca:task68_unrelated"), "Guessed provider/parent relationship")
	# Claude explicit session_end is terminal departure, never successful completion.
	var session := {"key": "claude:task68", "provider": "claude", "agentId": "child68", "parentAgentId": "parent68", "sessionId": "task68", "eventSequence": 1, "currentActivity": "researching", "state": "researching", "lifecycle": "running", "connected": true, "connectionStatus": "connected", "lastEvent": "tool_started"}
	world.agent_slots.on_live_session(session.duplicate(true))
	var claude = world.resident_manager.orca_residents[session.key]
	claude.set_process(false)
	_expect(not claude.foraging_enabled, "Work stole arrival movement")
	_walk(claude, "arriving")
	_expect(claude.foraging_enabled, "Arrival did not start latest confirmed work without another snapshot")
	session.eventSequence = 2
	session.lastEvent = "session_end"
	session.lifecycle = "disconnected"
	session.connected = false
	session.connectionStatus = "disconnected"
	world.agent_slots.on_live_session(session.duplicate(true))
	_expect(claude.passage_phase == "departing" and world.registry.status(session.key) != "completed", "Claude end invented success")
	_walk(claude, "departing")
	world.agent_slots.on_live_session(session.duplicate(true))
	_expect(not world.resident_manager.orca_residents.has(session.key), "Claude duplicate end respawned")
	# Both existing entrances blocked: do not cross their obstacle clearance.
	child.dispatchId = "task68_blocked"
	child.outcome = "in_progress"
	_snapshot()
	var blocked = world.resident_manager.orca_residents["orca:task68_blocked"]
	blocked.set_process(false)
	var obstacles = world.blocking_props.duplicate()
	for entry in world.ZONE_INFO.hamlet.entryPoints:
		world.blocking_props.append(entry)
	child.outcome = "succeeded"
	_snapshot()
	_expect(_removed_without_passage("orca:task68_blocked"), "Blocked exits did not remove without walking")
	world.blocking_props.assign(obstacles)
	# No safe route: remove immediately instead of crossing a blocked/absent path.
	child.dispatchId = "task68_unsafe"
	child.outcome = "in_progress"
	_snapshot()
	var unsafe = world.resident_manager.orca_residents["orca:task68_unsafe"]
	unsafe.set_process(false)
	world.path_graph.clear()
	child.outcome = "succeeded"
	_snapshot()
	_expect(_removed_without_passage("orca:task68_unsafe"), "Missing safe exit did not remove without walking")
	print("TASK68 HEADLESS ", "PASS" if failures == 0 else "FAIL", ": Fixture entrance/continuous movement/arrival/stroll/work/tidy/exit/dedup/Orca+Bridge disconnect/reconnect/Claude end/fail/cancel/unsafe exit; Live NOT_TESTED")
	quit(0 if failures == 0 else 1)

func _gui() -> void:
	world.village_view_mode = false
	world.control_panel.update_village_panels()
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	var overlay := CanvasLayer.new()
	overlay.layer = 100
	root.add_child(overlay)
	var label := Label.new()
	label.text = "Task68 FIXTURE | synthetic input | Live NOT_TESTED"
	label.position = Vector2(14, 50)
	label.add_theme_color_override("font_color", Color.BLACK)
	overlay.add_child(label)
	_snapshot()
	var resident = world.resident_manager.orca_residents[KEY]
	world.camera.zoom = Vector2.ONE * 1.5
	world.camera.global_position = Vector2(1700, 540)
	world.camera.force_update_scroll()
	await _capture("enter")
	var origin: Vector2 = resident.position
	var moving := false
	for _frame in range(600):
		await physics_frame
		if not moving and resident.position.distance_to(origin) > 35.0:
			await _capture("enter-walk")
			moving = true
		if resident.passage_phase.is_empty():
			break
	_expect(moving and resident.strolling, "GUI arrival did not walk into existing stroll")
	await _capture("arrive")
	# No teleport or synthetic clock: the same instance starts work then exits.
	child.activity = "coding"
	_snapshot()
	for _frame in range(7200):
		await physics_frame
		world.camera.global_position = resident.position + Vector2(0, -45)
		world.camera.force_update_scroll()
		if resident.forage_tween != null:
			break
	_expect(resident.forage_tween != null, "GUI never reached work")
	await create_timer(0.25).timeout
	await _capture("work")
	var point = resident.foraging_point
	child.outcome = "succeeded"
	_snapshot()
	_expect(resident.passage_phase == "departing" and point.reserved_by == -1, "GUI work not tidied")
	await _capture("tidy")
	var captured_exit := false
	for _frame in range(7200):
		await physics_frame
		if not world.resident_manager.orca_residents.has(KEY):
			break
		world.camera.global_position = resident.position + Vector2(0, -45)
		world.camera.force_update_scroll()
		if not captured_exit and resident.position.distance_to(Vector2(1600, 565)) < 110.0:
			await _capture("exit-walk")
			captured_exit = true
	_expect(captured_exit and not world.resident_manager.orca_residents.has(KEY), "GUI exit did not finish")
	await _capture("removed")
	print("TASK68 GUI ", "PASS" if failures == 0 else "FAIL", ": actual separate 900x600 window, same continuous Fixture enter/arrive/work/tidy/exit/remove; Live NOT_TESTED")
	quit(0 if failures == 0 else 1)

func _capture(phase: String) -> void:
	await process_frame
	await process_frame
	var frame = root.get_texture().get_image()
	_expect(frame.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "GUI dimensions differ")
	_expect(frame.save_png("res://../docs/images/captures/characters/residents/task68-resident-" + phase + ".png") == OK, "Capture failed")
