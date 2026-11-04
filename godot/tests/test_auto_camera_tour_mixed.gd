extends SceneTree


func _initialize() -> void:
	OS.set_environment("CHIIKAWA_BRIDGE_PORT", "18798")
	call_deferred("_run")


func _live(key: String, provider: String) -> Dictionary:
	return {"key": key, "provider": provider, "sessionId": key, "state": "coding", "currentActivity": "coding",
		"lifecycle": "running", "connected": true, "connectionStatus": "connected", "lastEvent": "tool_start", "eventSequence": 1}


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	world.agent_slots.on_live_session(_live("claude:tour_mixed", "claude"))
	world.agent_slots.on_live_session(_live("codex:tour_mixed", "codex"))
	world.agent_slots.on_orca_snapshot([{"id": "mixed", "tasks": [], "workers": [{"dispatchId": "tour_mixed", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]}], "connected")
	var keys: Array[String] = world.camera_director.tour_worker_keys()
	if keys.size() != 3 or not keys.has("claude:tour_mixed") or not keys.has("codex:tour_mixed") or not keys.has("orca:tour_mixed"):
		_fail("The tour did not include all three connected providers: %s" % [keys])
		return
	for index in range(1, keys.size()):
		if world.actor_keys.find(keys[index - 1]) >= world.actor_keys.find(keys[index]):
			_fail("Tour targets are not ordered by visible cast slot")
			return
	world.camera_director.auto_camera_tour = true
	world.camera_director.camera_before_tour = {"position": world.camera.global_position, "zoom": world.camera.zoom, "follow": false}
	world.camera_director.update_auto_camera_tour(0.1)
	if world.camera_director.tour_target_key != keys[0]:
		_fail("The tour did not begin with the first cast slot")
		return
	world.actor_visibility.set_hidden("claude:tour_mixed", true)
	if world.camera_director.tour_worker_keys().has("claude:tour_mixed"):
		_fail("A hidden Claude session remained in the tour")
		return
	world.registry.mark_disconnected("codex:tour_mixed")
	if world.camera_director.tour_worker_keys().has("codex:tour_mixed"):
		_fail("A disconnected Codex session remained in the tour")
		return
	world.agent_slots.on_orca_snapshot([], "disconnected")
	if not world.camera_director.tour_worker_keys().is_empty():
		_fail("A disconnected Orca Worker remained in the tour")
		return
	world.actor_visibility.set_hidden("claude:tour_mixed", false)
	if world.camera_director.tour_worker_keys() != ["claude:tour_mixed"]:
		_fail("Orca disconnect also removed an active Claude session")
		return
	print("AUTO CAMERA TOUR MIXED PASS: Claude, Codex and Orca slots; visibility and connection gates")
	quit(0)


func _fail(message: String) -> void:
	push_error("AUTO CAMERA TOUR MIXED FAIL: " + message)
	quit(1)
