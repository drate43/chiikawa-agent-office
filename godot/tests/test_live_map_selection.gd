extends "res://tests/test_expandable_district.gd"

# Separate processes use this test-only file; never touch the developer's preference.
const SETTINGS := "user://task72_fixture_map.cfg"
var stage := "write"


func _capture(label: String, actor) -> void:
	if not gui:
		return
	world.camera.position = actor.position
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	await process_frame
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "actual separate 900x600 GUI")
	_check(image.save_png(ProjectSettings.globalize_path("res://../docs/images/captures/world/map/task72-" + label + ".png")) == OK, "capture " + label)


func _selector_capture(label: String) -> void:
	if not gui: return
	world.village_view_mode = false
	world.control_panel.update_village_panels()
	world.monitor_panel.hide()
	world.control_panel.controls_host.show()
	for frame in range(3): await process_frame
	world.control_panel.controls_host.ensure_control_visible(world.map_comparison)
	for frame in range(3): await process_frame
	_check(world.map_comparison.is_visible_in_tree() and world.control_panel.controls_host.get_global_rect().intersects(world.map_comparison.get_global_rect()), "selector visible")
	if label == "expanded-choice":
		world.map_comparison.get_popup().popup()
		await process_frame
	await _capture(label, world.agents[0])
	world.map_comparison.get_popup().hide()


func _choose(expanded: bool) -> void:
	world.map_comparison.select(1 if expanded else 0)
	world.map_comparison.item_selected.emit(1 if expanded else 0)


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--stage="):
			stage = argument.trim_prefix("--stage=")
	if stage == "write":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	gui = DisplayServer.get_name() != "headless"
	root.size = Vector2i(900, 600)
	if gui:
		root.gui_embed_subwindows = true
		DisplayServer.window_set_size(root.size)
		DisplayServer.window_set_title("Task72 · FIXTURE · Live mode · 900x600")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	var developer_settings: String = world.map_settings_path
	_check(developer_settings.contains(ProjectSettings.globalize_path("res://").sha256_text()), "project-path namespace prevents same-name project collisions")
	world.map_settings_path = SETTINGS
	world.restoration_fixture_mode = true
	world.restoration_save_path = "user://task72_restoration_%d" % OS.get_process_id()
	root.add_child(main)
	_open_restoration_fixture()
	world.live_bridge.set_process(false)
	for frame in range(8): await physics_frame
	world.set_process(false)
	world.district_rest.set_process(true)
	world.district_rest.cooldown = 9999.0
	world.riverside.cooldown = 9999.0
	world.day_night.set_phase(0.5)
	if gui:
		var layer := CanvasLayer.new()
		layer.layer = 100
		root.add_child(layer)
		var label := Label.new()
		label.position = Vector2(580, 8)
		label.text = "Task72 FIXTURE · Live mode\nReal Live E2E: coordinator\nRestart stage: " + stage
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_shadow_color", Color.BLACK)
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		layer.add_child(label)
	_check(world.live_mode == 0, "actual development UI starts in Live mode")
	_check(world.map_comparison.name == "MapSelection" and world.map_comparison.get_item_text(0).begins_with("기본 마을") and world.map_comparison.get_item_text(1).begins_with("확장 마을"), "map selection is a regular GUI setting")
	_check(world.control_panel.controls_host.find_child("MapSelectionLabel", true, false).text == "지도 선택", "map selection has a visible setting label")
	if stage == "restore":
		_check(world.expanded_map and world.map_comparison.selected == 1 and world.world_size == Vector2i(2304, 1280), "fresh process restores explicit candidate selection")
		_check(world.camera.limit_right == 2304 and world.paths.size() == world.LAYOUT.links.size() + world.DISTRICT_CANDIDATE.links.size(), "restored actual map, camera and navigation graph")
		await _selector_capture("restored-expanded")
		_choose(false)
		_check(not world.expanded_map, "explicit base selection")
		print("TASK72 RESTORE PASS: ", checks, "; PID=", OS.get_process_id(), "; GUI=", gui)
		quit(1 if failed else 0)
		return
	if stage == "base":
		_check(not world.expanded_map and world.map_comparison.selected == 0, "fresh process restores explicit base selection")
		await _selector_capture("restored-base")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
		print("TASK72 BASE RESTART PASS: ", checks, "; PID=", OS.get_process_id(), "; GUI=", gui)
		quit(1 if failed else 0)
		return
	_check(not world.expanded_map and world.world_size == world.WORLD_SIZE, "clean default base")
	_check(not FileAccess.file_exists(SETTINGS), "startup did not persist implicit default")
	await _selector_capture("base-choice")
	world.map_switcher.set_map_comparison(true)
	_check(not FileAccess.file_exists(SETTINGS), "programmatic comparison does not persist")
	world.map_switcher.set_map_comparison(false)
	var zones: Dictionary = world.ZONES.duplicate(true)
	var obstacles: Array = world.blocking_props.duplicate()
	_choose(true)
	_check(world.expanded_map and world.map_comparison.selected == 1, "UI opt-in works in Live mode")
	var settings := ConfigFile.new()
	_check(settings.load(SETTINGS) == OK and settings.get_value("village", "map") == "expanded_candidate", "explicit selection persisted")
	_check(settings.get_sections() == PackedStringArray(["village"]) and settings.get_section_keys("village") == PackedStringArray(["map"]), "preference stores only map, no credentials/session data")
	for zone in ["central", "meadow", "forest", "study", "exam", "battle", "rest", "hamlet"]:
		_check(world.ZONES[zone] == zones[zone], "existing eight zones unchanged: " + zone)
	_check(world.blocking_props == obstacles, "obstacles unchanged")
	_check(world.camera.limit_right == 2304 and world.ground.get_used_cells().size() == 2880, "actual tile/camera bounds")
	_check(world.minimap.map_rect().has_point(world.minimap.world_to_map(world.ZONES.outer_living)), "selected bounds drive minimap")
	for frame in range(8): await physics_frame
	var nav_map: RID = world.navigation_region.get_navigation_map()
	var path := NavigationServer2D.map_get_path(nav_map, world.ZONES.east_trail, world.ZONES.outer_living, true)
	_check(not path.is_empty() and path[-1].distance_to(world.ZONES.outer_living) < 2, "actual navigation reaches expanded candidate")
	await _selector_capture("expanded-choice")
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.camera.zoom = Vector2.ONE
	world.agent_slots.on_live_session(_session(1))
	var actor = world.agents[0]
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	actor.controlled = false
	actor.clear_reaction()
	# Only initial fixture placement; the following visits use continuous movement.
	actor.position = world.ZONES.rest + Vector2(-100, 20)
	var progress: Dictionary = world.registry.records["codex:district"].taskProgress.duplicate(true)
	await _trip("codex:district", actor, "main")
	world.agent_slots.on_live_session(_session(2, "unknown", "tool_finished", "running"))
	_check(not world.district_rest.eligible("codex:district"), "unknown main remains ineligible")
	var child := {"dispatchId": "task72-child", "parentDispatchId": "task72-parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
	# Fill every cast slot so the child becomes a resident (docs/CHARACTER_ASSIGNMENT.md: residents only when the cast is full).
	var workers := [{"dispatchId": "task72-parent", "activity": "unknown", "workerState": "ready", "outcome": "in_progress"}]
	for n in range(world.agents.size()):
		workers.append({"dispatchId": "task72-occupant-%d" % n, "activity": "unknown", "workerState": "ready", "outcome": "in_progress"})
	workers.append(child)
	var run := {"id": "task72-fixture", "workers": workers}
	world.social_director.social_seen_runs[run.id] = true # Idle occupants would start a run social scene that blocks visits.
	world.agent_slots.on_orca_snapshot([run], "connected")
	var resident = world.resident_manager.orca_residents["orca:task72-child"]
	for frame in range(1200):
		await physics_frame
		if resident.passage_phase.is_empty(): break
	_check(resident.passage_phase.is_empty(), "resident arrives naturally in selected map")
	await _trip("orca:task72-child", resident, "resident")
	_check(world.registry.records["orca:task72-child"].currentActivity == "unknown" and world.registry.records["orca:task72-child"].lifecycle == "running", "free resident visit does not infer Idle/completion")
	# Start a second real trip, then request base while beyond its bounds.
	world.agent_slots.on_live_session(_session(3))
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	actor.clear_reaction()
	_check(world.district_rest.start("codex:district"), "in-flight switch trip")
	for frame in range(3600):
		await physics_frame
		if actor.position.x > world.WORLD_SIZE.x: break
	_check(actor.position.x > world.WORLD_SIZE.x, "visitor naturally crosses base boundary")
	_choose(false)
	_check(world.pending_existing_map and world.expanded_map and world.district_rest.visit.phase == "return", "base switch waits for visitor")
	_check(not world.district_rest.eligible("orca:task72-child"), "pending shrink blocks new visits")
	_check(settings.load(SETTINGS) == OK and settings.get_value("village", "map") == "base", "pending explicit base choice persists immediately")
	for frame in range(3600):
		var before: Vector2 = actor.position
		await physics_frame
		world._process(0.0)
		_check(actor.position.distance_to(before) < 4, "switch return is continuous")
		if not world.expanded_map: break
	_check(not world.expanded_map and not world.pending_existing_map and actor.position.x < 2048, "shrink completes after continuous return")
	_check(world.district_rest.rest_point.reserved_by == -1, "switch releases reservation")
	_check(world.registry.records["codex:district"].taskProgress == progress, "map selection creates no worker progress")
	_check(world.paths.size() == world.LAYOUT.links.size() and world.camera.limit_right == 2048, "base graph/camera restored")
	world.resident_manager.end_resident_greeting() # End unrelated greeting fixture before the next isolated case.
	# A visit whose origin is already outside must still find a safe home.
	world.map_switcher.set_map_comparison(true)
	actor.position = world.ZONES.outer_living # Explicit edge-case fixture only.
	actor.route.clear()
	actor.clear_reaction()
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	_check(world.district_rest.start("codex:district"), "outside-origin fixture starts")
	world.map_switcher.set_map_comparison(false)
	_check(world.district_rest.visit.origin == world.ZONES.east_trail, "outside origin replaced by reachable base return")
	# Interrupt while shrinking: cancelled reservation must not strand the visitor.
	world.agent_slots.on_live_session(_session(4, "unknown", "tool_finished", "running"))
	_check(world.district_rest.visit.is_empty() and world.district_rest.rest_point.reserved_by == -1, "interruption releases reservation")
	for frame in range(3600):
		var before: Vector2 = actor.position
		await physics_frame
		world._process(0.0)
		_check(actor.position.distance_to(before) < 4, "interrupted shrink remains continuous")
		if not world.expanded_map: break
	_check(not world.expanded_map, "interrupted shrink eventually finishes")
	# A disconnected outside resident must remain frozen while shrink waits.
	world.map_switcher.set_map_comparison(true)
	resident.position = world.ZONES.outer_living # Explicit disconnect edge-case fixture only.
	world.agent_slots.on_orca_snapshot([run], "disconnected")
	world.map_switcher.set_map_comparison(false)
	var frozen: Vector2 = resident.position
	for frame in range(8):
		await physics_frame
		world._process(0.0)
	_check(resident.position == frozen and resident.route.is_empty() and world.pending_existing_map, "disconnected resident freezes and safe shrink waits")
	world.agent_slots.on_orca_snapshot([run], "connected")
	for frame in range(3600):
		await physics_frame
		world._process(0.0)
		if not world.expanded_map: break
	_check(not world.expanded_map, "reconnection permits waiting shrink")
	# Restored expansion must also permit genuine resident departure routes.
	_choose(true)
	child.outcome = "succeeded"
	child.workerState = "completed"
	world.agent_slots.on_orca_snapshot([run], "connected")
	# Confirmed success visits the reward counter before leaving; world._process is off here, so tick it.
	for frame in range(7200):
		if resident.passage_phase == "departing": break
		await physics_frame
		world.resident_manager.tick_resident_completion(1.0 / 60.0)
	_check(resident.passage_phase == "departing", "selected map uses real departure")
	for frame in range(1200):
		await physics_frame
		if not world.resident_manager.orca_residents.has("orca:task72-child"): break
	_check(not world.resident_manager.orca_residents.has("orca:task72-child"), "resident walks out and is removed")
	print("TASK72 WRITE PASS: ", checks, "; PID=", OS.get_process_id(), "; GUI=", gui, "; Fixture in Live mode; real Live E2E left to coordinator")
	quit(1 if failed else 0)
