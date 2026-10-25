extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	for _frame in range(5):
		await physics_frame
	var panel = world.monitor_panel
	panel.show()
	panel.view_mode.select(1)
	panel.refresh()
	if panel.history.history_detail.text != "확인된 Orca 이력이 없습니다." or not panel.history.previous_button.disabled or not panel.history.next_button.disabled:
		_fail("Empty History state is missing")
		return
	var before_records: Dictionary = world.registry.records.duplicate(true)
	var before_keys: Array = world.actor_keys.duplicate()
	var before_states := []
	for controller in world.controllers:
		before_states.append(controller.agent_activity)
	var entries := [
		_event("ctx_a", "first_observed", "running", "ready", "in_progress", "2026-10-24T01:00:00Z"),
		_event("ctx_b", "first_observed", "unknown", null, null, "2026-10-24T01:00:01Z"),
		_event("ctx_a", "state_changed", "completed", "succeeded", "succeeded", "2026-10-24T01:00:02Z")]
	world.agent_slots.on_orca_history({"entries": entries, "pollingGaps": [{"startedAt": "2026-10-24T01:00:03Z", "endedAt": null}]})
	if panel.history.history_list.item_count != 3 or panel.history.history_indices != [0, 1, 2] or panel.history.history_detail.text.find("Worker: ctx_a") == -1:
		_fail("Chronological History list or first selection is wrong")
		return
	panel.history.next_button.pressed.emit()
	if panel.history.selected_history_index != 1 or panel.history.history_detail.text.find("Worker: ctx_b") == -1 or panel.history.history_detail.text.find("수명 상태: unknown") == -1 or panel.history.history_detail.text.find("결과: 정보 없음") == -1:
		_fail("Unknown Worker replay inferred a state or selected the wrong Worker")
		return
	panel.history.next_button.pressed.emit()
	if panel.history.selected_history_index != 2 or panel.history.history_detail.text.find("결과: succeeded") == -1 or not panel.history.next_button.disabled:
		_fail("Last confirmed outcome or next navigation is wrong")
		return
	panel.history.previous_button.pressed.emit()
	if panel.history.selected_history_index != 1:
		_fail("Previous navigation skipped a chronological event")
		return
	panel.history.history_worker_filter.select(1)
	panel.history.history_worker_filter.item_selected.emit(1)
	if panel.history.history_list.item_count != 2 or panel.history.history_indices != [0, 2]:
		_fail("Worker filter mixed independent Worker events")
		return
	panel.history.history_run_filter.select(1)
	panel.history.history_run_filter.item_selected.emit(1)
	if panel.history.history_list.item_count != 2 or panel.history.history_gap.text.find("조회 공백 1건") == -1:
		_fail("Run filter or polling gap notice is missing")
		return
	panel.history.history_worker_filter.select(0)
	panel.history.history_worker_filter.item_selected.emit(0)
	panel.history.history_list.select(1)
	panel.history.history_list.item_selected.emit(1)
	if panel.history.selected_history_index != 1 or panel.history.history_detail.text.find("Worker: ctx_b") == -1:
		_fail("History event click did not select the corresponding event")
		return
	# A reconnect snapshot replaces the bounded history and retains selection by event value.
	world.live_bridge.orca_history_received.emit({"entries": entries.duplicate(true), "pollingGaps": []})
	if panel.history.selected_history_index != 1 or panel.history.history_detail.text.find("Worker: ctx_b") == -1 or not panel.history.history_gap.text.is_empty():
		_fail("Reconnect History snapshot did not restore selection")
		return
	if world.registry.records != before_records or world.actor_keys != before_keys:
		_fail("History navigation mutated the live registry or actor assignments")
		return
	for index in range(world.controllers.size()):
		if world.controllers[index].agent_activity != before_states[index]:
			_fail("History replay changed a character animation")
			return
	world.input_router.select_agent(0)
	if panel.view_mode.selected != 0 or panel.selected_key != world.actor_keys[0]:
		_fail("Character click did not return to the Live detail")
		return
	print("ORCA HISTORY PASS: empty, two Workers, chronology, unknown, selection, navigation, Run/Worker filters, polling gap, reconnect, live isolation")
	quit(0)


func _event(dispatch_id: String, event_type: String, lifecycle: String, worker_state: Variant, outcome: Variant, received_at: String) -> Dictionary:
	return {"entityType": "worker", "runId": "run_history", "taskId": "task_history", "dispatchId": dispatch_id,
		"agent": "codex", "eventType": event_type, "lifecycle": lifecycle, "workerState": worker_state,
		"outcome": outcome, "observedAt": null, "receivedAt": received_at,
		"lastReceivedAt": received_at, "source": "orca"}


func _fail(message: String) -> void:
	push_error("ORCA HISTORY FAIL: " + message)
	quit(1)
