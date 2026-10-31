extends SceneTree

var world
var gui := false
var checks := 0
var failed := false


func _open_restoration_fixture() -> void:
	# Existing district tests exercise travel after restoration; never touch Live saves.
	for id in ["district-fixture-a", "district-fixture-b"]:
		world.restoration.observe({"dispatchId": id, "outcome": "in_progress", "workerState": "ready"})
		world.restoration.observe({"dispatchId": id, "outcome": "succeeded"})
	world.district_rest.rest_point.visible = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.restoration.save_path))


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failed = true
		push_error("DISTRICT FAIL: " + message)
		quit(1)
		assert(value, message)


func _session(sequence: int, activity: String = "idle", event: String = "session_idle", lifecycle: String = "waiting") -> Dictionary:
	return {"key": "codex:district", "provider": "codex", "sessionId": "district", "currentActivity": activity, "state": activity, "lastEvent": event, "lifecycle": lifecycle, "connected": true, "connectionStatus": "connected", "eventSequence": sequence}


func _capture(label: String, actor) -> void:
	if not gui:
		return
	world.camera.position = actor.position
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	await process_frame
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "actual GUI dimensions")
	_check(image.save_png(ProjectSettings.globalize_path("res://../docs/images/captures/world/map/task71-" + label + ".png")) == OK, "GUI capture " + label)


func _trip(key: String, actor, prefix: String) -> void:
	var origin: Vector2 = actor.position
	_check(world.district_rest.start(key), "visit starts " + prefix)
	_check(not world.district_rest.start(key) and not world.riverside.start(key), "single shared reservation and no double activity")
	_check(world.district_rest.rest_point.reserved_by == actor.get_instance_id(), "real RestSpot reserved")
	if prefix == "main":
		_check(not world.social_director.social_available(0), "rest visit excludes overlapping social movement")
	await _capture(prefix + "-village", actor)
	var resting := false
	var returning := false
	var rest_motion := false
	var crossed_boundary := false
	for frame in range(7200):
		var before: Vector2 = actor.position
		await physics_frame
		_check(actor.position.distance_to(before) < 4.0, "continuous natural movement")
		_check(Rect2(Vector2.ZERO, Vector2(world.world_size)).has_point(actor.position), "world bounds")
		if world.district_rest.visit.is_empty():
			break
		crossed_boundary = crossed_boundary or actor.position.x > world.WORLD_SIZE.x
		var phase: String = world.district_rest.visit.phase
		if phase == "resting" and not resting:
			resting = true
			await _capture(prefix + "-rest", actor)
		if phase == "resting" and world.district_rest.rest_point.animation_state == "working":
			rest_motion = rest_motion or (actor.active_action_type == "resting" if prefix == "main" else actor.body_offset.length() > 0.1)
		if phase == "return" and not returning:
			returning = true
			await _capture(prefix + "-return", actor)
	_check(crossed_boundary and resting and returning and rest_motion and world.district_rest.visit.is_empty(), "continuous walk, existing rest animation, return, release: crossed=%s resting=%s returning=%s motion=%s visit=%s actor=%s" % [crossed_boundary, resting, returning, rest_motion, world.district_rest.visit.get("phase", "empty"), actor.position])
	_check(actor.position.distance_to(origin) < 20.0, "walked back to departure point")
	_check(world.district_rest.rest_point.reserved_by == -1, "real RestSpot released")
	await _capture(prefix + "-home", actor)


func _run() -> void:
	gui = DisplayServer.get_name() != "headless"
	root.size = Vector2i(900, 600)
	if gui:
		DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var settings_path := "user://task71_fixture_%d.cfg" % OS.get_process_id()
	main.get_node("World").map_settings_path = settings_path
	main.get_node("World").restoration_fixture_mode = true
	main.get_node("World").restoration_save_path = "user://task71_restoration_%d" % OS.get_process_id()
	root.add_child(main)
	world = main.get_node("World")
	_open_restoration_fixture()
	world.live_bridge.set_process(false)
	for frame in range(8):
		await physics_frame
	world.set_process(false)
	# Keep unrelated social staging out of this manually driven travel fixture.
	world.social_director.end_social()
	world.social_director.social_cooldown = 9999.0
	world.district_rest.set_process(true)
	world.district_rest.cooldown = 9999.0
	world.riverside.cooldown = 9999.0
	world.day_night.set_phase(0.5)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.camera.zoom = Vector2.ONE
	if gui:
		var layer := CanvasLayer.new()
		layer.layer = 100
		root.add_child(layer)
		var label := Label.new()
		label.position = Vector2(750, 12)
		label.text = "Task71 FIXTURE\nLive NOT_TESTED"
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_shadow_color", Color.BLACK)
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		layer.add_child(label)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	world.live_mode = 0
	world.agent_slots.on_live_session(_session(1))
	var actor = world.agents[0]
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	world.cast.stop_waiting_roam(0)
	actor.clear_reaction()
	actor.controlled = false
	# Initial Fixture placement only. All visit and return movement uses real physics.
	actor.position = world.ZONES.rest + Vector2(-100, 20)
	var progress: Dictionary = world.registry.records["codex:district"].taskProgress.duplicate(true)
	_check(world.live_mode == 0 and world.world_size == Vector2i(2048, 1152), "Live startup existing bounds")
	_check(not world.ZONES.has("outer_living") and world.paths.size() == world.LAYOUT.links.size(), "existing layout default")
	var original_zones: Dictionary = world.ZONES.duplicate(true)
	var original_props: Array[Vector2] = world.blocking_props.duplicate()
	await _overview("existing")
	world.map_comparison.select(1)
	world.map_comparison.item_selected.emit(1)
	for frame in range(8):
		await physics_frame
	_check(world.expanded_map and world.world_size == Vector2i(2304, 1280), "GUI selector changes actual bounds")
	_check(world.camera.limit_right == 2304 and world.ground.get_used_cells().size() == 2880, "camera and ground grow")
	_check(world.paths.size() == world.LAYOUT.links.size() + world.DISTRICT_CANDIDATE.links.size() and world.path_graph.are_points_connected(world.zone_ids.outer_living, world.path_graph.get_point_connections(world.zone_ids.outer_living)[0]), "loop graph connected")
	_check(world.blocking_props == original_props, "existing obstacles unchanged")
	for zone in original_zones:
		_check(world.ZONES[zone] == original_zones[zone], "existing zone coordinates " + zone)
	_check(world.minimap.map_rect().has_point(world.minimap.world_to_map(world.ZONES.outer_living)), "expanded minimap includes district")
	var nav_map: RID = world.navigation_region.get_navigation_map()
	var nav_path := NavigationServer2D.map_get_path(nav_map, world.ZONES.east_trail, world.ZONES.outer_living, true)
	_check(not nav_path.is_empty() and nav_path[-1].distance_to(world.ZONES.outer_living) < 2.0, "NavigationServer reaches beyond old boundary")
	var district_roads := 0
	for road_index in range(world.LINKS.size()):
		if world.LINKS[road_index][0] != "outer_living" and world.LINKS[road_index][1] != "outer_living":
			continue
		district_roads += 1
		var road: PackedVector2Array = world.paths[road_index]
		for i in range(road.size() - 1):
			for obstacle in world.blocking_props:
				_check(Geometry2D.get_closest_point_to_segment(obstacle, road[i], road[i + 1]).distance_to(obstacle) >= 64.0, "new path obstacle clearance")
	_check(district_roads == world.DISTRICT_CANDIDATE.links.size(), "all district roads checked")
	await _overview("expanded")
	world.camera.zoom = Vector2.ONE
	await _trip("codex:district", actor, "main")
	_check(world.registry.records["codex:district"].taskProgress == progress, "no worker progress mutation")
	world.district_rest.cooldown = 9999.0
	world.riverside.cooldown = 9999.0
	# Unknown Orca/main state is never inferred as Idle from ready/in_progress.
	world.agent_slots.on_live_session(_session(2, "unknown", "tool_finished", "running"))
	_check(not world.district_rest.eligible("codex:district"), "unknown main is not Idle")
	world.controllers[0].clear_assignment()
	world.agent_slots.on_live_session(_session(3))
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	actor.clear_reaction()
	_check(world.district_rest.start("codex:district"), "restart")
	var preserved: Dictionary = world.district_rest.visit.duplicate()
	world.agent_slots.on_live_session(_session(2, "coding", "tool_started", "running"))
	_check(world.district_rest.visit == preserved, "stale event cannot interrupt")
	world.agent_slots.on_live_session(_session(4))
	_check(world.district_rest.visit == preserved, "fresh Idle snapshot preserves route")
	world.agent_slots.on_live_session(_session(5, "waiting_approval", "approval_requested"))
	_check(world.district_rest.visit.is_empty(), "approval interrupts/releases immediately")
	# Interruption matrix uses synthetic phase fixtures, separate from the natural trips above.
	var sequence := 10
	for phase in ["approach", "resting", "return"]:
		for event in ["coding", "waiting_approval", "disconnect", "completed", "bridge"]:
			world.agent_slots.on_live_session(_session(sequence))
			sequence += 1
			world.controllers[0].clear_assignment()
			world.controllers[0].agent_activity = "idle"
			actor.clear_reaction()
			_check(world.district_rest.start("codex:district"), "matrix reserve " + phase + event)
			world.district_rest.visit.phase = phase
			if event == "bridge":
				world.agent_slots.on_bridge_connection(false)
			else:
				var next := _session(sequence, event, "tool_started", "running")
				if event == "disconnect":
					next.connected = false
					next.connectionStatus = "disconnected"
				if event == "completed":
					next.lifecycle = "completed"
				world.agent_slots.on_live_session(next)
			sequence += 1
			_check(world.district_rest.visit.is_empty() and world.district_rest.rest_point.reserved_by == -1 and world.district_rest.rest_point.animation_state == "idle", "matrix releases/clears rest " + phase + event)
	var child := {"dispatchId": "river-child", "parentDispatchId": "river-parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
	var run := {"id": "river-run", "workers": [{"dispatchId": "river-parent", "activity": "unknown", "workerState": "ready", "outcome": "in_progress"}, child,
		{"dispatchId": "river-main-extra", "activity": "unknown", "workerState": "ready", "outcome": "in_progress"}]}
	for index in range(5):
		run.workers.insert(1, {"dispatchId": "river-fill-%d" % index, "activity": "unknown", "workerState": "ready", "outcome": "in_progress"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	var key := "orca:river-child"
	var resident = world.resident_manager.orca_residents[key]
	for frame in range(1200):
		await physics_frame
		if resident.passage_phase.is_empty():
			break
	_check(resident.passage_phase.is_empty(), "resident naturally enters")
	world.district_rest.cooldown = 9999.0
	world.riverside.cooldown = 9999.0
	await _trip(key, resident, "resident")
	_check(world.registry.records[key].currentActivity == "unknown", "free resident does not become observed Idle")
	world.district_rest.cooldown = 9999.0
	world.riverside.cooldown = 9999.0
	_check(world.district_rest.start(key), "resident reserves")
	world.agent_slots.on_orca_snapshot([run], "connected")
	_check(world.district_rest.owns(key), "duplicate resident snapshot keeps visit")
	world.agent_slots.on_orca_snapshot([run], "disconnected")
	_check(world.district_rest.visit.is_empty() and resident.route.is_empty(), "disconnect releases/freezes")
	world.agent_slots.on_orca_snapshot([run], "connected")
	_check(world.resident_manager.orca_residents[key] == resident and world.district_rest.start(key), "same resident reconnects safely")
	child.activity = "coding"
	world.agent_slots.on_orca_snapshot([run], "connected")
	_check(world.district_rest.visit.is_empty() and resident.foraging_enabled, "work interrupts and hands movement back")
	child.activity = "unknown"
	world.agent_slots.on_orca_snapshot([run], "connected")
	resident.route.clear()
	_check(world.district_rest.start(key), "free again")
	child.outcome = "succeeded"
	child.workerState = "completed"
	world.agent_slots.on_orca_snapshot([run], "connected")
	_check(world.district_rest.visit.is_empty(), "terminal releases before departure")
	run.workers.pop_back()
	world.agent_slots.release_orca_slot("orca:river-main-extra")
	for index in range(5):
		run.workers.remove_at(1)
		world.agent_slots.release_orca_slot("orca:river-fill-%d" % index)
	# Automatic selection and two eligible main actors share the same reservation.
	world.agent_slots.on_live_session(_session(sequence))
	var other := _session(1)
	other.key = "codex:district-other"
	other.sessionId = "river-other"
	world.agent_slots.on_live_session(other)
	for index in [0, world.live_sessions[other.key]]:
		world.controllers[index].clear_assignment()
		world.controllers[index].agent_activity = "idle"
		world.agents[index].clear_reaction()
	_check(world.district_rest.eligible(other.key), "second main eligible")
	world.district_rest.cooldown = 0.0
	world.district_rest._process(0.0)
	_check(world.district_rest.owns("codex:district") and not world.district_rest.start(other.key), "automatic exclusive selection across actors")
	world.district_rest.cancel()
	var parent_key := "orca:river-parent"
	_check(not world.district_rest.eligible(parent_key), "unknown Orca main remains ineligible")
	run.workers[0].activity = "idle"
	world.agent_slots.on_orca_snapshot([run], "connected")
	var parent_index: int = world.orca_slots[parent_key]
	world.controllers[parent_index].clear_assignment()
	world.controllers[parent_index].agent_activity = "idle"
	world.agents[parent_index].clear_reaction()
	_check(world.district_rest.start(parent_key), "explicit Orca activity Idle can visit")
	run.workers[0].activity = "unknown"
	world.agent_slots.on_orca_snapshot([run], "connected")
	_check(world.district_rest.visit.is_empty(), "unknown Orca update releases immediately")
	# Eight-direction input still uses the existing actor animation and normalized speed.
	world.controllers[0].clear_assignment()
	actor.controlled = true
	for direction in actor.DIRECTIONS:
		var angle: float = actor.DIRECTIONS.find(direction) * PI / 4.0
		var input := Vector2(cos(angle), sin(angle)).snapped(Vector2(0.001, 0.001))
		for axis in ["move_left", "move_right", "move_up", "move_down"]:
			Input.action_release(axis)
		if input.x < -0.001: Input.action_press("move_left", -input.x)
		if input.x > 0.001: Input.action_press("move_right", input.x)
		if input.y < -0.001: Input.action_press("move_up", -input.y)
		if input.y > 0.001: Input.action_press("move_down", input.y)
		for frame in range(8): await physics_frame
		_check(actor.facing == direction and actor.sprite.animation == StringName("walk_" + direction) and actor.velocity.length() <= actor.move_speed + 1, "eight direction " + direction)
	for axis in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(axis)
	actor.controlled = false
	world.map_switcher.set_map_comparison(false)
	# Task73 home owners retain reachable space until their real exit/return finishes.
	for frame in range(3600):
		if not world.pending_existing_map:
			break
		await physics_frame
		# A confirmed success first collects its reward, then walks out (docs/D4_ACTIVITY_MAPPING.md).
		world.resident_manager.tick_resident_completion(1.0 / 60.0)
		world._process(0.0)
	_check(not world.expanded_map and world.world_size == world.WORLD_SIZE and world.camera.limit_right == 2048, "switch back bounds/camera")
	_check(world.paths.size() == world.LAYOUT.links.size() and world.ground.get_used_cells().size() == 2304 and not world.ZONES.has("outer_living"), "switch back graph/tiles/zone")
	for frame in range(8): await physics_frame
	var removed_path := NavigationServer2D.map_get_path(nav_map, world.ZONES.east_trail, Vector2(2070, 1040), true)
	_check(removed_path.is_empty() or removed_path[-1].x < 2048, "shrunken navigation excludes district")
	world.map_switcher.set_map_comparison(true)
	for frame in range(8): await physics_frame
	# Switching during travel returns continuously before removing reachable space.
	world.agent_slots.on_live_session(_session(sequence + 20))
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	actor.clear_reaction()
	_check(world.district_rest.start("codex:district"), "switch trip starts")
	for frame in range(3600):
		await physics_frame
		if actor.position.x > world.WORLD_SIZE.x: break
	_check(actor.position.x > world.WORLD_SIZE.x, "switch trip reached expanded area: pos=%s visit=%s route=%s" % [actor.position, world.district_rest.visit, actor.route])
	world.map_switcher.set_map_comparison(false)
	_check(world.pending_existing_map and world.expanded_map and world.district_rest.visit.phase == "return", "switch waits for real return")
	for frame in range(3600):
		var before: Vector2 = actor.position
		await physics_frame
		_check(actor.position.distance_to(before) < 4, "switch return continuous")
		if world.district_rest.visit.is_empty(): break
	_check(world.district_rest.visit.is_empty() and actor.position.x < 2048, "switch walked home")
	world._process(0.0)
	_check(not world.expanded_map and not world.pending_existing_map, "queued switch completes")
	_check(world.district_rest.rest_point.reserved_by == -1 and world.registry.records["codex:district"].taskProgress == progress, "switch releases without progress")
	world.map_switcher.set_map_comparison(true)
	mode.select(1)
	mode.item_selected.emit(1)
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	actor.clear_reaction()
	world.registry.upsert_mock(0, "idle")
	_check(world.district_rest.start(world.actor_keys[0]), "explicit Mock Idle can reserve")
	world.cast.assign_agent_state(0, "coding")
	_check(world.district_rest.visit.is_empty() and world.district_rest.rest_point.reserved_by == -1, "Mock work releases")
	if gui:
		world.village_view_mode = false
		world.control_panel.update_village_panels()
		world.monitor_panel.hide()
		world.control_panel.controls_host.show()
		for frame in range(3): await process_frame
		world.control_panel.controls_host.ensure_control_visible(world.map_comparison)
		for frame in range(3): await process_frame
		_check(world.map_comparison.is_visible_in_tree() and world.control_panel.controls_host.get_global_rect().intersects(world.map_comparison.get_global_rect()), "actual GUI selector visible")
		await _capture("selector", actor)
	print("DISTRICT PASS: ", checks, " checks; real Chii/resident round trips, shared RestSpot, rest animation, bounds/camera/minimap/loop/switch, no progress, snapshot/interruption/reconnect; GUI=", gui, "; Fixture only, Live NOT_TESTED")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
	quit(1 if failed else 0)


func _overview(label: String) -> void:
	world.status_label.text = "Task71 개발 비교: %s · %d×%d · 최종 크기 미확정" % [label, world.world_size.x, world.world_size.y]
	world.camera.position = Vector2(world.world_size) / 2.0
	world.camera.zoom = Vector2.ONE * minf(900.0 / world.world_size.x, 600.0 / world.world_size.y)
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	if not gui: return
	await process_frame
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "full map actual GUI dimensions")
	_check(image.save_png(ProjectSettings.globalize_path("res://../docs/images/captures/world/map/task71-" + label + "-full-map.png")) == OK, "full map GUI capture")
