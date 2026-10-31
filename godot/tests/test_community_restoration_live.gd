extends SceneTree

# Read-only real Orca observation. Never creates or completes a Worker itself.
var world
var run_id := ""


func _initialize() -> void:
	call_deferred("_run")


func _snapshot(runs: Array, connection: String) -> void:
	var selected := []
	for run in runs:
		if run is Dictionary and run.get("id") == run_id:
			selected.append(run)
	world.agent_slots.on_orca_snapshot(selected, connection, true)


func _capture(phase: String) -> void:
	world.camera.position = world.district_rest.rest_point.position
	world.camera.zoom = Vector2.ONE
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	world.status_label.hide()
	await process_frame
	RenderingServer.force_draw()
	var capture: Image = root.get_texture().get_image()
	assert(capture.get_size() == Vector2i(900, 600))
	assert(DisplayServer.window_get_size() == Vector2i(900, 600))
	assert(capture.save_png(ProjectSettings.globalize_path("res://../docs/images/captures/world/community/task80-live-" + phase + ".png")) == OK)


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--run-id="):
			run_id = argument.trim_prefix("--run-id=")
	if run_id.is_empty() or OS.get_environment("CHIIKAWA_BRIDGE_PORT") in ["", "8765"] or DisplayServer.get_name() == "headless":
		print("RESTORATION LIVE NOT_TESTED: requires --run-id=<actual coordinator run>, isolated CHIIKAWA_BRIDGE_PORT (not 8765), actual 900x600 GUI")
		quit(1)
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	DisplayServer.window_set_title("Task80 actual Orca Live observation · isolated")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.map_settings_path = "user://task80_live_map_%d.cfg" % OS.get_process_id()
	world.restoration_save_path = "user://task80_live_validation_%d" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.orca_snapshot_received.disconnect(world.agent_slots.on_orca_snapshot.bind(true))
	world.live_bridge.orca_snapshot_received.connect(_snapshot)
	world.map_switcher.set_map_comparison(true)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var label := Label.new()
	label.position = Vector2(12, 12)
	label.text = "Task80 actual Orca LIVE · isolated ledger\n가상 마을 복원 · 실제 생산성 지표 아님"
	layer.add_child(label)
	await _capture("under-repair")
	print("RESTORATION LIVE READY: waiting for two distinct newly observed in_progress → succeeded dispatches in ", run_id)
	var count := 0
	var deadline := Time.get_ticks_msec() + 240000
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.1).timeout
		var current: int = world.restoration.credited.size()
		if current != count:
			count = current
			print("RESTORATION LIVE CREDIT: ", world.restoration.credited)
			await _capture("open" if count == 2 else "progress")
		if world.restoration.is_open():
			print("RESTORATION LIVE PASS: two actual distinct succeeded dispatches; ledger=", world.restoration.save_path)
			quit(0)
			return
	push_error("RESTORATION LIVE NOT_TESTED: timed out before observing two real distinct successes; partial count=" + str(count))
	quit(1)
