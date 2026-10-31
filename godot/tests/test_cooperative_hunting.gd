extends SceneTree

var world
var gui := false
var checks := 0
var label: Label
var workers := [
	{"dispatchId": "coop_a", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "coop_b", "workerState": "ready", "activity": "unknown"}]
var run := {"id": "task82_fixture", "workers": workers}
var captures: Array = []

func _initialize() -> void:
	gui = "--gui" in OS.get_cmdline_user_args()
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error("TASK82 FAIL " + message)
		quit(1)
		assert(ok, message)

func snapshot() -> void:
	world.agent_slots.on_orca_snapshot([run], "connected")

func advance(seconds: float) -> void:
	for _i in range(int(ceil(seconds * 60))):
		await physics_frame

func capture(phase: String) -> void:
	if not gui:
		return
	label.text = "Fixture · Task82 · " + phase + " · Live NOT_TESTED"
	await process_frame
	await process_frame
	var frame := root.get_texture().get_image()
	check(frame.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "separate 900x600 GUI")
	var path := "res://../docs/images/captures/activities/hunting/task82-fixture-" + phase + ".png"
	check(frame.save_png(path) == OK, "saved capture")
	captures.append(path)

func _run() -> void:
	root.size = Vector2i(900, 600)
	var scene = load("res://scenes/main.tscn").instantiate()
	scene.get_node("World").map_settings_path = "user://task82_%d.cfg" % OS.get_process_id()
	root.add_child(scene)
	world = scene.get_node("World")
	world.live_bridge.set_process(false)
	await advance(0.1)
	world.set_process(false)
	world.map_switcher.set_map_comparison("--expanded" in OS.get_cmdline_user_args())
	check(world.world_size.x == (2304 if "--expanded" in OS.get_cmdline_user_args() else 2048), "map dimensions preserved")
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	world.status_label.hide()
	var overlay := CanvasLayer.new()
	root.add_child(overlay)
	label = Label.new()
	label.position = Vector2(12, 12)
	label.add_theme_color_override("font_color", Color.BLACK)
	overlay.add_child(label)
	var target = world.interactions.battle[0]
	var partner = world.interactions.battle[-1]
	world.camera.position = target.position + Vector2(20, -20)
	world.camera.zoom = Vector2.ONE * 1.5
	snapshot()
	check(target.reserved_by == -1 and partner.reserved_by == -1, "ready does not infer debugging")
	for worker in workers:
		worker.activity = "debugging"
		worker.activityEvidence = {"source": "official_worker_transcript", "tool": "exec_command"}
	snapshot()
	check(world.controllers[0].action_point == target and world.controllers[1].action_point == partner, "Chiikawa and Hachiware reserve same monster distinct points")
	check(target.action_position.distance_to(partner.action_position) >= 100, "distinct noncolliding stands")
	check(not target.reserve(999, "debugging") and not partner.reserve(999, "debugging"), "third participant cannot steal")
	var observed: Dictionary = world.registry.records.duplicate(true)
	await capture("cast-walking")
	var joined := false
	for _i in range(2400):
		if target.animation_state == "working" and partner.animation_state == "working":
			joined = true
			break
		await advance(1.0 / 60)
	print("JOIN obs ", world.agents[0].position, " ", world.agents[1].position, " target=", target.position, " states=", world.controllers[0].behavior_state, "/", world.controllers[1].behavior_state, " routes=", world.agents[0].route, "/", world.agents[1].route, " points=", world.controllers[0].action_point, "/", world.controllers[1].action_point)
	check(joined, "both main actors naturally reach attack")
	check(world.agents[0].position.distance_to(world.agents[1].position) >= 80, "actual bodies do not collide at attack")
	await capture("cast-joint-attack")
	for _i in range(150):
		if target.hunting_hits.size() == 2:
			break
		await advance(1.0 / 60)
	check(target.hunting_hits.size() == 2 and target.visible, "two unique attacks precede departure")
	check(not target.record_hunting_attack(target.reserved_by, target.cycle_sequence), "duplicate attack suppressed")
	check(not target.record_hunting_attack(999, target.cycle_sequence), "unreserved event rejected")
	await capture("cast-monster-hit")
	await advance(1.5)
	check(not target.visible and target.cycle_sequence == 1, "single shared departure")
	await capture("cast-departure")
	world.controllers[0].clear_assignment()
	world.controllers[1].clear_assignment()
	await advance(3.1)
	check(target.visible and target.reservation_state == "available" and partner.reservation_state == "available", "existing three-second respawn frees both positions")
	check(world.registry.records == observed, "game leaves real worker records unchanged")
	await capture("cast-respawn")
	# Main plus confirmed temporary resident, continuously walking from road entry.
	workers[0].activity = "unknown"
	workers[1].activity = "unknown"
	world.agent_slots.on_live_session({"key": "claude:coop_cast_main", "provider": "claude", "sessionId": "coop_cast_main", "state": "unknown", "currentActivity": "unknown", "lifecycle": "running", "connected": true, "connectionStatus": "connected", "lastEvent": "session_started", "eventSequence": 1})
	# Fill every remaining cast slot before the child enters the resident system.
	for index in range(3, world.CHARACTER_CAST.size()):
		world.agent_slots.on_live_session({"key": "claude:coop_filler_%d" % index, "provider": "claude", "sessionId": "coop_filler_%d" % index, "state": "unknown", "currentActivity": "unknown", "lifecycle": "running", "connected": true, "connectionStatus": "connected", "lastEvent": "session_started", "eventSequence": 1})
	workers.append({"dispatchId": "coop_child", "parentDispatchId": "coop_a", "workerState": "ready", "activity": "debugging", "activityEvidence": {"source": "official_worker_transcript"}})
	snapshot()
	# Hold the neutral fixture actor here while the resident enters; no teleport.
	world.controllers[0].clear_assignment()
	var resident = world.resident_manager.orca_residents["orca:coop_child"]
	await capture("resident-road-entry")
	for _i in range(9000):
		if resident.foraging_point != null:
			break
		await advance(1.0 / 60)
	workers[0].activity = "debugging"
	snapshot()
	joined = false
	for _i in range(9000):
		if target.animation_state == "working" and partner.animation_state == "working":
			joined = true
			break
		await advance(1.0 / 60)
	print("RES JOIN obs main=", world.agents[0].position, " route=", world.agents[0].route, " point=", world.controllers[0].action_point, " resident=", resident.position, " route=", resident.route, " passage=", resident.passage_phase, " point=", resident.foraging_point, " target=", target.action_position, " partner=", partner.action_position)
	check(joined and resident.foraging_point != null, "main and resident naturally join same monster")
	check(resident.position.distance_to(world.agents[0].position) >= 80, "resident and main have distinct positions")
	await capture("resident-joint-attack")
	for _i in range(150):
		if target.hunting_hits.size() == 2:
			break
		await advance(1.0 / 60)
	check(target.hunting_hits.size() == 2, "main and resident each hit")
	await capture("resident-monster-hit")
	var sequence: int = target.cycle_sequence
	await advance(1.5)
	check(not target.visible and target.cycle_sequence == sequence + 1, "resident shared departure")
	await capture("resident-departure")
	world.controllers[0].clear_assignment()
	await advance(3.2)
	check(target.visible, "resident respawn")
	await capture("resident-respawn")
	# Release only one participant before its hit; remaining actor continues solo.
	resident.set_foraging(false)
	world.controllers[0].clear_assignment()
	for point in [target, partner]:
		if point.reserved_by != -1:
			point.release(point.reserved_by)
	check(target.reserve(10, "debugging") and partner.reserve(11, "debugging"), "pair reserve")
	target.start_work(10)
	partner.start_work(11)
	partner.release(11)
	check(target.reserved_by == 10 and target.work_tween != null, "one leaving preserves other timeline")
	sequence = target.cycle_sequence
	await advance(1.4)
	check(target.cycle_sequence == sequence + 1 and not target.visible, "remaining solo actor completes")
	target.release(10)
	await advance(3.1)
	check(target.reserve(10, "debugging") and partner.reserve(11, "debugging"), "delayed partner reserve")
	target.start_work(10)
	var waiting_tween = target.work_tween
	await advance(1.4)
	check(target.hunting_finished and target.visible, "arrived actor waits for reserved approaching partner")
	partner.release(11)
	check(not waiting_tween.is_valid() and not target.visible, "leaving partner releases paused tween and lets finished actor depart")
	target.release(10)
	await advance(3.1)
	check(partner.reserve(11, "debugging"), "second stand solo reserve")
	partner.start_work(11)
	await advance(1.4)
	check(not target.visible, "second stand solo uses same monster departure")
	partner.release(11)
	await advance(3.1)
	# All existing resident cancellation paths must release only its own slot.
	for cancel in ["coding", "approval", "disconnect", "bridge"]:
		workers[-1].activity = "debugging"
		workers[-1].requiresAction = false
		workers[-1].outcome = "in_progress"
		snapshot()
		await advance(0.1)
		var own = resident.foraging_point
		check(own != null, cancel + " resident reserves")
		var other = partner if own == target else target
		check(other.reserve(20, "debugging"), cancel + " independent partner reserve")
		other.start_work(20)
		if cancel == "coding":
			workers[-1].activity = "coding"
			snapshot()
		elif cancel == "approval":
			workers[-1].requiresAction = true
			snapshot()
		elif cancel == "disconnect":
			world.agent_slots.on_orca_snapshot([], "disconnected")
		elif cancel == "bridge":
			world.agent_slots.on_bridge_connection(false)
		else:
			workers[-1].outcome = "succeeded"
			snapshot()
		check(own.reserved_by != resident.get_instance_id() and other.reserved_by == 20 and other.work_tween != null, cancel + " releases only resident")
		other.release(20)
	workers[-1].outcome = "in_progress"
	workers[-1].activity = "coding"
	snapshot()
	await advance(15)
	check(resident.resource_activity == "coding" and resident.foraging_enabled, "existing work return")
	world.camera.position = resident.position + Vector2(0, -40)
	await capture("work-return")
	workers[-1].outcome = "succeeded"
	snapshot()
	var child_key := "orca:coop_child"
	check(resident.foraging_point == null and world.resident_manager.resident_rewards.has(child_key), "end releases own work and queues confirmed reward")
	world.resident_manager.tick_resident_completion(0.016)
	check(resident.passage_phase == "reward_approach" and not resident.passage_route.is_empty(), "resident heads to reward counter")
	resident.position = world.resident_manager.resident_rewards[child_key].point.action_position
	resident.passage_route.clear()
	world.resident_manager.on_resident_passage_finished("reward_approach", child_key)
	world.resident_manager.tick_resident_completion(1.6)
	check(resident.passage_phase == "departing" and not resident.passage_route.is_empty(), "resident leaves after collecting reward")
	print("TASK82 PASS checks=", checks, " Fixture; Live NOT_TESTED; captures=", captures)
	quit(0)
