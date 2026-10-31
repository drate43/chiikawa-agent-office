extends SceneTree

var world
var run: Dictionary
var child: Dictionary
var actor
var resident
var banner: Label
var checks := 0
const PARENT := "orca:ctx_gui_greeting_parent"
const CHILD := "orca:ctx_gui_greeting_child"


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		push_error("RESIDENT GREETING GUI FAIL: " + message)
		quit(1)
		assert(value, message)


func _frame() -> void:
	var before: Vector2 = resident.position if is_instance_valid(resident) else Vector2.ZERO
	await process_frame
	world.resident_manager.tick_resident_greeting(1.0 / 60.0)
	if is_instance_valid(resident):
		_check(resident.position.distance_to(before) <= 1.76, "continuous movement")


func _capture(phase: String) -> void:
	banner.text = "Task79 FIXTURE | " + phase + " | Live NOT_TESTED"
	if is_instance_valid(resident):
		world.camera.position = resident.position + Vector2(0, -60)
	world.camera.zoom = Vector2.ONE
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	await _frame()
	await _frame()
	var image: Image = root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "actual 900x600 window and render")
	_check(image.save_png("res://../docs/images/captures/activities/social/task79-" + phase + ".png") == OK, "capture " + phase)
	print("GUI_CAPTURE ", phase, " frame=", Engine.get_process_frames(), " greeting=", world.resident_manager.resident_greeting, " position=", resident.position if is_instance_valid(resident) else Vector2.ZERO)


func _wait_phase(phase: String) -> void:
	for _tick in range(9000):
		if world.resident_manager.resident_greeting.get("phase", "") == phase:
			return
		await _frame()
	_check(false, "timeout greeting " + phase)


func _new_child(suffix: String, expanded: bool = false) -> void:
	if world.resident_manager.orca_residents.has(CHILD):
		child.outcome = "cancelled"
		world.agent_slots.on_orca_snapshot([run], "connected")
		await process_frame
	# New fixture dispatch identity; never restart the same dispatch greeting.
	child = {"dispatchId": "ctx_gui_greeting_child" + suffix, "parentDispatchId": "ctx_gui_greeting_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
	run.workers = [run.workers[0], child]
	world.agent_slots.on_orca_snapshot([run], "connected")
	resident = world.resident_manager.orca_residents["orca:" + child.dispatchId]
	_check(resident.passage_phase == "arriving", "entry walking precedes greeting")
	_check((resident.home_index >= 0) == expanded, "expected district home reservation")
	await _capture("entry" + suffix)
	await _wait_phase("approach")
	_check(resident.passage_phase.is_empty(), "arrival completed before approach")


func _run() -> void:
	_check(DisplayServer.get_name() != "headless", "requires actual GUI")
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	var main = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://task79_gui_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _tick in range(5):
		await process_frame
	world.set_process(false)
	world.riverside.set_process(false)
	world.district_rest.set_process(false)
	world.day_night.set_phase(0.5)
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	var layer := CanvasLayer.new()
	root.add_child(layer)
	banner = Label.new()
	banner.position = Vector2(12, 12)
	banner.add_theme_color_override("font_shadow_color", Color.BLACK)
	banner.add_theme_constant_override("shadow_offset_x", 1)
	layer.add_child(banner)
	run = {"id": "run_greeting_gui_fixture", "workers": [{"dispatchId": "ctx_gui_greeting_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]}
	world.agent_slots.on_orca_snapshot([run], "connected")
	for controller in world.controllers:
		controller.set_process(false)
	for agent in world.agents:
		agent.set_physics_process(false)
	var index: int = world.orca_slots[PARENT]
	actor = world.agents[index]
	world.controllers[index].clear_assignment()
	actor.clear_reaction()
	# Only the initial neutral parent fixture is placed; resident movement is real frames.
	actor.position = world.ZONES.rest
	actor.controlled = false
	for expanded in [false, true]:
		if expanded:
			world.map_switcher.set_map_comparison(true)
		await _new_child("_district" if expanded else "", expanded)
		var key: String = "orca:" + child.dispatchId
		var instance: int = resident.get_instance_id()
		var home: int = resident.home_index
		var sequence: int = world.registry.records[key].eventSequence
		await _capture("approach-district" if expanded else "approach")
		await _wait_phase("greet")
		_check(actor.reaction_kind == "social_acknowledge" and resident.greeting_label.text.contains("게임 연출"), "parent reply")
		await _capture("reply-district" if expanded else "reply")
		for _tick in range(9000):
			world.agent_slots.on_orca_snapshot([run], "connected")
			await _frame()
			if world.resident_manager.resident_greeting.is_empty() and resident.strolling:
				break
		_check(resident.strolling and resident.position.distance_to(resident.stroll_anchor) <= 70.0, "returned to assigned home")
		_check(resident.get_instance_id() == instance and resident.home_index == home, "same resident and stable home reservation")
		_check(world.registry.records[key].currentActivity == "unknown" and world.registry.records[key].eventSequence == sequence, "visual movement preserves observations")
		await _capture("home-district" if expanded else "home")
		for _tick in range(120):
			world.agent_slots.on_orca_snapshot([run], "connected")
			await _frame()
			_check(world.resident_manager.resident_greeting.is_empty(), "duplicate snapshot did not restart greeting")
		child.outcome = "succeeded"
		world.agent_slots.on_orca_snapshot([run], "connected")
		_check(resident.passage_phase == "departing", "departure walks")
		await _capture("departure-district" if expanded else "departure")
		for _tick in range(9000):
			if not world.resident_manager.orca_residents.has(key):
				break
			await _frame()
		_check(not world.resident_manager.orca_residents.has(key), "departure removed resident and home reservation")
	# Negative scenarios each begin with a newly confirmed child and actual approach.
	for interruption in ["work", "disconnect", "departure"]:
		await _new_child("_" + interruption, true)
		var key: String = "orca:" + child.dispatchId
		await _capture(interruption + "-before")
		if interruption == "work":
			child.activity = "coding"
			child.activityEvidence = {"source": "official_worker_transcript", "tool": "apply_patch"}
			world.agent_slots.on_orca_snapshot([run], "connected")
			_check(resident.foraging_enabled and resident.foraging_point != null, "confirmed work wins")
			_check(resident.foraging_point.reserved_by == resident.get_instance_id(), "resource owner")
		elif interruption == "disconnect":
			world.agent_slots.on_bridge_connection(false)
		else:
			child.outcome = "succeeded"
			world.agent_slots.on_orca_snapshot([run], "connected")
		world.resident_manager.tick_resident_greeting(0.0)
		_check(world.resident_manager.resident_greeting.is_empty() and not resident.greeting_active and resident.greeting_route.is_empty(), "cancel greeting on " + interruption)
		await _capture(interruption + "-cancelled")
		if interruption == "disconnect":
			var frozen: Vector2 = resident.position
			for _tick in range(120):
				await _frame()
			_check(resident.position == frozen, "disconnect freezes resident")
			world.agent_slots.on_orca_snapshot([run], "connected")
		elif interruption == "departure":
			for _tick in range(9000):
				if not world.resident_manager.orca_residents.has(key):
					break
				await _frame()
			_check(not world.resident_manager.orca_residents.has(key), "cancelled greeting exits naturally")
		if world.resident_manager.orca_residents.has(key):
			child.outcome = "cancelled"
			world.agent_slots.on_orca_snapshot([run], "connected")
		await process_frame
		for points in world.interactions.values():
			for point in points:
				_check(point.reserved_by == -1 or point.reserved_by in [0, 1, 2], "no stale resident resource reservation")
	_check(world.resident_manager.orca_residents.is_empty(), "no stale resident home reservations")
	print("RESIDENT GREETING GUI PASS: ", checks, " checks; actual continuous 900x600 Fixture base/district arrival, approach, reply, home, duplicate, departure, work/disconnect/departure cancellation; Live NOT_TESTED")
	quit(0)
