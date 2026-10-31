extends SceneTree

var _cast_fixture_filled := false

var world
var resident
var child := {"dispatchId": "weed_child", "parentDispatchId": "weed_parent", "workerState": "ready", "outcome": "in_progress", "activity": "coding"}
var workers := [
	{"dispatchId": "weed_parent", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "weed_two", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "weed_three", "workerState": "ready", "activity": "unknown"}]
var run: Dictionary
const KEY := "orca:weed_child"

func _initialize() -> void:
	call_deferred("_run_gui" if "--gui" in OS.get_cmdline_user_args() else "_run")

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
	run = {"id": "resident_weed_fixture", "workers": workers}
	# ready/in_progress alone remains unknown; provider session IDs do not establish parentage.
	child.activity = "unknown"
	_snapshot()
	resident = world.resident_manager.orca_residents[KEY]
	resident.set_process(false)
	if not _finish_passage(resident, "arriving"):
		return
	assert(not resident.foraging_enabled and world.registry.records[KEY].currentActivity == "unknown")
	var unrelated := {"dispatchId": "unrelated", "sessionId": "weed_parent", "workerState": "ready", "activity": "coding"}
	workers.append(unrelated)
	_snapshot()
	assert(not world.resident_manager.orca_residents.has("orca:unrelated"))
	workers.erase(unrelated)
	child.activity = "coding"
	child.activityEvidence = {"source": "official_worker_transcript", "tool": "apply_patch"}
	_snapshot()
	resident = world.resident_manager.orca_residents[KEY]
	resident.set_process(false)
	resident._process(0.01)
	var weed = resident.foraging_point
	assert(weed == world.interactions.meadow[0] and weed.reserved_by == resident.get_instance_id())
	assert(world.orca_slots.size() == world.CHARACTER_CAST.size() and not world.orca_slots.has(KEY))
	assert(not weed.reserve(0, "coding"))
	var saved_route = resident.route.duplicate()
	_snapshot()
	assert(resident.foraging_point == weed and resident.route == saved_route)
	resident.position = weed.action_position
	resident.route.clear()
	resident._process(0.01)
	assert(weed.animation_state == "working" and resident.forage_tween != null)
	var observed: Dictionary = world.registry.records[KEY].duplicate(true)
	var tween = resident.forage_tween
	_snapshot()
	assert(resident.forage_tween == tween)
	await create_timer(0.4).timeout
	assert(resident.body_offset != Vector2.ZERO and weed.motion_phase > 0.0)
	await create_timer(0.65).timeout
	assert(weed.reservation_state in ["depleted", "regrowing"] and weed.reserved_by == -1)
	assert(resident.forage_tween == null and resident.body_offset == Vector2.ZERO)
	assert(world.registry.records[KEY] == observed)
	resident._process(0.1)
	assert(resident.foraging_point == null)
	weed._process(18.0)
	resident._process(3.0)
	assert(resident.foraging_point == weed)
	# Three cast members own their own points while the resident waits and retries.
	child.activity = "unknown"
	_snapshot()
	assert(weed.reserved_by == -1 and not resident.foraging_enabled)
	for index in range(3):
		workers[index].activity = "coding"
	_snapshot()
	var cast_points: Array = []
	for controller in world.controllers:
		cast_points.append(controller.action_point)
	child.activity = "coding"
	_snapshot()
	resident._process(0.1)
	assert(not cast_points.has(resident.foraging_point))
	for index in range(3):
		assert(cast_points[index].reserved_by == index)
	var sibling := {"dispatchId": "weed_sibling", "parentDispatchId": "weed_parent", "workerState": "ready", "activity": "coding"}
	workers.append(sibling)
	_snapshot()
	var other = world.resident_manager.orca_residents["orca:weed_sibling"]
	other.set_process(false)
	if not _finish_passage(other, "arriving"):
		return
	other._process(0.1)
	assert(other.foraging_point != null and other.foraging_point != resident.foraging_point)
	assert(not cast_points.has(other.foraging_point))
	other.set_foraging(false)
	workers.erase(sibling)
	world.resident_manager.orca_residents.erase("orca:weed_sibling")
	other.free()
	# Each independent cancellation path releases the lease and body tween.
	for cancel in ["approval", "activity", "disconnect", "bridge"]:
		child.activity = "coding"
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
	child.activity = "coding"
	resident.set_foraging(false)
	# All-busy polling leaves every existing owner untouched and resumes when free.
	var held: Array = []
	for point in world.interactions.meadow:
		if point.reserve(900, "coding"):
			held.append(point)
	_snapshot()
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
	assert(world.registry.records[KEY].currentActivity == "coding")
	for terminal in ["succeeded", "cancelled", "remove"]:
		child.dispatchId = "weed_" + terminal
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
	# Switching directly between work activities releases the old resource and restarts its route.
	child.dispatchId = "weed_switch"
	child.outcome = "in_progress"
	child.activity = "coding"
	_snapshot()
	resident = world.resident_manager.orca_residents["orca:weed_switch"]
	resident.set_process(false)
	if not _finish_passage(resident, "arriving"):
		return
	resident._process(0.1)
	var previous_point = resident.foraging_point
	assert(previous_point != null)
	child.activity = "researching"
	_snapshot()
	assert(previous_point.reserved_by == -1 and resident.resource_activity == "researching")
	resident._process(0.1)
	assert(resident.foraging_point.kind == "GatheringBush")
	child.activity = "coding"
	_snapshot()
	resident._process(0.1)
	var deleted = resident.foraging_point
	assert(deleted != null)
	resident.position = deleted.action_position
	resident.route.clear()
	resident._process(0.01)
	assert(resident.forage_tween != null)
	deleted.free()
	resident._process(0.01)
	assert(resident.forage_tween == null and resident.body_offset == Vector2.ZERO)
	assert(is_instance_valid(resident.foraging_point))
	print("RESIDENT CODING WEEDING PASS: fixture start/reserve/dedup/body/weed/cadence/regrow/three-cast/cancel/failure; no AI progress inferred")
	quit(0)

func _run_gui() -> void:
	root.size = Vector2i(900, 600)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.village_view_mode = false
	world.control_panel.update_village_panels()
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	for _frame in range(5):
		await physics_frame
	var child := {"dispatchId": "weed_gui_child", "parentDispatchId": "weed_gui_parent", "workerState": "ready", "activity": "coding"}
	var run := {"id": "weed_gui_fixture", "workers": [
		{"dispatchId": "weed_gui_parent", "workerState": "ready", "activity": "coding"},
		{"dispatchId": "weed_gui_two", "workerState": "ready", "activity": "coding"},
		{"dispatchId": "weed_gui_three", "workerState": "ready", "activity": "coding"}, child]}
	world.agent_slots.on_orca_snapshot([run], "connected")
	var resident = world.resident_manager.orca_residents["orca:weed_gui_child"]
	world.camera.zoom = Vector2.ONE * 1.45
	var origin: Vector2 = resident.position
	var captured_move := false
	var worked := false
	for _frame in range(7200):
		await physics_frame
		world.camera.global_position = resident.position + Vector2(0, -50)
		world.camera.force_update_scroll()
		if not captured_move and resident.position.distance_to(origin) > 180.0:
			await _capture("move")
			captured_move = true
		if resident.forage_tween != null and resident.foraging_point.motion_phase > 0.35:
			assert(resident.body_offset != Vector2.ZERO)
			await _capture("work")
			worked = true
			break
	assert(captured_move and worked and world.orca_slots.size() == world.CHARACTER_CAST.size())
	var first = resident.foraging_point
	var continued := false
	for _frame in range(7200):
		await physics_frame
		world.camera.global_position = resident.position + Vector2(0, -50)
		world.camera.force_update_scroll()
		if first.reservation_state in ["depleted", "regrowing"] and resident.foraging_point != null and resident.foraging_point != first and resident.forage_tween != null:
			await _capture("next")
			continued = true
			break
	assert(continued)
	print("RESIDENT CODING WEEDING GUI PASS: actual 900x600 Fixture natural move/pull/deplete/next; Live NOT_TESTED")
	quit(0)

func _capture(phase: String) -> void:
	await process_frame
	await process_frame
	var frame = root.get_texture().get_image()
	assert(frame.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600))
	assert(frame.save_png("res://../docs/images/captures/activities/grass_pull/task66-resident-" + phase + ".png") == OK)


# Confirmed success visits the reward counter before leaving (docs/D4_ACTIVITY_MAPPING.md).
func _finish_reward(actor, manager) -> bool:
	var key: String = manager.orca_residents.find_key(actor)
	if not manager.resident_rewards.has(key):
		push_error("RESIDENT CODING WEEDING FAIL: Confirmed success did not queue a reward visit")
		quit(1)
		return false
	var was_processing: bool = actor.is_processing()
	actor.set_process(false)
	var received := false
	for _tick in range(1200):
		if actor.passage_phase == "departing":
			actor.set_process(was_processing)
			if not received:
				push_error("RESIDENT CODING WEEDING FAIL: Resident left without receiving the reward")
				quit(1)
				return false
			return true
		manager.tick_resident_completion(0.1)
		received = received or manager.resident_rewards.get(key, {}).get("phase") == "receiving"
		var before: Vector2 = actor.position
		actor._process(0.1)
		if actor.position.distance_to(before) > 10.51:
			push_error("RESIDENT CODING WEEDING FAIL: Reward trip exceeded natural walking speed")
			quit(1)
			return false
	push_error("RESIDENT CODING WEEDING FAIL: Reward visit exceeded 120 synthetic seconds")
	quit(1)
	return false


# Advance the real passage route with a bounded synthetic clock; never teleport.
func _finish_passage(actor, phase: String) -> bool:
	if actor.passage_phase != phase:
		push_error("RESIDENT CODING WEEDING FAIL: Expected " + phase + " passage")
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
			push_error("RESIDENT CODING WEEDING FAIL: Passage exceeded natural walking speed")
			quit(1)
			return false
	push_error("RESIDENT CODING WEEDING FAIL: " + phase + " passage exceeded 100 synthetic seconds")
	quit(1)
	return false
