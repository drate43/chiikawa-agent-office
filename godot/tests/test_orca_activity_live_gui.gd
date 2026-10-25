extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var run_id := OS.get_environment("CHIIKAWA_ORCA_TEST_RUN")
	if run_id.is_empty():
		_fail("CHIIKAWA_ORCA_TEST_RUN is required")
		return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	root.size = Vector2i(1280, 720)
	var world = main.get_node("World")
	var deadline := Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.25).timeout
		for run in world.orca_runs:
			if String(run.get("id", "")) != run_id:
				continue
			for worker in run.get("workers", []):
				if worker.get("outcome") != "in_progress" or worker.get("activity", "unknown") == "unknown":
					continue
				var key := "orca:" + String(worker.get("dispatchId", ""))
				if not world.orca_slots.has(key):
					continue
				var index: int = world.orca_slots[key]
				var activity := String(worker.get("activity"))
				if world.registry.records[key].currentActivity != activity or world.controllers[index].agent_activity != activity:
					_fail("Confirmed Orca activity did not reach the character behavior")
					return
				world.input_router.select_agent(index)
				world.monitor_panel.show_agent(key)
				if world.monitor_panel.detail_view.detail.text.find("확인된 활동: " + activity) == -1:
					_fail("Confirmed Orca activity is missing from Worker detail")
					return
				world.camera.global_position = world.agents[index].global_position
				await process_frame
				await process_frame
				RenderingServer.force_draw()
				var capture := "/private/tmp/chiikawa-orca-activity-live.png"
				if root.get_texture().get_image().save_png(capture) != OK:
					_fail("Live activity GUI capture failed")
					return
				print("ORCA ACTIVITY LIVE PASS: %s activity=%s character=%s capture=%s" % [key, activity, world.agents[index].behavior_profile.character_id, capture])
				quit(0)
				return
	_fail("No confirmed active Orca Worker activity appeared before timeout")


func _fail(message: String) -> void:
	push_error("ORCA ACTIVITY LIVE FAIL: " + message)
	quit(1)
