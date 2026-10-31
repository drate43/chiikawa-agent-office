extends SceneTree

const LiveBridge = preload("res://scripts/live_agent_bridge.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var path := OS.get_environment("CHIIKAWA_BRIDGE_TOKEN_PATH")
	if path.is_empty() or not path.is_absolute_path() or LiveBridge.token_file_path() != path:
		push_error("BRIDGE TOKEN PATH FAIL: absolute configured path was not selected")
		quit(1)
		return
	OS.set_environment("CHIIKAWA_BRIDGE_TOKEN_PATH", "")
	var default_path: String = LiveBridge.token_file_path()
	OS.set_environment("CHIIKAWA_BRIDGE_TOKEN_PATH", path)
	if default_path != "res://.agent_bridge_token":
		push_error("BRIDGE TOKEN PATH FAIL: project token fallback changed")
		quit(1)
		return
	var bridge := LiveBridge.new()
	root.add_child(bridge)
	for attempt in range(30):
		if bridge.was_open:
			break
		await create_timer(0.1).timeout
	if not bridge.was_open:
		push_error("BRIDGE TOKEN PATH FAIL: could not authenticate with configured token file")
		quit(1)
		return
	print("BRIDGE TOKEN PATH PASS: exported-style absolute token path authenticated")
	quit(0)
