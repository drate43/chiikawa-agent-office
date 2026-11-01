extends "res://tests/test_expandable_district.gd"

var ledger := "/tmp/chiikawa-task80-" + OS.get_environment("TASK80_FIXTURE_ID") if not OS.get_environment("TASK80_FIXTURE_ID").is_empty() else "/tmp/chiikawa-task80-%d" % OS.get_process_id()
const RESTORATION := preload("res://scripts/community_restoration.gd")


func _capture(label: String, actor) -> void:
	if not gui:
		return
	world.status_label.hide()
	world.camera.position = actor.position + Vector2(0, -15)
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	await process_frame
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "isolated actual 900x600 GUI")
	_check(image.save_png(ProjectSettings.globalize_path("res://../docs/images/captures/world/community/task80-" + label + ".png")) == OK, "capture " + label)


func _worker(id: String, outcome: String = "in_progress", state: String = "ready") -> Dictionary:
	return {"dispatchId": id, "outcome": outcome, "workerState": state, "activity": "unknown"}


func _snapshot(worker: Dictionary) -> void:
	world.agent_slots.on_orca_snapshot([{"id": "task80-fixture", "workers": [worker]}], "connected")


func _run() -> void:
	gui = DisplayServer.get_name() != "headless"
	root.size = Vector2i(900, 600)
	if gui:
		DisplayServer.window_set_size(root.size)
		DisplayServer.window_set_title("Task80 FIXTURE · Live NOT_TESTED · 900x600")
	if OS.get_cmdline_user_args().has("--stage=restore"):
		var restored = RESTORATION.new()
		restored.configure(ledger, true)
		_check(restored.is_open() and restored.credited == ["success-a", "success-b"], "fresh process restores exactly two distinct fixture successes")
		var live = RESTORATION.new()
		live.configure(ledger, false)
		_check(not live.is_open() and not FileAccess.file_exists(live.save_path), "fixture never written as Live")
		var restored_main: Node = load("res://scenes/main.tscn").instantiate()
		world = restored_main.get_node("World")
		world.restoration_fixture_mode = true
		world.restoration_save_path = ledger
		world.map_settings_path = "user://task80_restore_map_%d.cfg" % OS.get_process_id()
		root.add_child(restored_main)
		world.live_bridge.set_process(false)
		_check(world.restoration.is_open() and not world.district_rest.visible, "fresh world keeps progress hidden on default map")
		world.map_switcher.set_map_comparison(true)
		_check(world.district_rest.visible and world.district_rest.rest_point.visible, "fresh world reopens saved site on expanded map")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(restored.save_path))
		print("RESTORATION RESTORE PASS: fresh-process fixture persistence; Live ledger absent")
		quit(0)
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ledger + ".fixture.cfg"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ledger + ".fixture.json"))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.restoration_fixture_mode = true
	world.restoration_save_path = ledger
	world.map_settings_path = "user://task80_map_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	for frame in range(8): await physics_frame
	world.set_process(false)
	world.district_rest.set_process(true)
	world.district_rest.cooldown = 99999.0
	world.riverside.cooldown = 99999.0
	world.day_night.set_phase(0.5)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	if gui:
		var layer := CanvasLayer.new()
		layer.layer = 100
		root.add_child(layer)
		var label := Label.new()
		label.position = Vector2(12, 12)
		label.text = "Task80 FIXTURE · Live NOT_TESTED\n가상 마을 복원 · 실제 생산성 지표 아님"
		label.add_theme_color_override("font_shadow_color", Color.BLACK)
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		layer.add_child(label)
	_check(not world.expanded_map and not world.district_rest.visible, "default map hides site")
	world.map_switcher.set_map_comparison(true)
	world.camera.zoom = Vector2.ONE
	world.agent_slots.on_live_session(_session(1))
	var actor = world.agents[0]
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	actor.clear_reaction()
	actor.controlled = false
	actor.position = world.ZONES.rest + Vector2(-100, 20) # Initial placement only.
	_check(not world.district_rest.start("codex:district") and world.district_rest.rest_point.reserved_by == -1 and not world.district_rest.rest_point.visible, "closed site denies all reservations")
	await _capture("under-repair", world.district_rest.rest_point)
	_snapshot(_worker("historical", "succeeded", "completed"))
	world.agent_slots.on_orca_history({"entries": [
		{"entityType": "worker", "runId": "past-run", "dispatchId": "history-only-a", "outcome": "succeeded", "lifecycle": "completed", "eventType": "worker_completed"},
		{"entityType": "worker", "runId": "past-run", "dispatchId": "history-only-b", "outcome": "succeeded", "lifecycle": "completed", "eventType": "worker_completed"}]})
	_check(world.monitor_panel.history.orca_history.entries.size() == 2 and world.restoration.credited.is_empty(), "real history payload remains display-only")
	for outcome in ["failed", "cancelled", "stopped", "abandoned", "unknown"]:
		_snapshot(_worker("excluded-" + outcome, outcome, outcome))
		_snapshot(_worker("excluded-" + outcome, "succeeded", "completed"))
	_check(world.restoration.credited.is_empty(), "first terminal, history, failure/cancel/unknown cannot credit")
	for outcome in ["failed", "cancelled", "stopped", "abandoned"]:
		var excluded := _worker("armed-" + outcome)
		_snapshot(excluded)
		excluded.outcome = outcome
		_snapshot(excluded)
		excluded.outcome = "succeeded"
		_snapshot(excluded)
	_check(world.restoration.credited.is_empty(), "previously active failed/cancelled dispatches cannot later replay as success")
	var a := _worker("success-a")
	_snapshot(a)
	a.workerState = "succeeded"
	_snapshot(a)
	_check(world.restoration.credited.is_empty(), "workerState succeeded alone cannot credit or change wage contract")
	a.outcome = "succeeded"
	_snapshot(a)
	_check(world.restoration.credited == ["success-a"] and not world.restoration.is_open(), "first newly observed confirmed success contributes exactly once")
	for repeat in range(5): _snapshot(a)
	_check(world.restoration.credited.size() == 1, "duplicate snapshots deduplicated")
	var reloaded = RESTORATION.new()
	reloaded.configure(ledger, true)
	_check(reloaded.credited == ["success-a"], "partial progress saved and reloaded")
	reloaded.observe(a)
	_check(reloaded.credited.size() == 1, "saved success replay cannot credit")
	_check(not world.district_rest.start("codex:district"), "one contribution remains closed")
	await _capture("progress", world.district_rest.rest_point)
	world.map_switcher.set_map_comparison(false)
	_check(not world.district_rest.visible and world.restoration.credited.size() == 1, "base map hides site but preserves partial progress")
	world.map_switcher.set_map_comparison(true)
	world.camera.zoom = Vector2.ONE
	var gap := _worker("gap")
	_snapshot(gap)
	world.agent_slots.on_orca_snapshot([], "disconnected")
	gap.outcome = "succeeded"
	_snapshot(gap)
	_check(world.restoration.credited.size() == 1, "reconnect terminal replay fails closed")
	var missing := _worker("missing")
	_snapshot(missing)
	world.agent_slots.on_orca_snapshot([], "connected")
	missing.outcome = "succeeded"
	_snapshot(missing)
	_check(world.restoration.credited.size() == 1, "disappeared dispatch cannot credit from later terminal replay")
	# Real bridge signals cannot enter the explicitly selected fixture ledger.
	world.live_bridge.orca_snapshot_received.emit([{"id": "source-test", "workers": [_worker("other-source")]}], "connected")
	_snapshot(_worker("other-source", "succeeded", "completed"))
	_check(world.restoration.credited.size() == 1, "live/fixture source mixing cannot arm a contribution")
	var b := _worker("success-b")
	_snapshot(b)
	b.outcome = "succeeded"
	_snapshot(b)
	_check(world.restoration.is_open() and world.restoration.credited == ["success-a", "success-b"] and world.district_rest.rest_point.visible, "second distinct success opens existing RestSpot")
	_check(not FileAccess.file_exists(ledger + ".live.cfg") and not FileAccess.file_exists(ledger + ".live.json"), "fixture never saves Live progress")
	await _capture("open", world.district_rest.rest_point)
	world.agent_slots.on_live_session(_session(2))
	world.controllers[0].clear_assignment()
	world.controllers[0].agent_activity = "idle"
	actor.clear_reaction()
	var progress: Dictionary = world.registry.records["codex:district"].taskProgress.duplicate(true)
	await _trip("codex:district", actor, "main")
	world.district_rest.cooldown = 99999.0
	# Existing child relationship, entrance and reservation; no inferred provider mapping.
	var run := {"id": "rest-resident", "workers": [_worker("rest-parent"), _worker("rest-child")]}
	run.workers[1].parentDispatchId = "rest-parent"
	world.agent_slots.on_orca_snapshot([run], "connected")
	var resident = world.resident_manager.orca_residents["orca:rest-child"]
	for frame in range(1800):
		await physics_frame
		if resident.passage_phase.is_empty(): break
	_check(resident.passage_phase.is_empty(), "temporary resident naturally entered")
	await _trip("orca:rest-child", resident, "resident")
	_check(world.registry.records["codex:district"].taskProgress == progress and world.registry.records["orca:rest-child"].currentActivity == "unknown", "restoration/rest does not mutate observed work progress/activity")
	world.district_rest.cooldown = 99999.0
	world.map_switcher.set_map_comparison(false)
	for frame in range(3600):
		if not world.pending_existing_map: break
		await physics_frame
		world._process(0.0)
	_check(not world.expanded_map and not world.district_rest.visible and world.restoration.is_open(), "map switch retains open progress and releases reservation")
	world.map_switcher.set_map_comparison(true)
	_check(world.district_rest.visible and world.restoration.is_open() and world.district_rest.rest_point.reserved_by == -1, "return to expanded map preserves open site")
	print("RESTORATION PASS: ", checks, " checks; 2 distinct confirmed successes, exclusions, persistence, source isolation, maps, natural Chiikawa/resident rest reservations; GUI=", gui, "; FIXTURE ONLY; Live NOT_TESTED")
	quit(0)
