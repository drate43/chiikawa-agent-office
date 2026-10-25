extends SceneTree

const EXPECTED := ["grass_pull_N", "cheerful_grass_pull_S", "energetic_grass_pull_N"]
const IDS := ["chiikawa", "hachiware", "usagi"]

var keys: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	await create_timer(0.6).timeout
	var bridge: Node = null
	for child in world.get_children():
		if child.get_script() == load("res://scripts/live_agent_bridge.gd"):
			bridge = child
			break
	if bridge == null or not bridge.was_open:
		_fail("Bridge not connected")
		return
	for index in range(3):
		var key := "codex:character-action-%d-%d" % [index, Time.get_ticks_usec()]
		keys.append(key)
		await _send(key, "tool_started")
	await create_timer(0.35).timeout
	for index in range(3):
		var key := keys[index]
		if not world.live_sessions.has(key):
			_fail("Live character session missing: " + key)
			return
		var actor_index: int = world.live_sessions[key]
		var actor = world.agents[actor_index]
		var controller = world.controllers[actor_index]
		if actor.behavior_profile.character_id != IDS[index] or controller.action_point == null or controller.action_point.kind != "Weed":
			_fail("Wrong Live character or action point: " + key)
			return
		actor.route_index = maxi(0, actor.route.size() - 1)
		actor.global_position = controller.action_point.action_position
	await physics_frame
	await create_timer(0.38).timeout
	for index in range(3):
		var actor_index: int = world.live_sessions[keys[index]]
		var actor = world.agents[actor_index]
		if actor.get_node("Sprite").animation != EXPECTED[index] or world.controllers[actor_index].current_action_type != "grass_pull":
			_fail("Live Coding did not play the character-specific action: " + IDS[index])
			return
	for key in keys:
		await _send(key, "session_end")
	keys.clear()
	print("LIVE CHARACTER ACTIONS PASS: three Codex sessions routed to three distinct Coding animations")
	quit(0)


func _send(key: String, kind: String) -> void:
	var request := HTTPRequest.new()
	root.add_child(request)
	var token := FileAccess.get_file_as_string("res://.agent_bridge_token").strip_edges()
	var body := JSON.stringify({"provider": "codex", "sessionId": key.trim_prefix("codex:"), "kind": kind, "tool": "Edit"})
	request.request("http://127.0.0.1:8765/event", ["Authorization: Bearer " + token, "Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	await request.request_completed
	request.queue_free()


func _fail(message: String) -> void:
	push_error("LIVE CHARACTER ACTIONS FAIL: " + message)
	call_deferred("_cleanup")


func _cleanup() -> void:
	for key in keys:
		await _send(key, "session_end")
	quit(1)
