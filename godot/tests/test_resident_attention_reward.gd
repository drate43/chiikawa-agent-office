extends SceneTree

var world

func _initialize() -> void:
	call_deferred("_run")

func _record(key: String, lifecycle: String, activity: String, outcome: String = "in_progress") -> void:
	var session := {"key": key, "provider": "orca", "sessionId": key, "worldRole": "resident",
		"connectionStatus": "connected", "connected": true, "lifecycle": lifecycle,
		"currentActivity": activity, "orcaOutcome": outcome,
		"lastEvent": "worker_completed" if outcome == "succeeded" else "worker_updated",
		"eventSequence": int(world.registry.records.get(key, {}).get("eventSequence", 0)) + 1}
	world.registry.upsert_live(session)
	world.resident_manager.update_orca_resident(key, lifecycle, activity)

func _step() -> void:
	world.resident_manager.tick_resident_completion(1.0 / 60.0)
	await physics_frame

func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(5): await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	for controller in world.controllers: controller.set_process(false)
	var key := "orca:attention-reward-fixture"
	_record(key, "running", "idle")
	if not world.resident_manager.orca_residents.has(key): return _fail("Resident not created")
	var resident = world.resident_manager.orca_residents[key]
	for frame in range(2400):
		await _step()
		if resident.passage_phase.is_empty(): break
	_record(key, "waiting", "waiting_approval")
	if resident.zone_name != "central" or not world.resident_manager.attention_points.has(key): return _fail("Approval did not reserve central waiting space")
	var attention = world.resident_manager.attention_points[key]
	var owner: int = resident.get_instance_id()
	for frame in range(2400):
		await _step()
		if resident.route.is_empty(): break
	if resident.position.distance_to(attention.action_position) > 1.0: return _fail("Approval resident did not arrive")
	_record(key, "running", "planning")
	if attention.reserved_by == owner or world.resident_manager.attention_points.has(key): return _fail("New work retained attention reservation")
	_record(key, "completed", "unknown", "succeeded")
	var progress: Dictionary = world.registry.records[key].taskProgress.duplicate(true)
	_record(key, "completed", "unknown", "succeeded")
	if world.resident_manager.resident_rewards.size() != 1: return _fail("Duplicate success duplicated reward visit")
	var receiving := false
	for frame in range(7200):
		if not world.resident_manager.orca_residents.has(key): break
		var previous: Vector2 = resident.position
		await _step()
		if is_instance_valid(resident) and resident.position.distance_to(previous) > 3.0: return _fail("Reward trip teleported")
		if world.resident_manager.resident_rewards.has(key) and world.resident_manager.resident_rewards[key].phase == "receiving": receiving = true
	if not receiving or world.resident_manager.orca_residents.has(key): return _fail("Successful resident did not receive and walk out")
	if world.registry.records[key].taskProgress != progress: return _fail("Game reward mutated observed progress")
	for point in world.interactions.central:
		if point.reserved_by == owner: return _fail("Reward leaked a reservation")
	var other := "orca:unconfirmed-end-fixture"
	_record(other, "running", "idle")
	_record(other, "completed", "unknown", "unknown")
	if world.resident_manager.resident_rewards.has(other): return _fail("Unconfirmed completion invented a reward")
	print("RESIDENT ATTENTION REWARD PASS: central approval arrival, work releases place, confirmed success walks to reward then exits, duplicate/unknown results and observed progress preserved")
	quit(0)

func _fail(message: String) -> void:
	push_error("RESIDENT ATTENTION REWARD FAIL: " + message)
	quit(1)
