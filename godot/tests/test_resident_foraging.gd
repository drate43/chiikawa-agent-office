extends SceneTree

var _cast_fixture_filled := false

var world
var resident
var child := {"dispatchId": "forage_child", "parentDispatchId": "forage_parent", "workerState": "ready", "outcome": "in_progress", "activity": "researching"}
var workers := [
	{"dispatchId": "forage_parent", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "forage_two", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "forage_three", "workerState": "ready", "activity": "unknown"}]
var run: Dictionary
const KEY := "orca:forage_child"

func _initialize() -> void:
	call_deferred("_run")

func _snapshot() -> void:
	if not _cast_fixture_filled:
		# Occupy the current cast before testing overflow residents.
		var fixture_ids: Array = run.workers.map(func(worker): return worker.dispatchId)
		var fixture_mains: int = run.workers.filter(func(worker): return not fixture_ids.has(worker.get("parentDispatchId", ""))).size()
		for filler in range(fixture_mains, world.CHARACTER_CAST.size()):
			run.workers.append({"dispatchId": "cast_filler_%d" % filler, "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
		_cast_fixture_filled = true
	world.agent_slots.on_orca_snapshot([run], "connected")

func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	world.set_process(false)
	workers.append(child)
	run = {"id": "resident_forage_fixture", "workers": workers}
	_snapshot()
	resident = world.resident_manager.orca_residents[KEY]
	resident.set_process(false)
	if not _finish_passage(resident, "arriving"):
		return
	resident._process(0.01)
	var bush = resident.foraging_point
	assert(bush == world.interactions.forest_marron[0] and bush.reserved_by == resident.get_instance_id())
	assert(world.orca_slots.size() == world.CHARACTER_CAST.size() and not world.orca_slots.has(KEY))
	assert(not bush.reserve(0, "researching"))
	var saved_route = resident.route.duplicate()
	_snapshot()
	assert(resident.foraging_point == bush and resident.route == saved_route)
	resident.position = bush.action_position
	resident.route.clear()
	resident._process(0.01)
	assert(bush.animation_state == "working" and resident.forage_tween != null)
	var observed: Dictionary = world.registry.records[KEY].duplicate(true)
	var tween = resident.forage_tween
	_snapshot()
	assert(resident.forage_tween == tween)
	await create_timer(0.4).timeout
	assert(resident.body_offset != Vector2.ZERO and bush.motion_phase > 0.0)
	await create_timer(0.65).timeout
	assert(bush.reservation_state in ["depleted", "regrowing"] and bush.reserved_by == -1)
	assert(resident.forage_tween == null and resident.body_offset == Vector2.ZERO)
	assert(world.registry.records[KEY] == observed)
	resident._process(0.1)
	assert(resident.foraging_point == null)
	bush._process(25.0)
	resident._process(3.0)
	assert(resident.foraging_point == bush)
	# Three cast members own their own points while the resident waits and retries.
	child.activity = "unknown"
	_snapshot()
	assert(bush.reserved_by == -1 and not resident.foraging_enabled)
	for index in range(3):
		workers[index].activity = "researching"
	_snapshot()
	var cast_points: Array = []
	for controller in world.controllers:
		cast_points.append(controller.action_point)
	child.activity = "researching"
	_snapshot()
	resident._process(0.1)
	assert(not cast_points.has(resident.foraging_point))
	for index in range(3):
		assert(cast_points[index].reserved_by == index)
	# Each independent cancellation path releases the lease and body tween.
	for cancel in ["approval", "activity", "disconnect", "bridge"]:
		child.activity = "researching"
		child.requiresAction = false
		child.attentionCategories = []
		_snapshot()
		resident._process(1.1)
		var point = resident.foraging_point
		assert(point != null)
		resident.route.clear()
		resident._process(0.01)
		if cancel == "approval":
			child.requiresAction = true
			child.attentionCategories = ["approval"]
			_snapshot()
		elif cancel == "activity":
			child.activity = "unknown"
			_snapshot()
		elif cancel == "disconnect":
			world.agent_slots.on_orca_snapshot([], "disconnected")
		else:
			world.agent_slots.on_bridge_connection(false)
		assert(point.reserved_by == -1 and point.work_tween == null)
		assert(resident.forage_tween == null and resident.body_offset == Vector2.ZERO)
	child.requiresAction = false
	child.attentionCategories = []
	child.activity = "researching"
	_snapshot()
	# All-busy polling leaves every existing owner untouched and resumes when free.
	var held: Array = []
	for point in world.interactions.forest_marron:
		if point.reserve(900, "researching"):
			held.append(point)
	resident._process(1.1)
	assert(resident.foraging_point == null and resident.forage_cooldown > 0.0)
	for point in held:
		point.release(900)
	resident._process(1.1)
	var final_point = resident.foraging_point
	child.outcome = "failed"
	_snapshot()
	assert(not world.resident_manager.orca_residents.has(KEY) and final_point.reserved_by == -1)
	assert(world.registry.records[KEY].lifecycle == "failed")
	# Unknown is neutral; terminal success only removes, never comes from cycles.
	assert(world.registry.records[KEY].currentActivity == "researching")
	for terminal in ["succeeded", "cancelled", "remove"]:
		child.dispatchId = "forage_" + terminal
		child.outcome = "in_progress"
		_snapshot()
		var key: String = "orca:" + child.dispatchId
		var visitor = world.resident_manager.orca_residents[key]
		visitor.set_process(false)
		if not _finish_passage(visitor, "arriving"):
			return
		visitor._process(0.1)
		var point = visitor.foraging_point
		assert(point != null)
		if terminal == "remove":
			world.resident_manager.orca_residents.erase(key)
			visitor.free()
		else:
			child.outcome = terminal
			_snapshot()
			if terminal == "succeeded" and not (_finish_reward(visitor, world.resident_manager) and _finish_passage(visitor, "departing")):
				return
		assert(not world.resident_manager.orca_residents.has(key) and point.reserved_by == -1)
	print("RESIDENT FORAGING PASS: fixture start/reserve/dedup/body/bush/cadence/regrow/three-cast/cancel/failure; no AI progress inferred")
	quit(0)


# Confirmed success visits the reward counter before leaving (docs/D4_ACTIVITY_MAPPING.md).
func _finish_reward(actor, manager) -> bool:
	var key: String = manager.orca_residents.find_key(actor)
	if not manager.resident_rewards.has(key):
		push_error("RESIDENT FORAGING FAIL: Confirmed success did not queue a reward visit")
		quit(1)
		return false
	var was_processing: bool = actor.is_processing()
	actor.set_process(false)
	var received := false
	for _tick in range(1200):
		if actor.passage_phase == "departing":
			actor.set_process(was_processing)
			if not received:
				push_error("RESIDENT FORAGING FAIL: Resident left without receiving the reward")
				quit(1)
				return false
			return true
		manager.tick_resident_completion(0.1)
		received = received or manager.resident_rewards.get(key, {}).get("phase") == "receiving"
		var before: Vector2 = actor.position
		actor._process(0.1)
		if actor.position.distance_to(before) > 10.51:
			push_error("RESIDENT FORAGING FAIL: Reward trip exceeded natural walking speed")
			quit(1)
			return false
	push_error("RESIDENT FORAGING FAIL: Reward visit exceeded 120 synthetic seconds")
	quit(1)
	return false


func _finish_passage(visitor, phase: String) -> bool:
	for _tick in range(1000):
		if visitor.passage_phase != phase:
			return true
		visitor._process(0.1)
	push_error("RESIDENT FORAGING FAIL: passage did not finish: " + phase)
	quit(1)
	return false
