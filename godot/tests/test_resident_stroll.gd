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
	var child := {"dispatchId": "ctx_stroll_child", "parentDispatchId": "ctx_stroll_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
	var run := {"id": "run_stroll", "workers": [
		{"dispatchId": "ctx_stroll_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}, child,
		{"dispatchId": "ctx_stroll_main_a", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "ctx_stroll_main_b", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]}
	# Occupy the current cast before testing overflow residents.
	var fixture_ids: Array = run.workers.map(func(worker): return worker.dispatchId)
	var fixture_mains: int = run.workers.filter(func(worker): return not fixture_ids.has(worker.get("parentDispatchId", ""))).size()
	for filler in range(fixture_mains, world.CHARACTER_CAST.size()):
		run.workers.append({"dispatchId": "cast_filler_%d" % filler, "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	var key := "orca:ctx_stroll_child"
	var resident = world.resident_manager.orca_residents[key]
	# Drive only the resident clock: deterministic synthetic time, no Bridge input.
	resident.set_process(false)
	if not _finish_passage(resident, "arriving"):
		return
	resident.stroll_random.seed = 44
	var bounds: Rect2 = world.ZONE_INFO["hamlet"]["bounds"]
	var moving_ticks := 0
	var paused_ticks := 0
	var arrivals := 0
	var previous_moving := false
	for tick in range(600):
		var before: Vector2 = resident.position
		var route_before: PackedVector2Array = resident.route.duplicate()
		var pause_before: float = resident.pause_remaining
		world.agent_slots.on_orca_snapshot([run], "connected")
		if resident.route != route_before or resident.pause_remaining != pause_before:
			_fail("Duplicate snapshot restarted a stroll or pause")
			return
		resident._process(0.1)
		var distance: float = before.distance_to(resident.position)
		var moving := distance > 0.01
		if moving:
			moving_ticks += 1
		else:
			paused_ticks += 1
		if previous_moving and not moving:
			arrivals += 1
			if resident.pause_remaining < 1.8 or resident.pause_remaining > 4.0:
				_fail("Arrival did not start a bounded 2–4 second pause")
				return
		previous_moving = moving
		if not bounds.has_point(resident.position) or resident.position.distance_to(resident.stroll_anchor) > 70.1 or distance > 5.51:
			_fail("Neutral stroll escaped bounds or exceeded natural walking speed")
			return
		if not resident.route.is_empty() and resident.position.distance_to(resident.route[-1]) > 60.1:
			_fail("Neutral walk exceeded the short segment bound")
			return
	if moving_ticks < 20 or paused_ticks < 100 or arrivals < 3 or world.registry.records[key].currentActivity != "unknown":
		_fail("Neutral resident did not alternate bounded walks and pauses without inventing work")
		return
	# Losing either Orca or the raw Bridge freezes autonomous motion too.
	for source in ["orca", "bridge"]:
		if source == "orca":
			world.agent_slots.on_orca_snapshot([run], "disconnected")
		else:
			world.agent_slots.on_bridge_connection(false)
		var frozen: Vector2 = resident.position
		for _tick in range(100):
			resident._process(0.1)
		if resident.position != frozen or resident.strolling or resident.stroll_when_arrived or not resident.route.is_empty() or world.registry.status(key) != "disconnected":
			_fail("Disconnect allowed an autonomous stroll or changed lifecycle")
			return
		world.agent_slots.on_orca_snapshot([run], "connected")
		for _tick in range(60):
			resident._process(0.1)
		if world.resident_manager.orca_residents[key] != resident or resident.position.distance_to(frozen) < 1.0 or not resident.strolling:
			_fail("Reconnect did not resume the same neutral resident")
			return
	child["requiresAction"] = true
	child["attentionCategories"] = ["question"]
	world.agent_slots.on_orca_snapshot([run], "connected")
	# Confirmed user-action waiting walks to the plaza request board (docs/D4_ACTIVITY_MAPPING.md).
	if resident.zone_name != "central" or not world.resident_manager.attention_points.has(key):
		_fail("User-action waiting did not reserve the plaza request board")
		return
	for _tick in range(600):
		if resident.route.is_empty():
			break
		resident._process(0.1)
	var waiting_position: Vector2 = resident.position
	for _tick in range(100):
		resident._process(0.1)
	if resident.position != waiting_position or resident.strolling or resident.stroll_when_arrived or not resident.status_label.text.contains("조치 필요") or world.registry.records[key].lifecycle != "waiting":
		_fail("User-action waiting was treated as neutral strolling")
		return
	child["requiresAction"] = false
	child["attentionCategories"] = []
	child["activity"] = "idle"
	world.agent_slots.on_orca_snapshot([run], "connected")
	# From the plaza board it walks home first, then resumes strolling there.
	for _tick in range(600):
		if resident.strolling:
			break
		resident._process(0.1)
	if not resident.strolling or world.registry.records[key].currentActivity != "idle":
		_fail("Connected idle did not resume neutral strolling")
		return
	# Interrupt a live stroll; the verified route begins at the current position.
	for _tick in range(80):
		if not resident.route.is_empty():
			break
		resident._process(0.1)
	if resident.route.is_empty():
		_fail("Neutral resident did not resume a walk after its pause")
		return
	var work_start: Vector2 = resident.position
	child["activity"] = "coding"
	child["activityEvidence"] = {"source": "official_worker_transcript", "tool": "apply_patch"}
	world.agent_slots.on_orca_snapshot([run], "connected")
	if resident.position != work_start or resident.strolling or resident.stroll_when_arrived or resident.zone_name != "meadow" or resident.route.is_empty() or resident.route[-1] != resident.foraging_point.action_position:
		_fail("Verified activity failed to cancel the stroll and route without teleporting")
		return
	resident._process(0.1)
	if resident.position.distance_to(work_start) < 1.0 or resident.position.distance_to(work_start) > 10.51:
		_fail("Work route did not advance naturally")
		return
	for _tick in range(250):
		resident._process(0.1)
	child["activity"] = "unknown"
	world.agent_slots.on_orca_snapshot([run], "connected")
	for _tick in range(300):
		resident._process(0.1)
	if not resident.strolling or not bounds.has_point(resident.position):
		_fail("Returning from work did not resume strolling after arrival without another snapshot")
		return
	child["outcome"] = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not _finish_reward(resident, world.resident_manager) or not _finish_passage(resident, "departing"):
		return
	if world.resident_manager.orca_residents.has(key) or world.registry.status(key) != "completed" or world.agents.size() != world.CHARACTER_CAST.size():
		_fail("Confirmed completion failed to remove only the temporary resident")
		return
	print("RESIDENT STROLL PASS: 60s bounded walks/pauses, duplicate snapshots, Orca/Bridge freeze/reconnect, user-action waiting, idle, verified work interruption, automatic return, completion; synthetic time/input only")
	quit(0)


func _fail(message: String) -> void:
	push_error("RESIDENT STROLL FAIL: " + message)
	quit(1)


# Confirmed success visits the reward counter before leaving (docs/D4_ACTIVITY_MAPPING.md).
func _finish_reward(actor, manager) -> bool:
	var key: String = manager.orca_residents.find_key(actor)
	if not manager.resident_rewards.has(key):
		push_error("RESIDENT STROLL FAIL: Confirmed success did not queue a reward visit")
		quit(1)
		return false
	var was_processing: bool = actor.is_processing()
	actor.set_process(false)
	var received := false
	for _tick in range(1200):
		if actor.passage_phase == "departing":
			actor.set_process(was_processing)
			if not received:
				push_error("RESIDENT STROLL FAIL: Resident left without receiving the reward")
				quit(1)
				return false
			return true
		manager.tick_resident_completion(0.1)
		received = received or manager.resident_rewards.get(key, {}).get("phase") == "receiving"
		var before: Vector2 = actor.position
		actor._process(0.1)
		if actor.position.distance_to(before) > 10.51:
			push_error("RESIDENT STROLL FAIL: Reward trip exceeded natural walking speed")
			quit(1)
			return false
	push_error("RESIDENT STROLL FAIL: Reward visit exceeded 120 synthetic seconds")
	quit(1)
	return false


# Advance the real passage route with a bounded synthetic clock; never teleport.
func _finish_passage(actor, phase: String) -> bool:
	if actor.passage_phase != phase:
		push_error("RESIDENT STROLL FAIL: Expected " + phase + " passage")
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
			push_error("RESIDENT STROLL FAIL: Passage exceeded natural walking speed")
			quit(1)
			return false
	push_error("RESIDENT STROLL FAIL: " + phase + " passage exceeded 100 synthetic seconds")
	quit(1)
	return false
