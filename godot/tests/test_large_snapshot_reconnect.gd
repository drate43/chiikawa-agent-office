extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var expected_run_id := OS.get_environment("CHIIKAWA_EXPECTED_ORCA_RUN_ID")
	if expected_run_id.is_empty() or DisplayServer.get_name() == "headless":
		_fail("A current Orca run ID and Godot GUI are required")
		return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world: Node = main.get_node("World")
	var bridge: Node = world.live_bridge
	if bridge.socket.inbound_buffer_size != 128 * 1024:
		_fail("Initial WebSocket inbound buffer was not configured")
		return
	for attempt in range(50):
		if bridge.was_open and _has_run(world.orca_runs, expected_run_id):
			break
		await create_timer(0.1).timeout
	if not bridge.was_open or not _has_run(world.orca_runs, expected_run_id) or world.bridge_status_label.text != "브리지 연결됨":
		_fail("GUI did not receive the current Orca run from Bridge")
		return
	var snapshots_received := [0]
	bridge.orca_snapshot_received.connect(func(_runs: Array, _connection: String) -> void: snapshots_received[0] += 1)
	bridge.socket.close()
	for attempt in range(70):
		if bridge.was_open and snapshots_received[0] > 0:
			break
		await create_timer(0.1).timeout
	if not bridge.was_open or snapshots_received[0] == 0 or bridge.socket.inbound_buffer_size != 128 * 1024:
		_fail("Reconnected WebSocket did not receive a snapshot with the configured buffer")
		return
	if not _has_run(world.orca_runs, expected_run_id) or world.bridge_status_label.text != "브리지 연결됨":
		_fail("GUI did not restore the current Orca run after reconnect")
		return
	print("LARGE SNAPSHOT RECONNECT PASS: GUI=%s run=%s buffer=%d reconnect_snapshots=%d" % [DisplayServer.get_name(), expected_run_id, bridge.socket.inbound_buffer_size, snapshots_received[0]])
	quit(0)


func _has_run(runs: Array, run_id: String) -> bool:
	for run in runs:
		if typeof(run) == TYPE_DICTIONARY and run.get("id") == run_id:
			return true
	return false


func _fail(message: String) -> void:
	push_error("LARGE SNAPSHOT RECONNECT FAIL: " + message)
	quit(1)
