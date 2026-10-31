extends SceneTree

var _cast_fixture_filled := false

var world
var gui := false
var checks := 0
var failures := 0
var run := {"id": "task73_fixture", "workers": [
	{"dispatchId": "parent73", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "child73a", "parentDispatchId": "parent73", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "child73b", "parentDispatchId": "parent73", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "child73c", "parentDispatchId": "parent73", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "unconfirmed73", "parentDispatchId": "absent", "sessionId": "parent73", "workerState": "ready"},
	{"dispatchId": "main73", "workerState": "ready", "activity": "unknown"}]}
const A := "orca:child73a"
const B := "orca:child73b"
const C := "orca:child73c"

func _initialize() -> void:
	call_deferred("_run")

func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("TASK73 FAIL: " + message)

func _snapshot() -> void:
	if not _cast_fixture_filled:
		# Occupy the current cast before testing overflow residents.
		var fixture_ids: Array = run.workers.map(func(worker): return worker.dispatchId)
		var fixture_mains: int = run.workers.filter(func(worker): return not fixture_ids.has(worker.get("parentDispatchId", ""))).size()
		for filler in range(fixture_mains, world.CHARACTER_CAST.size()):
			run.workers.append({"dispatchId": "cast_filler_%d" % filler, "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
		_cast_fixture_filled = true
	world.agent_slots.on_orca_snapshot([run], "connected")

func _capture(phase: String, actor = null) -> void:
	if not gui:
		return
	if is_instance_valid(actor):
		world.camera.position = actor.position + Vector2(0, -50)
	world.camera.zoom = Vector2.ONE
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	await process_frame
	await process_frame
	var image: Image = root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "real 900x600 GUI")
	_check(image.save_png("res://../docs/images/captures/world/homes/task73-" + phase + ".png") == OK, "capture " + phase)

func _walk(actor, phase: String) -> void:
	for tick in range(12000 if gui else 2000):
		if not is_instance_valid(actor) or actor.passage_phase != phase:
			return
		var before: Vector2 = actor.position
		if gui:
			await physics_frame
		else:
			actor._process(0.1)
		if not is_instance_valid(actor):
			return # A completed GUI exit frees the actor during the awaited frame.
		_check(actor.position.distance_to(before) <= (5.0 if gui else 10.51), "passage continuous")
	_check(false, "passage timeout " + phase)

# Confirmed success collects its reward before walking out (docs/D4_ACTIVITY_MAPPING.md).
func _reward(actor, key: String) -> void:
	_check(world.resident_manager.resident_rewards.has(key), "confirmed success queues reward")
	var received := false
	for tick in range(12000 if gui else 2000):
		if not is_instance_valid(actor) or actor.passage_phase == "departing":
			_check(received, "reward received before exit")
			return
		var before: Vector2 = actor.position
		world.resident_manager.tick_resident_completion(1.0 / 60.0 if gui else 0.1)
		received = received or world.resident_manager.resident_rewards.get(key, {}).get("phase") == "receiving"
		if gui:
			await physics_frame
		else:
			actor._process(0.1)
		_check(actor.position.distance_to(before) <= (5.0 if gui else 10.51), "reward trip continuous")
	_check(false, "reward timeout")

func _route(actor) -> void:
	for tick in range(12000 if gui else 2000):
		if actor.route.is_empty() and (not actor.foraging_enabled or actor.forage_tween != null):
			return
		var before: Vector2 = actor.position
		if gui:
			await physics_frame
		else:
			actor._process(0.1)
		_check(actor.position.distance_to(before) <= (5.0 if gui else 10.51), "work/home continuous")
	_check(false, "route timeout")

func _run() -> void:
	gui = DisplayServer.get_name() != "headless"
	root.size = Vector2i(900, 600)
	if gui:
		DisplayServer.window_set_size(root.size)
	var main = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://task73_fixture_%d.cfg" % OS.get_process_id()
	main.get_node("World").restoration_fixture_mode = true
	main.get_node("World").restoration_save_path = "user://task73_restoration_%d" % OS.get_process_id()
	root.add_child(main)
	world = main.get_node("World")
	for id in ["homes-fixture-a", "homes-fixture-b"]:
		world.restoration.observe({"dispatchId": id, "outcome": "in_progress", "workerState": "ready"})
		world.restoration.observe({"dispatchId": id, "outcome": "succeeded"})
	world.district_rest.rest_point.visible = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.restoration.save_path))
	world.live_bridge.set_process(false)
	for frame in range(8):
		await physics_frame
	world.set_process(false)
	world.riverside.set_process(false)
	world.district_rest.set_process(false)
	# Keep unrelated social staging out of this manually driven travel fixture (same as test_expandable_district).
	world.social_director.end_social()
	world.social_director.social_cooldown = 9999.0
	world.riverside.cooldown = 99999.0
	world.district_rest.cooldown = 99999.0
	world.day_night.set_phase(0.5)
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	if gui:
		var layer := CanvasLayer.new()
		layer.layer = 100
		root.add_child(layer)
		var label := Label.new()
		label.text = "Task73 FIXTURE | synthetic registry | Live NOT_TESTED"
		label.position = Vector2(12, 45)
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_shadow_color", Color.BLACK)
		label.add_theme_constant_override("shadow_offset_x", 1)
		layer.add_child(label)
	_check(not world.expanded_map, "isolated preference starts base")
	world.map_switcher.set_map_comparison(true)
	_snapshot()
	var a = world.resident_manager.orca_residents[A]
	var b = world.resident_manager.orca_residents[B]
	var c = world.resident_manager.orca_residents[C]
	for actor in [a, b, c]:
		actor.set_process(gui)
	_check(a.home_index == 0 and b.home_index == 1 and c.home_index == -1, "one resident per two existing homes; overflow base")
	_check(not world.resident_manager.orca_residents.has("orca:unconfirmed73"), "no inferred parent identity")
	_check(world.ZONE_INFO.hamlet.entryPoints.has(a.position), "road entrance, not house teleport")
	var anchor: Vector2 = a.stroll_anchor
	var passage: PackedVector2Array = a.passage_route.duplicate()
	_snapshot()
	_check(a == world.resident_manager.orca_residents[A] and a.stroll_anchor == anchor and a.passage_route == passage, "stable reservation and duplicate arrival")
	await _capture("road-entry", a)
	await _walk(a, "arriving")
	await _walk(b, "arriving")
	await _walk(c, "arriving")
	_check(a.position.distance_to(anchor) <= 70.0 and a.strolling, "arrival at assigned home and stroll")
	_check(world.registry.records[A].currentActivity == "unknown", "unknown remains unknown")
	await _capture("assigned-homes", a)
	# Existing rest visit returns to its own departure point; interruption releases the shared prop.
	_check(world.district_rest.start(A), "existing rest starts")
	for tick in range(12000 if gui else 2000):
		if world.district_rest.visit.get("phase") == "resting":
			break
		if gui:
			await physics_frame
		else:
			a._process(0.1)
		world.district_rest._process(1.0 / 60.0 if gui else 0.1)
	_check(world.district_rest.visit.get("phase") == "resting", "walked to existing RestSpot")
	await _capture("rest", a)
	world.district_rest.return_home()
	for tick in range(12000 if gui else 2000):
		if world.district_rest.visit.is_empty():
			break
		if gui:
			await physics_frame
		else:
			a._process(0.1)
		world.district_rest._process(1.0 / 60.0 if gui else 0.1)
	_check(world.district_rest.visit.is_empty() and world.district_rest.rest_point.reserved_by == -1, "natural rest return/release")
	run.workers[1].activity = "coding"
	_snapshot()
	await _route(a)
	_check(a.forage_tween != null and a.foraging_point != null, "existing work reached")
	await _capture("work", a)
	run.workers[1].activity = "unknown"
	_snapshot()
	await _route(a)
	_check(a.home_index == 0 and a.position.distance_to(anchor) < 1.0, "work returns to reserved home")
	await _capture("home-return", a)
	_check(world.district_rest.start(A), "rest can restart")
	world.agent_slots.on_orca_snapshot([], "disconnected")
	var frozen: Vector2 = a.position
	a._process(2.0)
	_check(a.position == frozen and world.district_rest.visit.is_empty() and world.district_rest.rest_point.reserved_by == -1, "disconnect freezes and cleans interrupted rest")
	world.map_switcher.set_map_comparison(false)
	_check(world.pending_existing_map and world.expanded_map and a.home_index == 0, "shrink waits for disconnected home owner")
	_snapshot()
	world.resident_manager.relocate_resident_homes(false)
	_check(a.home_index == -1 and b.home_index == -1, "shrink releases home reservations")
	await _walk(a, "relocating")
	await _walk(b, "relocating")
	world._process(0.0)
	_check(not world.expanded_map and not world.pending_existing_map and a.position.x < 2048, "walked back before shrinking")
	_check(a.stroll_anchor == (world.ZONES.hamlet + a.placement_offset).clamp(a.stroll_bounds.position, a.stroll_bounds.end), "base home/offset preserved")
	await _capture("base-return", a)
	world.map_switcher.set_map_comparison(true)
	await _walk(a, "relocating")
	await _walk(b, "relocating")
	_check(a.home_index == 0 and b.home_index == 1, "re-expansion stable homes")
	run.workers[1].outcome = "succeeded"
	_snapshot()
	await _reward(a, A)
	_check(a.passage_phase == "departing" and a.home_index == 0, "confirmed completion holds home until exit")
	await _capture("exit", a)
	await _walk(a, "departing")
	_check(not world.resident_manager.orca_residents.has(A), "completion releases actor/home")
	world.resident_manager.relocate_resident_homes(true)
	_check(c.home_index == 0 and b.home_index == 1, "vacancy reused without moving other reservation")
	await _walk(c, "relocating")
	run.workers[2].outcome = "cancelled"
	_snapshot()
	_check(not world.resident_manager.orca_residents.has(B), "interruption clears reservation with existing removal policy")
	# Existing confirmed Claude registry identity/session_end path uses the same homes.
	var session := {"key": "claude:task73", "provider": "claude", "agentId": "child73", "parentAgentId": "parent73", "sessionId": "task73", "eventSequence": 1, "currentActivity": "unknown", "state": "unknown", "lifecycle": "running", "connected": true, "connectionStatus": "connected", "lastEvent": "session_start"}
	world.agent_slots.on_live_session(session.duplicate(true))
	var claude = world.resident_manager.orca_residents[session.key]
	claude.set_process(gui)
	_check(claude.home_index == 1, "Claude confirmed child uses free home")
	await _walk(claude, "arriving")
	session.eventSequence = 2
	session.lastEvent = "session_end"
	session.lifecycle = "disconnected"
	session.connected = false
	session.connectionStatus = "disconnected"
	world.agent_slots.on_live_session(session.duplicate(true))
	_check(claude.passage_phase == "departing" and world.registry.status(session.key) != "completed", "session_end exit without inventing success")
	await _walk(claude, "departing")
	_check(not world.resident_manager.orca_residents.has(session.key), "session_end releases home")
	await _capture("released", c)
	if not gui:
		# Synthetic interruption timing; the GUI above uses continuous real frames.
		var late := {"dispatchId": "late73", "parentDispatchId": "parent73", "workerState": "ready", "activity": "unknown"}
		run.workers.append(late)
		_snapshot()
		var d = world.resident_manager.orca_residents["orca:late73"]
		d.set_process(false)
		_check(d.home_index == 1 and d.passage_phase == "arriving", "released home is available to new child")
		d._process(0.2)
		world.map_switcher.set_map_comparison(false)
		_check(d.passage_phase == "relocating" and d.home_index == -1, "shrink retargets interrupted arrival")
		d._process(0.2)
		var remaining: PackedVector2Array = d.passage_route.duplicate()
		world.agent_slots.on_bridge_connection(false)
		frozen = d.position
		d._process(2.0)
		_check(d.position == frozen, "Bridge disconnect freezes relocation")
		_snapshot()
		_check(d == world.resident_manager.orca_residents["orca:late73"] and d.passage_route == remaining, "reconnect keeps relocation and instance")
		late.outcome = "succeeded"
		_snapshot()
		await _reward(d, "orca:late73")
		_check(d.passage_phase == "departing", "completion replaces relocation with natural exit")
		await _walk(d, "departing")
		await _walk(c, "relocating")
		world._process(0.0)
		_check(not world.expanded_map and not world.resident_manager.orca_residents.has("orca:late73"), "completion while shrinking leaves no stale home")
	print("TASK73 ", "GUI" if gui else "HEADLESS", " PASS" if failures == 0 else " FAIL", " checks=", checks, " Fixture; nested Orca Live NOT_TESTED")
	quit(0 if failures == 0 else 1)
