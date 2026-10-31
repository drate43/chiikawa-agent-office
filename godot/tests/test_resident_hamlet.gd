extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	# Synthetic snapshots must remain isolated from a locally running Bridge.
	world.live_bridge.set_process(false)
	for _frame in range(12):
		await physics_frame
	if world.ZONES.size() != world.ZONE_INFO.size() or not world.ZONES.has("hamlet") or world.camera.limit_right != world.WORLD_SIZE.x:
		_fail("Expanded village or camera limit is missing")
		return
	var map_id: RID = world.navigation_region.get_navigation_map()
	NavigationServer2D.map_force_update(map_id)
	for zone_id in ["battle", "exam", "central"]:
		var route: PackedVector2Array = NavigationServer2D.map_get_path(map_id, world.ZONES[zone_id], world.ZONES["hamlet"], true)
		if route.is_empty() or route[-1].distance_to(world.ZONES["hamlet"]) > 16.0:
			_fail("Residential zone is disconnected from " + zone_id)
			return
	var workers := [
		{"dispatchId": "ctx_parent", "parentDispatchId": null, "taskId": "task_parent", "agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "ctx_child", "parentDispatchId": null, "taskId": "task_child", "agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "ctx_unverified", "parentDispatchId": "ctx_missing", "taskId": "task_parent", "agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "unknown"},
	]
	var run := {"id": "run_resident_test", "derivedStatus": "running", "tasks": [
		{"id": "task_parent", "title": "부모 작업", "status": "dispatched"},
		{"id": "task_child", "title": "자식 작업", "status": "dispatched"}], "workers": workers}
	# Occupy the current cast before testing overflow residents.
	var fixture_ids: Array = run.workers.map(func(worker): return worker.dispatchId)
	var fixture_mains: int = run.workers.filter(func(worker): return not fixture_ids.has(worker.get("parentDispatchId", ""))).size()
	for filler in range(fixture_mains, world.CHARACTER_CAST.size()):
		run.workers.append({"dispatchId": "cast_filler_%d" % filler, "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.controllers[1].action_point != null or world.registry.records["orca:ctx_child"].currentActivity != "unknown":
		_fail("Unconfirmed child was sent to the residential zone")
		return
	workers[1]["parentDispatchId"] = "ctx_parent"
	world.agent_slots.on_orca_snapshot([run], "connected")
	var child_key := "orca:ctx_child"
	if world.orca_slots.get(child_key) != 1 or world.registry.records[child_key].get("parentAgentId") != "ctx_parent":
		_fail("Confirmed child did not keep its free cast slot and verified parent")
		return
	# A later main takes the child's cast slot; the child enters the resident passage.
	workers.append({"dispatchId": "ctx_main_extra", "taskId": "task_parent", "agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "unknown"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.registry.records[child_key].get("worldRole") != "resident" or world.registry.records[child_key].get("parentAgentId") != "ctx_parent":
		_fail("Confirmed child did not receive resident role and real parent ID")
		return
	if world.registry.records["orca:ctx_unverified"].get("worldRole") != "worker" or not String(world.registry.records["orca:ctx_unverified"].get("parentAgentId", "")).is_empty():
		_fail("Unverified parent was treated as a confirmed relationship")
		return
	if world.orca_slots.has(child_key) or world.agents.size() != world.CHARACTER_CAST.size() or world.controllers.size() != world.CHARACTER_CAST.size() or world.resident_manager.orca_residents.size() != 1:
		_fail("Resident consumed or expanded the main character pool")
		return
	var resident = world.resident_manager.orca_residents[child_key]
	if not _finish_passage(resident, "arriving"):
		return
	if resident.zone_name != "hamlet" or world.controllers[0].action_point != null or world.controllers[2].action_point != null:
		_fail("Resident and ordinary Worker neutral destinations are mixed up")
		return
	if not resident.status_label.text.contains("상태 미확인") or world.registry.records[child_key].currentActivity != "unknown":
		_fail("Unknown child activity acquired an inferred activity")
		return
	if world.orca_slots.size() != world.CHARACTER_CAST.size() or world.orca_slots.get("orca:ctx_main_extra") != 1 or world.orca_slots.get("orca:ctx_parent") != 0 or world.orca_slots.get("orca:ctx_unverified") != 2:
		_fail("Resident blocked a main slot or changed existing main Worker mapping: " + str(world.orca_slots))
		return
	var sequence: int = world.registry.records[child_key].eventSequence
	for _snapshot in range(3):
		world.agent_slots.on_orca_snapshot([run], "connected")
	if world.resident_manager.orca_residents.size() != 1 or world.resident_manager.orca_residents[child_key] != resident or world.registry.records[child_key].eventSequence != sequence:
		_fail("Repeated snapshots duplicated a resident or its event history")
		return
	if not world.input_router.select_actor_at(resident.global_position + Vector2(0, -24)) or world.monitor_panel.selected_key != child_key:
		_fail("Clicking a resident did not open its Worker detail")
		return
	world.monitor_panel.show_agent("orca:ctx_child")
	if not world.monitor_panel.detail_view.detail.text.contains("월드 역할: 세계관 주민") or not world.monitor_panel.detail_view.detail.text.contains("부모 Worker: ctx_parent"):
		_fail("Resident detail lost its verified parent relationship")
		return
	workers[1]["activity"] = "coding"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if resident.zone_name != "meadow" or resident.route.is_empty() or world.registry.records[child_key].currentActivity != "coding":
		_fail("Confirmed child was locked in the residential zone during real work")
		return
	var before_route: Vector2 = resident.global_position
	await create_timer(0.5).timeout
	var travel_distance: float = resident.global_position.distance_to(before_route)
	if travel_distance < 3.0 or travel_distance > 100.0:
		_fail("Resident movement did not advance naturally: " + str(travel_distance))
		return
	world.agent_slots.on_orca_snapshot([run], "disconnected")
	if world.resident_manager.orca_residents.get(child_key) != resident or world.registry.status(child_key) != "disconnected" or world.registry.records[child_key].lifecycle != "running" or not resident.route.is_empty():
		_fail("Disconnect completed, removed, or kept moving the resident")
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.resident_manager.orca_residents.get(child_key) != resident or resident.route.is_empty():
		_fail("Reconnect duplicated the resident or failed to restore its route")
		return
	world.agent_slots.on_bridge_connection(false)
	if world.resident_manager.orca_residents.get(child_key) != resident or world.registry.status(child_key) != "disconnected" or not resident.route.is_empty():
		_fail("Raw Bridge disconnect removed a resident or left stale activity moving")
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	# Missing membership proves no lifecycle outcome and cannot evict a resident.
	world.agent_slots.on_orca_snapshot([], "connected")
	if world.resident_manager.orca_residents.get(child_key) != resident:
		_fail("Missing snapshot membership was treated as completion")
		return
	var sibling := {"dispatchId": "ctx_sibling", "parentDispatchId": "ctx_parent", "taskId": "task_child", "agent": "codex", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
	workers.append(sibling)
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.resident_manager.orca_residents.size() != 2 or world.resident_manager.orca_residents["orca:ctx_sibling"].position.distance_to(resident.position) < 30.0 or world.orca_slots.size() != world.CHARACTER_CAST.size():
		_fail("A second confirmed child was hidden, overlapped, or consumed a main slot")
		return
	var partial_run := run.duplicate(true)
	partial_run["workers"] = [workers[1]]
	world.agent_slots.on_orca_snapshot([partial_run], "connected")
	if world.resident_manager.orca_residents.get(child_key) != resident or world.registry.records[child_key].worldRole != "resident":
		_fail("A previously confirmed same-Run child lost its identity when its parent was absent")
		return
	workers[1]["workerState"] = "succeeded"
	workers[1]["outcome"] = "succeeded"
	workers[1]["dispatchStatus"] = "completed"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _finish_reward(resident, world.resident_manager) or not _finish_passage(resident, "departing"):
		return
	if world.resident_manager.orca_residents.has(child_key) or world.registry.status(child_key) != "completed" or world.orca_slots.size() != world.CHARACTER_CAST.size():
		_fail("Confirmed child completion failed to remove only the temporary resident")
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	workers[1]["workerState"] = "ready"
	workers[1]["outcome"] = "in_progress"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.resident_manager.orca_residents.has(child_key) or world.registry.status(child_key) != "completed":
		_fail("Duplicate terminal or stale active snapshot respawned the child")
		return
	# Failed and interrupted outcomes leave too, without being shown as success.
	for outcome in ["failed", "cancelled"]:
		var terminal_child := {"dispatchId": "ctx_child_" + outcome, "parentDispatchId": "ctx_parent", "taskId": "task_child", "agent": "codex", "workerState": "blocked", "outcome": "in_progress", "activity": "unknown"}
		workers.append(terminal_child)
		world.agent_slots.on_orca_snapshot([run], "connected")
		var terminal_key: String = "orca:" + terminal_child.dispatchId
		if not world.resident_manager.orca_residents.has(terminal_key) or world.resident_manager.orca_residents[terminal_key].zone_name != "hamlet":
			_fail("Initially blocked confirmed child did not appear as a neutral resident")
			return
		terminal_child["outcome"] = outcome
		world.agent_slots.on_orca_snapshot([run], "connected")
		if world.resident_manager.orca_residents.has(terminal_key) or world.registry.status(terminal_key) != ("failed" if outcome == "failed" else "interrupted"):
			_fail("Failed or interrupted child did not leave with retained lifecycle")
			return
	sibling["outcome"] = "failed"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not world.resident_manager.orca_residents.is_empty():
		_fail("Terminal residents remained in the active resident collection")
		return
	var foreign_run := {"id": "run_foreign", "workers": [{"dispatchId": "ctx_foreign", "parentDispatchId": "ctx_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]}
	world.agent_slots.on_orca_snapshot([run, foreign_run], "connected")
	if world.resident_manager.orca_residents.has("orca:ctx_foreign") or world.registry.records["orca:ctx_foreign"].worldRole != "worker":
		_fail("A parent in a different Run confirmed a false resident relationship")
		return
	workers.append({"dispatchId": "ctx_mock_mode", "parentDispatchId": "ctx_parent", "taskId": "task_child", "agent": "codex", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not world.resident_manager.orca_residents.has("orca:ctx_mock_mode"):
		_fail("Active resident missing before Mock mode switch")
		return
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not world.resident_manager.orca_residents.is_empty():
		_fail("Mock-only mode kept a Live resident visible")
		return
	mode.select(0)
	mode.item_selected.emit(0)
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not world.resident_manager.orca_residents.has("orca:ctx_mock_mode"):
		_fail("Resident was not restored after returning to Live mode")
		return
	print("RESIDENT HAMLET PASS: connected village, separate neutral child, three main slots, stable mapping, duplicate snapshots, click/detail, observed activity/movement, disconnect/reconnect, missing membership, terminal removal and stale outcome protection")
	quit(0)


func _fail(message: String) -> void:
	push_error("RESIDENT HAMLET FAIL: " + message)
	quit(1)


# Confirmed success visits the reward counter before leaving (docs/D4_ACTIVITY_MAPPING.md).
func _finish_reward(actor, manager) -> bool:
	var key: String = manager.orca_residents.find_key(actor)
	if not manager.resident_rewards.has(key):
		push_error("RESIDENT HAMLET FAIL: Confirmed success did not queue a reward visit")
		quit(1)
		return false
	var was_processing: bool = actor.is_processing()
	actor.set_process(false)
	var received := false
	for _tick in range(1200):
		if actor.passage_phase == "departing":
			actor.set_process(was_processing)
			if not received:
				push_error("RESIDENT HAMLET FAIL: Resident left without receiving the reward")
				quit(1)
				return false
			return true
		manager.tick_resident_completion(0.1)
		received = received or manager.resident_rewards.get(key, {}).get("phase") == "receiving"
		var before: Vector2 = actor.position
		actor._process(0.1)
		if actor.position.distance_to(before) > 10.51:
			push_error("RESIDENT HAMLET FAIL: Reward trip exceeded natural walking speed")
			quit(1)
			return false
	push_error("RESIDENT HAMLET FAIL: Reward visit exceeded 120 synthetic seconds")
	quit(1)
	return false


# Advance the real passage route with a bounded synthetic clock; never teleport.
func _finish_passage(actor, phase: String) -> bool:
	if actor.passage_phase != phase:
		push_error("RESIDENT HAMLET FAIL: Expected " + phase + " passage")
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
			push_error("RESIDENT HAMLET FAIL: Passage exceeded natural walking speed")
			quit(1)
			return false
	push_error("RESIDENT HAMLET FAIL: " + phase + " passage exceeded 100 synthetic seconds")
	quit(1)
	return false
