extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	root.size = Vector2i(900, 600)
	var world: Node = main.get_node("World")
	var endpoint: String = load("res://scripts/live_agent_bridge.gd").bridge_endpoint()
	if world.bridge_status_label.text != "브리지 연결 중: %s" % endpoint:
		_fail("Bridge connecting address did not match " + endpoint)
		return
	for attempt in range(40):
		if world.bridge_status_label.text == "브리지 연결됨":
			break
		await create_timer(0.1).timeout
	if world.bridge_status_label.text != "브리지 연결됨":
		_fail("Authenticated Bridge connection was not displayed")
		return
	var status_before_disconnect: String = world.status_label.text
	if not _capture("connected"):
		return
	world.live_bridge.socket.close()
	for attempt in range(40):
		if world.bridge_status_label.text.begins_with("연결 실패"):
			break
		await create_timer(0.1).timeout
	if world.bridge_status_label.text != "연결 실패: 로컬 브리지 %s" % endpoint:
		_fail("Bridge disconnect address did not match " + endpoint)
		return
	if not _capture("disconnected"):
		return
	for attempt in range(60):
		if world.bridge_status_label.text == "브리지 연결됨":
			break
		await create_timer(0.1).timeout
	if world.bridge_status_label.text != "브리지 연결됨":
		_fail("Bridge reconnect was not displayed")
		return
	if world.status_label.text != status_before_disconnect:
		_fail("World status did not recover after Bridge reconnect")
		return
	if not _capture("reconnected"):
		return
	print("CONNECTION DISPLAY PASS: connected, disconnected, reconnected")
	quit(0)


func _capture(state: String) -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	RenderingServer.force_draw()
	var prefix := OS.get_environment("CHIIKAWA_CAPTURE_PREFIX")
	if prefix.is_empty():
		prefix = "/private/tmp/chiikawa-task12"
	if root.get_texture().get_image().save_png("%s-%s.png" % [prefix, state]) != OK:
		_fail("GUI capture failed for " + state)
		return false
	return true


func _fail(message: String) -> void:
	push_error("CONNECTION DISPLAY FAIL: " + message)
	quit(1)
