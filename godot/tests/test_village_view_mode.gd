extends SceneTree

const CAPTURE_DIR := "/private/tmp/chiikawa-village-view-"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(8):
		await process_frame
	world.control_panel.resize_ui()
	world.input_router.select_agent(1)
	var worker := {"dispatchId": "ctx_view", "taskId": "task_view", "agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "unknown"}
	var run := {"id": "run_view", "derivedStatus": "running", "tasks": [{"id": "task_view", "title": "Village view", "status": "in_progress"}], "workers": [worker]}
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.monitor_panel.show_agent("orca:ctx_view")
	if world.monitor_panel.detail_view.detail.text.find("Worker: ctx_view") == -1:
		_fail("Fixture Live Worker did not appear in monitor")
		return
	world.agents[1].move_speed = 0.0
	world.camera.global_position = world.agents[1].global_position
	world.camera.zoom = Vector2.ONE * 1.3
	world.camera_director.follow_selected = true
	world.monitor_panel.follow_button.set_pressed_no_signal(true)
	var selected_key: String = world.monitor_panel.selected_key
	var animation: String = world.controllers[1].current_animation
	var camera_position: Vector2 = world.camera.global_position
	var camera_zoom: Vector2 = world.camera.zoom
	var list: ItemList = world.monitor_panel.agent_list
	var row: int = world.monitor_panel.live_list.list_keys.find(selected_key)
	if row < 0:
		_fail("Selected Worker is missing from Agent Monitoring list")
		return
	await process_frame
	var item_rect: Rect2 = list.get_item_rect(row)
	list.get_v_scroll_bar().value = item_rect.position.y
	var click := InputEventMouseButton.new()
	click.position = list.global_position + item_rect.position + item_rect.size * 0.5 - Vector2(0, list.get_v_scroll_bar().value)
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	click.pressed = false
	root.push_input(click, true)
	await process_frame
	if root.gui_get_focus_owner() != list or list.get_selected_items() != PackedInt32Array([row]) or world.monitor_panel.selected_key != selected_key:
		_fail("Agent Monitoring list click did not retain selection and focus")
		return
	await _press_h()
	if not world.village_view_mode or world.control_panel.controls_host.visible or world.monitor_panel.visible or world.overview_panel.visible:
		_fail("H did not hide all side panels after ItemList selection")
		return
	if world.selected_agent != 1 or world.monitor_panel.selected_key != selected_key or not world.camera_director.follow_selected or world.camera.global_position.distance_to(camera_position) > 0.1 or world.camera.zoom != camera_zoom or world.controllers[1].current_animation != animation:
		_fail("H changed selection, Follow, camera, or animation")
		return
	if not _capture("hidden"):
		return
	await _press_h()
	if world.village_view_mode or not world.monitor_panel.visible or world.control_panel.controls_host.visible or world.monitor_panel.selected_key != selected_key or not world.camera_director.follow_selected:
		_fail("H did not restore the selected Live panel and Follow")
		return
	if not _capture("restored"):
		return
	world.monitor_panel.view_mode.select(1)
	world.monitor_panel.refresh()
	world.agent_slots.on_orca_history({"entries": [{"entityType": "worker", "runId": "run_view", "taskId": "task_view", "dispatchId": "ctx_view", "agent": "codex", "eventType": "state_changed", "lifecycle": "completed", "workerState": "succeeded", "outcome": "succeeded", "receivedAt": "2026-10-24T01:00:00Z", "source": "orca"}], "pollingGaps": []})
	var history_index: int = world.monitor_panel.history.selected_history_index
	var history_detail: String = world.monitor_panel.history.history_detail.text
	await _press_h()
	await _press_h()
	if world.monitor_panel.view_mode.selected != 1 or world.monitor_panel.history.selected_history_index != history_index or world.monitor_panel.history.history_detail.text != history_detail:
		_fail("H lost History tab or event selection")
		return
	world.monitor_panel.view_mode.select(0)
	world.monitor_panel.refresh()
	if world.monitor_panel.selected_key != selected_key:
		_fail("History switch lost Live selection")
		return
	world.mock_demo.start_mock_village_demo()
	if world.mock_demo.mock_demo_phase.is_empty() or world.monitor_panel.visible or world.control_panel.controls_host.visible:
		_fail("Mock demo did not hide an open monitor")
		return
	await _press_h()
	world.mock_demo.stop_mock_village_demo()
	if not world.village_view_mode or world.monitor_panel.visible or world.control_panel.controls_host.visible:
		_fail("Stopping Mock demo overrode manual village view")
		return
	await _press_h()
	if not world.monitor_panel.visible or world.monitor_panel.selected_key != selected_key:
		_fail("Mock stop and H did not restore Live selection")
		return
	world.mock_demo.start_mock_village_demo()
	await _press_h()
	if world.monitor_panel.visible or world.control_panel.controls_host.visible:
		_fail("H exposed panels during Mock demo")
		return
	await _press_h()
	world.mock_demo.stop_mock_village_demo()
	if not world.monitor_panel.visible or world.control_panel.controls_host.visible:
		_fail("Mock stop did not restore pre-demo monitor")
		return
	world.monitor_panel.view_mode.grab_focus()
	await _press_h()
	if world.village_view_mode or not world.monitor_panel.visible:
		_fail("H ran while a UI control owned focus")
		return
	world.monitor_panel.view_mode.release_focus()
	await _press_h()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_MIDDLE
	press.pressed = true
	press.position = Vector2(440, 450)
	root.push_input(press, true)
	var motion := InputEventMouseMotion.new()
	motion.position = press.position + Vector2(40, 0)
	motion.relative = Vector2(40, 0)
	root.push_input(motion, true)
	press.pressed = false
	root.push_input(press, true)
	await process_frame
	if world.camera_director.follow_selected or world.camera.global_position.distance_to(camera_position) < 1.0 or world.camera.zoom != camera_zoom:
		_fail("Village view blocked camera drag or changed zoom")
		return
	await _press_h()
	if world.camera_director.follow_selected or world.camera.zoom != camera_zoom:
		_fail("Restoring panels reset camera controls")
		return
	print("VILLAGE VIEW PASS: H hide/restore, selection, History, camera/Follow/drag/zoom, Mock interplay, focus")
	quit(0)


func _press_h() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_H
	key.pressed = true
	root.push_input(key, true)
	await process_frame


func _capture(name: String) -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	RenderingServer.force_draw()
	var path := CAPTURE_DIR + name + "-900x600.png"
	if root.get_texture().get_image().save_png(path) != OK:
		_fail("GUI screenshot failed: " + path)
		return false
	print("VILLAGE VIEW screenshot: " + path)
	return true


func _fail(message: String) -> void:
	push_error("VILLAGE VIEW FAIL: " + message)
	quit(1)
