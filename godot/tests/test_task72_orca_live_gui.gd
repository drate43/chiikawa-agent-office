extends SceneTree

const SETTINGS := "user://task72_live_probe.cfg"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var task_id := OS.get_environment("CHIIKAWA_ORCA_TEST_TASK")
	if task_id.is_empty() or DisplayServer.get_name() == "headless":
		_fail("Actual Orca task and GUI are required")
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	DisplayServer.window_set_title("Task72 · actual Orca Live · expanded map")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = SETTINGS
	root.add_child(main)
	await create_timer(1.0).timeout
	if not world.live_bridge.was_open or world.live_mode != 0:
		_fail("Isolated Live Bridge did not connect")
		return
	world.map_comparison.select(1)
	world.map_comparison.item_selected.emit(1)
	if not world.expanded_map or world.world_size != Vector2i(2304, 1280) or world.camera.limit_right != 2560:
		_fail("Actual Live map selector did not apply expanded candidate")
		return
	var key := ""
	var deadline := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < deadline and key.is_empty():
		await create_timer(0.25).timeout
		for run in world.orca_runs:
			for worker in run.get("workers", []):
				if worker.get("taskId") == task_id and worker.get("outcome") == "in_progress":
					var candidate := "orca:" + String(worker.get("dispatchId", ""))
					if world.orca_slots.has(candidate):
						key = candidate
						break
	if key.is_empty():
		_fail("Actual Orca Worker was not assigned to a character")
		return
	var index: int = world.orca_slots[key]
	var record: Dictionary = world.registry.records[key]
	if record.get("orcaTaskId") != task_id or record.get("runId", "") == "" or world.agents.size() != 3:
		_fail("Worker, Task and Run did not match the existing character slot")
		return
	world.input_router.select_agent(index)
	world.monitor_panel.show_agent(key)
	var detail: String = world.monitor_panel.detail_view.detail.text
	if not detail.contains(task_id) or not detail.contains(String(record.get("dispatchId", ""))):
		_fail("Selected character detail did not link to the actual Worker")
		return
	world.camera.global_position = world.agents[index].global_position
	await create_timer(0.5).timeout
	RenderingServer.force_draw()
	var capture := ProjectSettings.globalize_path("res://../docs/images/captures/agents/live/task72-orca-live-worker.png")
	if root.get_texture().get_image().save_png(capture) != OK:
		_fail("Actual Live GUI capture failed")
		return
	print("TASK72 ORCA LIVE START PASS: ", key, " activity=", record.get("currentActivity"), " map=", world.world_size, " capture=", capture)
	deadline = Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < deadline and world.registry.status(key) != "completed":
		await create_timer(0.25).timeout
	if world.registry.status(key) != "completed" or world.registry.records[key].get("orcaOutcome") != "succeeded":
		_fail("Confirmed Worker outcome was not reflected")
		return
	print("TASK72 ORCA LIVE COMPLETE PASS: ", key)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	quit(0)


func _fail(message: String) -> void:
	push_error("TASK72 ORCA LIVE FAIL: " + message)
	quit(1)
