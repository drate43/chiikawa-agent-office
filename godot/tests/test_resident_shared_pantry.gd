extends "res://tests/test_resident_district_homes.gd"

var pantry
var resident
var frames := PackedStringArray(["frame,phase,x,y,basket,food"])
var frame_number := 0

func _capture(label: String, actor = null) -> void:
	if not gui: return
	world.camera.zoom = Vector2.ONE
	world.camera.position = actor.position + Vector2(0, -50)
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	for frame in range(3): await process_frame
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "actual 900x600 GUI")
	_check(image.save_png("res://../docs/images/captures/activities/pantry/task83-" + label + ".png") == OK, "capture " + label)

func _step() -> void:
	var before: Vector2 = resident.position
	if gui:
		world.camera.position = resident.position + Vector2(0, -50)
		await physics_frame
	else:
		resident._process(0.1)
	_check(resident.position.distance_to(before) <= (5.0 if gui else 10.51), "continuous resident movement")
	frames.append("%d,%s,%.3f,%.3f,%d,%d" % [frame_number, pantry.visit.get("phase", "home"), resident.position.x, resident.position.y, int(pantry.pantry_item), int(pantry.rest_point.food_visible)])
	frame_number += 1

func _arrive() -> void:
	for frame in range(12000 if gui else 2000):
		if resident.route.is_empty(): return
		await _step()
	_check(false, "arrival timeout")

func _return() -> void:
	for frame in range(12000 if gui else 2000):
		if pantry.visit.is_empty(): return
		await _step()
		pantry._process(1.0 / 60.0 if gui else 0.1)
	_check(false, "return timeout")

func _run() -> void:
	gui = DisplayServer.get_name() != "headless"
	root.size = Vector2i(900, 600)
	if gui:
		DisplayServer.window_set_size(root.size)
		DisplayServer.window_set_title("Task83 FIXTURE · Live NOT_TESTED · 900x600")
	var main = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.restoration_fixture_mode = true
	world.restoration_save_path = "user://task83_rest_%d" % OS.get_process_id()
	world.map_settings_path = "user://task83_map_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	for frame in range(8): await physics_frame
	world.set_process(false)
	world.riverside.set_process(false)
	pantry = world.district_rest
	pantry.set_process(false)
	world.riverside.cooldown = 99999.0
	pantry.cooldown = 99999.0
	for id in ["fixture83a", "fixture83b"]:
		world.restoration.observe({"dispatchId": id, "outcome": "in_progress", "workerState": "ready"})
		world.restoration.observe({"dispatchId": id, "outcome": "succeeded"})
	pantry.rest_point.visible = true
	world.map_switcher.set_map_comparison(true)
	world.day_night.set_phase(0.5)
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	world.status_label.hide()
	world.social_director.social_cooldown = 99999.0
	if gui:
		var layer := CanvasLayer.new()
		layer.layer = 100
		root.add_child(layer)
		var label := Label.new()
		label.text = "Task83 FIXTURE · synthetic food/same-Run child\nLive NOT_TESTED · 게임 전용 주민 식사"
		label.position = Vector2(12, 12)
		label.add_theme_color_override("font_color", Color.BLACK)
		layer.add_child(label)
	# Parent is deliberately working, so it cannot greet or visit during this fixture.
	run.workers = [run.workers[0], run.workers[1], run.workers[4], run.workers[5]]
	run.workers[0].activity = "planning"
	run.workers[1].activity = "idle"
	_snapshot()
	resident = world.resident_manager.orca_residents[A]
	for actor in world.resident_manager.orca_residents.values(): actor.set_process(gui)
	await _walk(resident, "arriving")
	_check(resident.home_index == 0 and resident.position.distance_to(resident.stroll_anchor) <= 70, "assigned outer home arrival")
	pantry.pantry_item = true # Isolated synthetic one-item basket, no Live ledger writes.
	pantry.pantry_donor = 0
	var observed: Dictionary
	_check(pantry.start(A), "explicit Idle resident starts existing visit")
	_check(not pantry.start(A) and not pantry.start(world.actor_keys[0]), "no duplicate or main actor competing reservation")
	var route: PackedVector2Array = resident.route.duplicate()
	_snapshot()
	_check(resident.route == route and pantry.rest_point.reserved_by == resident.get_instance_id(), "duplicate snapshot preserves route/owner")
	observed = world.registry.records[A].duplicate(true)
	await _capture("departure", resident)
	await _arrive()
	_check(pantry.pantry_item, "no consumption before arrival")
	await _capture("arrival", resident)
	pantry._process(0.0)
	_check(pantry.visit.get("sharing") == "resident_meal" and not pantry.pantry_item and pantry.rest_point.food_visible, "arrival consumes exactly one using existing meal")
	pantry._transfer_item()
	_check(not pantry.pantry_item and world.registry.records[A] == observed, "duplicate transfer changes no observed work state")
	await _capture("eating", resident)
	await _return()
	_check(resident.position.distance_to(resident.stroll_anchor) < 1.0 and pantry.rest_point.reserved_by == -1 and not pantry.rest_point.food_visible, "walk home releases owned reservation/food")
	await _capture("home", resident)
	if gui:
		var file := FileAccess.open("res://../docs/task83-continuous-frames.csv", FileAccess.WRITE)
		file.store_string("\n".join(frames))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(world.map_settings_path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(world.restoration.save_path))
		print("TASK83 GUI ", "PASS" if failures == 0 else "FAIL", ": ", checks, " checks; ", frame_number, " continuous frames; departure/arrival/eating/home; actual 900x600 FIXTURE; Live NOT_TESTED")
		quit(0 if failures == 0 else 1)
		return
	# Empty basket keeps existing rest; unknown never consumes even when food is present.
	_check(pantry.start(A), "empty basket keeps resident rest")
	_check(not pantry.visit.resident_meal, "empty rest does not invent food/inventory")
	pantry.cancel(true)
	run.workers[1].activity = "unknown"
	_snapshot()
	pantry.pantry_item = true
	_check(pantry.start(A) and not pantry.visit.resident_meal, "unknown is not Idle")
	pantry.cancel(true)
	# Main actor owns first: resident cannot take its resource or food.
	var main_key: String = world.actor_keys[0]
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	world.registry.records[main_key].currentActivity = "idle"
	world.agents[0].route.clear()
	world.agents[0].clear_reaction()
	world.agents[0].controlled = false
	run.workers[0].activity = "idle"
	run.workers[1].activity = "idle"
	_snapshot()
	world.resident_manager.end_resident_greeting()
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	world.agents[0].clear_reaction()
	world.agents[0].route.clear()
	_check(pantry.start(main_key), "main actor reserves first")
	_check(not pantry.start(A), "resident cannot compete with main owner")
	world.agents[0].position = world.ZONES.outer_living # Competition-only arrival fixture.
	world.agents[0].route.clear()
	pantry.pantry_donor = 1
	pantry._process(0.0)
	_check(not pantry.pantry_item and world.controllers[0].foraged_items == 1, "main wins only basket item")
	pantry._process(0.5)
	_check(world.controllers[0].foraged_items == 0 and pantry.rest_point.food_visible and not pantry.start(A), "only main consumes competing item")
	pantry.cancel()
	pantry.pantry_item = true
	run.workers[0].activity = "planning"
	_snapshot()
	# Interruptions before consumption preserve the basket; after consumption never refund.
	for activity in ["researching", "coding", "testing", "debugging", "planning", "waiting_approval", "unknown"]:
		run.workers[1].activity = "idle"
		_snapshot()
		resident.set_strolling(false)
		resident.position = resident.stroll_anchor # deterministic interruption-only fixture
		resident.zone_name = "hamlet"
		_check(pantry.start(A), "interrupt starts " + activity)
		run.workers[1].activity = activity
		_snapshot()
		_check(pantry.visit.is_empty() and pantry.rest_point.reserved_by != resident.get_instance_id() and pantry.pantry_item, "interrupt releases before consuming " + activity)
		if activity in ["researching", "coding", "testing", "debugging", "planning"]:
			_check(resident.foraging_enabled and resident.resource_activity == activity, "preserved work " + activity)
	for interruption in ["approval", "disconnect", "completed", "failed", "cancelled"]:
		run.workers[1].activity = "idle"
		run.workers[1].erase("outcome")
		run.workers[1].erase("requiresAction")
		_snapshot()
		resident = world.resident_manager.orca_residents[A]
		resident.set_strolling(false)
		resident.position = resident.stroll_anchor
		resident.zone_name = "hamlet"
		_check(pantry.start(A), "status starts " + interruption)
		if interruption == "disconnect": world.agent_slots.on_orca_snapshot([], "disconnected")
		else:
			if interruption == "approval": run.workers[1].requiresAction = true
			else: run.workers[1].outcome = "succeeded" if interruption == "completed" else interruption
			_snapshot()
		_check(pantry.visit.is_empty() and pantry.rest_point.reserved_by == -1 and pantry.pantry_item and not pantry.rest_point.food_visible, "status releases " + interruption)
		if interruption in ["completed", "failed", "cancelled"]:
			if world.resident_manager.orca_residents.has(A): world.resident_manager.remove_resident(A)
			world.registry.records.erase(A)
			run.workers[1].erase("outcome")
			_snapshot()
			resident = world.resident_manager.orca_residents[A]
			resident.set_process(gui)
			await _walk(resident, "arriving")
	# Consumed food is not refunded by approval/cancellation, and the meal stops.
	run.workers[1].erase("requiresAction")
	_snapshot()
	resident.set_strolling(false)
	resident.zone_name = "hamlet"
	# The resident starts from its assigned home; only this branch's arrival is synthetic.
	resident.position = resident.stroll_anchor
	_check(pantry.start(A), "post-consumption interruption starts")
	resident.position = world.ZONES.outer_living
	resident.route.clear()
	pantry._process(0.0)
	_check(not pantry.pantry_item and pantry.rest_point.food_visible, "post-consumption meal starts")
	run.workers[1].requiresAction = true
	_snapshot()
	pantry.cancel()
	_check(pantry.visit.is_empty() and not pantry.pantry_item and not pantry.rest_point.food_visible and pantry.rest_point.reserved_by == -1, "post-consumption cancellation never refunds or leaves food")
	pantry.pantry_item = true
	# Ownership defense: cancelling a stale visit cannot stop another reservation.
	run.workers[1].erase("requiresAction")
	_snapshot()
	resident.set_strolling(false)
	resident.position = resident.stroll_anchor
	resident.zone_name = "hamlet"
	_check(pantry.start(A), "ownership defense starts")
	pantry.rest_point.release(resident.get_instance_id())
	_check(pantry.rest_point.reserve(123456, "idle"), "foreign owner reserves")
	pantry.rest_point.start_work(123456, 1.0, true)
	pantry._process(0.0)
	_check(pantry.visit.is_empty() and pantry.rest_point.reserved_by == 123456 and pantry.rest_point.food_visible, "cancel releases only owned resource")
	pantry.rest_point.release(123456)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.map_settings_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.restoration.save_path))
	print("TASK83 ", "PASS" if failures == 0 else "FAIL", ": ", checks, " checks; continuous travel/one meal/home; competition/empty/unknown/interruptions/five work activities; GUI=", gui, "; FIXTURE; Live NOT_TESTED")
	quit(0 if failures == 0 else 1)
