extends SceneTree

# D7: per-agent hide/show changes drawing only (body, label, bubble, dust, minimap dim, tour/group skip).
var world
var workers: Array = []
var failures: Array[String] = []


func _initialize() -> void:
	OS.set_environment("CHIIKAWA_BRIDGE_PORT", "18798")
	call_deferred("_run")


func _snapshot() -> void:
	world.agent_slots.on_orca_snapshot([{"id": "vis_fixture", "tasks": [], "workers": workers}], "connected")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(8):
		await process_frame
	world.set_process(false)
	world.social_director.social_cooldown = 10000.0
	world.mock_demo.scenario_remaining = -1.0
	for index in range(3):
		workers.append({"dispatchId": "vis_%d" % index, "taskId": "task_%d" % index,
			"agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched",
			"outcome": "in_progress", "activity": "unknown"})
	_snapshot()
	var vis = world.actor_visibility
	var panel = world.monitor_panel
	var key := "orca:vis_0"
	var other := "orca:vis_1"
	var slot: int = world.orca_slots[key]
	var other_slot: int = world.orca_slots[other]
	panel.show_agent(key)
	panel.agent_list.grab_focus()
	var slots_before: Dictionary = world.orca_slots.duplicate()
	var records_before: Dictionary = world.registry.records.duplicate(true)
	var overview_before: String = world.overview.overview_signature
	_expect(world.agents[slot].visible and world.agent_badges[slot].is_visible_in_tree(), "Agent should start shown")

	# V on the selected agent.
	await _press(KEY_V)
	_expect(vis.is_hidden(key) and not world.agents[slot].visible, "V did not hide the selected agent")
	_expect(not world.agent_labels[slot].is_visible_in_tree() and not world.agent_badges[slot].is_visible_in_tree() and not world.social_effects[slot].is_visible_in_tree(), "Label or bubble still drawn")
	_expect(world.agents[other_slot].visible, "Hiding one agent hid another")
	_expect(world.agents[slot].is_physics_processing() and world.agents[slot].is_inside_tree(), "Hidden agent stopped simulating")
	world.controllers[slot].request_activity("coding", true)
	_expect(world.controllers[slot].agent_activity == "coding", "Behavior stopped while hidden")
	_expect(world.orca_slots == slots_before and world.registry.records.keys() == records_before.keys(), "Hide changed slots or registry")
	_expect(world.registry.records[key].currentActivity == records_before[key].currentActivity, "Hide changed the registry record")

	# Dust: both actors leave puffs, only the visible one is drawn.
	var dust = world.movement_dust
	dust.puffs.clear()
	for actor in [world.agents[slot], world.agents[other_slot]]:
		dust.record_motion(actor, Vector2.ZERO, Vector2(0, 20), 0.2)
	_expect(dust.puffs.size() == 2 and dust.drawn_puffs().size() == 1 and dust.drawn_puffs()[0].actor.get_ref() == world.agents[other_slot], "Hidden agent's dust is drawn")

	# Minimap: dimmed (separate list), not in the normal list.
	world.agents[slot].global_position = Vector2(500, 500)
	var normal: PackedVector2Array = world.minimap.actor_points()
	var dimmed: PackedVector2Array = world.minimap.actor_points(false, true)
	_expect(dimmed.size() == 1 and dimmed[0] == world.minimap.world_to_map(Vector2(500, 500)) and not normal.has(dimmed[0]), "Minimap dot is not dimmed")

	# Tour and group view skip it.
	world.registry.records[key]["runId"] = "vis_run"
	world.registry.records[other]["runId"] = "vis_run"
	_expect(not world.camera_director.tour_worker_keys().has(key) and world.camera_director.tour_worker_keys().has(other), "Tour did not skip the hidden agent")
	world.camera_director.group_camera_run_id = "vis_run"
	_expect(not world.camera_director.group_camera_indices().has(slot) and world.camera_director.group_camera_indices().has(other_slot), "Group view did not skip the hidden agent")
	world.camera_director.group_camera_run_id = ""

	# Attention notice and overview still show the hidden agent.
	workers[0].requiresAction = true
	workers[0].attentionCategories = ["question"]
	_snapshot()
	await process_frame
	_expect(world.attention_panel.visible and world.attention_rows.get_child_count() == 1 and world.attention_rows.get_child(0).text.find("vis_0") != -1, "Attention notice dropped the hidden agent")
	_expect(vis.is_hidden(key) and world.overview.overview_signature.find("Orca") != -1, "Overview lost the hidden agent")

	# Selecting a hidden agent opens details without moving the camera.
	panel.show_agent(other)
	world.camera.global_position = Vector2(1000, 700)
	world.camera_director.follow_selected = true
	var row: int = panel.live_list.list_keys.find(key)
	panel.agent_list.select(row)
	panel.live_list.on_item_selected(row)
	await process_frame
	_expect(panel.selected_key == key and panel.visible, "Hidden agent details did not open")
	_expect(world.camera.global_position == Vector2(1000, 700) and not world.camera_director.follow_selected, "Selecting a hidden agent moved the camera")
	_expect(panel.agent_list.get_item_icon(row) == panel.live_list.eye_icons[1], "Hidden row has no closed-eye icon")

	# Eye click: only the icon area toggles.
	panel.agent_list.item_clicked.emit(row, Vector2(100, 5), MOUSE_BUTTON_LEFT)
	_expect(vis.is_hidden(key), "Click outside the eye toggled")
	panel.agent_list.item_clicked.emit(row, Vector2(10, 5), MOUSE_BUTTON_LEFT)
	await process_frame
	_expect(not vis.is_hidden(key) and world.agents[slot].visible, "Eye click did not show the agent")
	_expect(panel.agent_list.get_item_icon(panel.live_list.list_keys.find(key)) == panel.live_list.eye_icons[0], "Shown row keeps closed-eye icon")
	_expect(dust.drawn_puffs().size() == 2, "Dust not drawn after showing")

	# No shortcut while a text field has focus.
	panel.filters.live_search.grab_focus()
	await _press(KEY_V)
	_expect(not vis.is_hidden(key), "V toggled while the search field had focus")
	panel.filters.live_search.release_focus()
	panel.agent_list.grab_focus()
	await _press(KEY_V)
	_expect(vis.is_hidden(key), "V did not toggle with the list focused")
	await _press(KEY_F1)
	await _press(KEY_V)
	_expect(vis.is_hidden(key), "V toggled while the help was open")
	await _press(KEY_F1)
	await _press(KEY_V)
	_expect(not vis.is_hidden(key) and world.agents[slot].visible, "V did not show the agent again")

	if failures.is_empty():
		print("ACTOR VISIBILITY TEST PASSED")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _press(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
