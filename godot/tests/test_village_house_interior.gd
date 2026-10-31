extends "res://tests/test_resident_district_homes.gd"

var resident
var house
var frames := PackedStringArray(["frame,phase,x,y,inside"])
var frame_number := 0
var recording_phase := "arrival-road"

func _step(phase: String) -> void:
	recording_phase = phase
	var before: Vector2 = resident.position
	if gui:
		await physics_frame
	else:
		resident._process(0.1)
	house._process(1.0 / 60.0 if gui else 0.1)
	_check(resident.position.distance_to(before) <= (5.0 if gui else 10.51), "continuous outdoor movement " + phase)
	if not gui:
		_record_frame()

func _record_frame() -> void:
	if not is_instance_valid(resident): return
	frames.append("%d,%s,%.3f,%.3f,%s" % [frame_number, recording_phase, resident.position.x, resident.position.y, house.owns(A)])
	frame_number += 1

func _home() -> void:
	for frame in range(12000 if gui else 2500):
		if house.owns(A): return
		await _step("return-door")
	print("HOME TIMEOUT ", resident.position, " home=", resident.home_index, " phase=", resident.passage_phase, " paused=", resident.passage_paused, " route=", resident.route, " record=", world.registry.records.get(A))
	_check(false, "walk through door timeout")

func _capture(label: String, _actor = null) -> void:
	if not gui: return
	recording_phase = label
	for frame in range(3): await process_frame
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "actual 900x600 GUI")
	_check(image.save_png("res://../docs/images/captures/world/homes/task84-" + label + ".png") == OK, "capture " + label)

func _click(position: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = position
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame

func _run() -> void:
	gui = DisplayServer.get_name() != "headless"
	root.size = Vector2i(900, 600)
	if gui:
		DisplayServer.window_set_size(root.size)
		DisplayServer.window_set_title("Task84 FIXTURE · Live NOT_TESTED · 900x600")
	var main = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.restoration_fixture_mode = true
	world.restoration_save_path = "user://task84_rest_%d" % OS.get_process_id()
	world.map_settings_path = "user://task84_map_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	for frame in range(8): await physics_frame
	world.set_process(false)
	world.riverside.set_process(false)
	world.district_rest.set_process(false)
	world.riverside.cooldown = 99999.0
	world.district_rest.cooldown = 99999.0
	# Keep unrelated social staging out of this manually driven travel fixture (same as test_expandable_district).
	world.social_director.end_social()
	world.social_director.social_cooldown = 9999.0
	house = world.house_interior
	house.set_process(false)
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	world.status_label.hide()
	world.day_night.set_phase(0.5)
	if gui:
		var layer := CanvasLayer.new()
		layer.layer = 100
		root.add_child(layer)
		var label := Label.new()
		label.text = "Task84 FIXTURE · synthetic registry\nLive NOT_TESTED · 900×600 · 주민 실내 휴식"
		label.position = Vector2(270, 530)
		label.add_theme_color_override("font_color", Color("#332a25"))
		layer.add_child(label)
	house.open()
	_check(not house.room.visible and world.resident_manager.orca_residents.is_empty(), "base has no entrance or generated occupant")
	world.map_switcher.set_map_comparison(true)
	house.open()
	_check(house.room.visible and house.occupant_key.is_empty() and world.resident_manager.orca_residents.is_empty(), "empty house opens without creating resident")
	house.close()
	# Working parent avoids the unrelated greeting; no invented live child input.
	run.workers = [run.workers[0], run.workers[1], run.workers[2],
		{"dispatchId": "house_main_a", "workerState": "ready", "activity": "unknown"},
		{"dispatchId": "house_main_b", "workerState": "ready", "activity": "unknown"}]
	run.workers[0].activity = "planning"
	run.workers[1].activity = "idle"
	_snapshot()
	resident = world.resident_manager.orca_residents[A]
	if gui: physics_frame.connect(_record_frame)
	for actor in world.resident_manager.orca_residents.values(): actor.set_process(gui)
	var original = resident
	_check(resident.home_index == 0 and world.resident_manager.orca_residents[B].home_index == 1, "one existing first house only")
	world.camera.position = house.door_position() + Vector2(0, -50)
	world.camera.zoom = Vector2.ONE
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	# Continuous real frames from entry road through house door.
	for frame in range(12000 if gui else 2500):
		if resident.position.distance_to(house.door_position()) < 150: break
		await _step("arrival-road")
	await _capture("outside-approach")
	await _home()
	_check(resident.position == house.door_position() and not resident.visible and house.rest_tween != null, "original resident reaches door before indoor rest")
	var observed: Dictionary = world.registry.records[A].duplicate(true)
	var tween = house.rest_tween
	_snapshot()
	observed = world.registry.records[A].duplicate(true)
	_check(world.resident_manager.orca_residents[A] == original and house.rest_tween == tween and house.occupant_key == A and world.resident_manager.orca_residents.size() == 2, "duplicate has one actor one occupant one rest tween")
	_check(not house.try_enter(world.resident_manager.orca_residents[B]), "second house cannot occupy first room")
	world.monitor_panel.selected_key = A
	world.camera_director.follow_selected = true
	var selected: int = world.selected_agent
	var camera_position: Vector2 = world.camera.position
	var camera_zoom: Vector2 = world.camera.zoom
	if gui:
		var point: Vector2 = root.get_canvas_transform() * (house.door_position() + Vector2(0, -30))
		await _click(point)
	else:
		house.open()
	_check(house.room.visible, "house world click opens room")
	for frame in range(45 if gui else 3): await _step("interior-rest")
	await _capture("interior-rest")
	_check(world.registry.records[A] == observed and resident.position == house.door_position(), "indoor rest never changes observed work or outside position")
	# Input is consumed in the room; village camera/selection/follow are retained.
	world._process(0.0)
	_check(world.camera.position == camera_position and world.camera.zoom == camera_zoom, "live world camera tick stays outside while room open")
	var zoom_event := InputEventMouseButton.new()
	zoom_event.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom_event.pressed = true
	world._unhandled_input(zoom_event)
	if gui:
		await _click(house.back_button.position + Vector2(80, 15))
	else: house.close()
	_check(not house.room.visible and world.camera.position == camera_position and world.camera.zoom == camera_zoom and world.selected_agent == selected and world.monitor_panel.selected_key == A and world.camera_director.follow_selected, "back restores same camera selection follow and controls")
	await _capture("click-back")
	run.workers[1].activity = "coding"
	_snapshot()
	_check(not house.owns(A) and resident.visible and resident.position == house.door_position() and resident.foraging_enabled and house.rest_tween == null, "work exits through same door before existing route")
	for frame in range(45 if gui else 5): await _step("exit-work")
	await _capture("exit-to-work")
	await _route(resident)
	_check(resident.forage_tween != null, "walk reaches existing work")
	run.workers[1].activity = "idle"
	_snapshot()
	await _home()
	_check(house.owns(A), "work return enters same home")
	if not gui:
		for activity in ["researching", "coding", "testing", "debugging", "planning"]:
			run.workers[1].activity = activity
			_snapshot()
			_check(not house.owns(A) and resident.visible and resident.foraging_enabled and resident.resource_activity == activity, "existing work exits " + activity)
			await _route(resident)
			run.workers[1].activity = "idle"
			_snapshot()
			await _home()
		# Reuse the existing pantry visit from the indoor resident, then walk home.
		for id in ["interior84a", "interior84b"]:
			world.restoration.observe({"dispatchId": id, "outcome": "in_progress", "workerState": "ready"})
			world.restoration.observe({"dispatchId": id, "outcome": "succeeded"})
		var pantry = world.district_rest
		pantry.rest_point.visible = true
		pantry.pantry_item = true
		_check(pantry.start(A) and not house.owns(A) and resident.visible and resident.position == house.door_position(), "pantry exits interior through door")
		await _route(resident)
		pantry._process(0.0)
		_check(pantry.visit.get("sharing") == "resident_meal" and not pantry.pantry_item, "existing pantry consumes after walking from room")
		pantry.return_home()
		await _route(resident)
		pantry._process(0.0)
		await _home()
		_check(house.owns(A) and pantry.visit.is_empty(), "pantry natural return reenters same interior")
		world.agent_slots.on_bridge_connection(false)
		_check(not house.owns(A) and resident.visible and house.rest_tween == null and resident.position == house.door_position(), "bridge disconnect exits and freezes at door")
		_snapshot()
		await _home()
		var mode = world.control_panel.controls_panel.find_child("AgentMode", true, false)
		mode.item_selected.emit(1)
		_check(house.occupant_key.is_empty() and house.rest_tween == null and world.resident_manager.orca_residents.is_empty(), "Mock switch clears interior and all residents")
		await process_frame
		mode.item_selected.emit(0)
		_snapshot()
		resident = world.resident_manager.orca_residents[A]
		for actor in world.resident_manager.orca_residents.values(): actor.set_process(false)
		await _home()
		for interruption in ["unknown", "waiting_approval", "approval", "disconnect", "failed", "cancelled", "completed", "session_end", "remove", "map"]:
			_check(house.owns(A), "interruption begins inside " + interruption)
			var door: Vector2 = resident.position
			if interruption == "approval": run.workers[1].requiresAction = true
			elif interruption == "disconnect": world.agent_slots.on_orca_snapshot([], "disconnected")
			elif interruption in ["failed", "cancelled", "completed"]: run.workers[1].outcome = "succeeded" if interruption == "completed" else interruption
			elif interruption == "session_end":
				world.registry.records[A].provider = "claude"
				world.registry.records[A].lastEvent = "session_end"
				world.resident_manager.update_orca_resident(A, "disconnected", "idle")
			elif interruption == "remove": world.resident_manager.remove_resident(A)
			elif interruption == "map": world.map_switcher.set_map_comparison(false)
			else: run.workers[1].activity = interruption
			if interruption not in ["disconnect", "remove", "map", "session_end"]: _snapshot()
			house._process(0.0)
			_check(house.occupant_key.is_empty() and house.rest_tween == null, "interruption clears interior " + interruption)
			if world.resident_manager.orca_residents.has(A):
				_check(resident.visible and resident.position == door and resident.body_offset == Vector2.ZERO, "exit at door without teleport " + interruption)
				if interruption == "completed":
					await _reward(resident, A) # Confirmed success collects its reward first (docs/D4_ACTIVITY_MAPPING.md).
				if interruption in ["completed", "session_end"]:
					_check(resident.passage_phase == "departing", "existing departure " + interruption)
					await _walk(resident, "departing")
				if world.resident_manager.orca_residents.has(A): world.resident_manager.remove_resident(A)
			if interruption == "map":
				await _walk(world.resident_manager.orca_residents[B], "relocating")
				world._process(0.0)
				house.open()
				_check(not world.expanded_map and not house.room.visible, "base hides entrance after natural relocation")
				break
			world.registry.records.erase(A)
			run.workers[1].erase("requiresAction")
			run.workers[1].erase("outcome")
			run.workers[1].activity = "idle"
			if interruption == "map":
				world.map_switcher.set_map_comparison(true)
			_snapshot()
			resident = world.resident_manager.orca_residents[A]
			resident.set_process(false)
			await _home()
		if world.resident_manager.orca_residents.has(A): world.resident_manager.remove_resident(A)
		house.open()
		house._process(0.0)
		_check(house.occupant_key.is_empty() and house.rest_tween == null and not world.resident_manager.orca_residents.has(A), "removal leaves empty room and no residue")
		house.close()
	else:
		var file := FileAccess.open("res://../docs/task84-continuous-frames.csv", FileAccess.WRITE)
		file.store_string("\n".join(frames))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.map_settings_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.restoration.save_path))
	print("TASK84 ", "GUI" if gui else "HEADLESS", " PASS" if failures == 0 else " FAIL", " checks=", checks, " continuous_frames=", frame_number, " FIXTURE; Live NOT_TESTED")
	quit(0 if failures == 0 else 1)
