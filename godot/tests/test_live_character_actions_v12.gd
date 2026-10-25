extends SceneTree

const ACTIVITIES := ["debugging", "planning", "testing"]
const ACTIONS := ["hunting", "studying", "exam"]
const OBJECTS := ["TrainingMonster", "StudyBook", "ExamDesk"]

var keys: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	await create_timer(0.6).timeout
	if not world.live_bridge.was_open:
		_fail("Bridge not connected")
		return
	for index in range(3):
		var key := "codex:character-v12-%d-%d" % [index, Time.get_ticks_usec()]
		keys.append(key)
		await _send(key, index, "tool_started")
	await create_timer(0.35).timeout
	for index in range(3):
		if not world.live_sessions.has(keys[index]):
			_fail("Missing Live session " + keys[index])
			return
		var actor_index: int = world.live_sessions[keys[index]]
		var controller = world.controllers[actor_index]
		if controller.action_point == null or controller.action_point.kind != OBJECTS[index] or controller.agent_activity != ACTIVITIES[index]:
			_fail("Wrong activity or object for " + ACTIVITIES[index])
			return
		var actor = world.agents[actor_index]
		actor.global_position = controller.action_point.action_position
		actor._arrive()
	await create_timer(0.35).timeout
	for index in range(3):
		var actor_index: int = world.live_sessions[keys[index]]
		var controller = world.controllers[actor_index]
		if controller.current_action_type != ACTIONS[index] or not world.agents[actor_index].action_motion.is_playing():
			_fail("Live behavior was not animated: " + ACTIVITIES[index])
			return
	for index in range(3):
		await _send(keys[index], index, "session_end")
	keys.clear()
	print("LIVE CHARACTER V1.2 PASS: three bridge sessions routed to hunting, studying and exam motions")
	quit(0)


func _send(key: String, index: int, kind: String) -> void:
	var request := HTTPRequest.new()
	root.add_child(request)
	var token := FileAccess.get_file_as_string("res://.agent_bridge_token").strip_edges()
	var event := {"provider": "codex", "sessionId": key.trim_prefix("codex:"), "kind": kind,
		"tool": "commandExecution" if index != 1 else "plan",
		"commandKind": "debug" if index == 0 else "test" if index == 2 else "other"}
	if index == 1 and kind == "tool_started":
		event.kind = "plan"
	request.request("http://127.0.0.1:8765/event", ["Authorization: Bearer " + token, "Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(event))
	await request.request_completed
	request.queue_free()


func _fail(message: String) -> void:
	push_error("LIVE CHARACTER V1.2 FAIL: " + message)
	for index in range(keys.size()):
		await _send(keys[index], index, "session_end")
	quit(1)
