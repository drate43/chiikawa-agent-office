extends SceneTree

var selections := 0
var follow_changes := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var panel = load("res://scripts/agent_monitor_panel.gd").new()
	panel.registry = load("res://scripts/agent_registry.gd").new()
	root.add_child(panel)
	# Synthetic fixtures only; this test does not connect to Bridge or publish events.
	for index in range(2):
		panel.registry.upsert_live({"key": "orca:ctx_reset_%d" % index, "provider": "orca",
			"dispatchId": "ctx_reset_%d" % index, "orcaTaskId": "task_reset_%d" % index,
			"runId": "run_reset", "orcaWorkerState": "running", "currentActivity": "coding",
			"lifecycle": "running", "connectionStatus": "connected", "eventSequence": 1})
	panel.registry.upsert_mock(0, "coding")
	panel.set_orca_runs([{"id": "run_reset", "workers": [], "tasks": []}], "connected")
	panel.show_agent("orca:ctx_reset_0")
	panel.agent_selected.connect(func(_key: String) -> void: selections += 1)
	panel.follow_changed.connect(func(_enabled: bool) -> void: follow_changes += 1)
	panel.follow_button.set_pressed_no_signal(true)
	await process_frame
	panel.live_search.grab_focus()
	var detail_before: String = panel.detail.text
	var timeline_before: String = panel.timeline.text
	var copy_before: String = panel._selected_info_text()
	panel.highlight_until["orca:ctx_reset_0"] = Time.get_ticks_msec() + panel.HIGHLIGHT_MS
	panel._set_row_highlight(1, true)
	# Exercise every combination of the five controls, not the number of matching rows.
	for mask in range(32):
		panel.live_search.text = "no_match" if mask & 1 else ""
		panel.orca_run_filter.select(1 if mask & 2 else 0)
		panel.provider_filter.select(3 if mask & 4 else 0)
		panel.status_filter.select(1 if mask & 8 else 0)
		panel.quick_filter_buttons[2 if mask & 16 else 0].pressed.emit()
		panel.refresh()
		var count := 0
		for bit in range(5):
			if mask & (1 << bit):
				count += 1
		if not _expect(panel.filter_summary.is_visible_in_tree() == (count > 0)
			and panel.reset_filters_button.is_visible_in_tree() == (count > 0)
			and panel.filter_summary.text == "필터 적용 중 (%d개)" % count,
			"Active control count/visibility failed for mask %d" % mask):
			return
		panel.reset_filters_button.pressed.emit()
		if not _expect(panel.live_search.text.is_empty() and panel.orca_run_filter.selected == 0
			and panel.provider_filter.selected == 0 and panel.status_filter.selected == 0
			and panel.quick_filter == 0 and panel.quick_filter_buttons[0].button_pressed
			and not panel.quick_filter_buttons[1].button_pressed and not panel.quick_filter_buttons[2].button_pressed,
			"Reset did not restore all controls/buttons for mask %d" % mask):
			return
		if not _expect(panel.list_keys == ["mock:0", "orca:ctx_reset_0", "orca:ctx_reset_1"]
			and panel.search_count.text == "3건" and panel.quick_filter_counts == [3, 2, 0]
			and not panel.empty_state.visible and not panel.reset_filters_button.is_visible_in_tree(),
			"Reset did not immediately restore list/counts/empty state"):
			return
		if not _expect(panel.selected_key == "orca:ctx_reset_0" and panel.agent_list.is_selected(1)
			and panel.detail.text == detail_before and panel.timeline.text == timeline_before
			and panel._selected_info_text() == copy_before and not panel.copy_info_button.disabled
			and panel.agent_list.get_item_text(1).begins_with(panel.HIGHLIGHT_MARKER)
			and panel.follow_button.button_pressed and selections == 0 and follow_changes == 0
			and panel.live_search.has_focus(), "Reset lost keyed detail, highlight, copy, Follow or focus, or emitted navigation"):
			return
	panel.live_search.text = "  \t  "
	panel.live_search.text_changed.emit(panel.live_search.text)
	if not _expect(not panel.filter_summary.is_visible_in_tree() and panel.list_keys.size() == 3,
		"Whitespace-only search counted as active"):
		return
	panel.live_search.text = "ctx_reset"
	panel.live_search.text_changed.emit(panel.live_search.text)
	panel.live_search.text = "task_reset_0"
	panel.live_search.text_changed.emit(panel.live_search.text)
	if not _expect(panel.filter_summary.text == "필터 적용 중 (1개)" and panel.list_keys == ["orca:ctx_reset_0"],
		"Changing search value counted more than one control"):
		return
	panel.reset_filters_button.pressed.emit()
	# History filters, event identity, navigation and mode must be independent of Live reset.
	panel.set_orca_history({"entries": [
		{"entityType": "worker", "dispatchId": "ctx_history", "runId": "run_history", "eventType": "started", "receivedAt": "2026-10-24T01:00:00"},
		{"entityType": "worker", "dispatchId": "ctx_history", "runId": "run_history", "eventType": "completed", "receivedAt": "2026-10-24T01:00:01"}], "pollingGaps": []})
	panel.view_mode.select(1)
	panel.history_run_filter.select(1)
	panel.history_worker_filter.select(1)
	panel.refresh()
	panel._move_history(1)
	var history_before: Dictionary = panel.selected_history_event.duplicate(true)
	var history_detail_before: String = panel.history_detail.text
	panel.live_search.text = "missing"
	panel.provider_filter.select(2)
	panel.quick_filter = 1
	panel.reset_filters_button.pressed.emit()
	if not _expect(panel.view_mode.selected == 1 and panel.history_view.visible
		and not panel.reset_filters_button.is_visible_in_tree() and panel.live_search.text == "missing"
		and panel.provider_filter.selected == 2 and panel.quick_filter == 1,
		"History allowed Live reset or changed mode"):
		return
	panel.view_mode.select(0)
	panel.refresh()
	panel.reset_filters_button.pressed.emit()
	if not _expect(panel.history_run_filter.selected == 1 and panel.history_worker_filter.selected == 1
		and panel.selected_history_event == history_before and panel.history_detail.text == history_detail_before,
		"Live reset changed retained History filters/event/detail"):
		return
	panel.view_mode.select(1)
	panel.refresh()
	if not _expect(panel.history_indices == [0, 1] and panel.selected_history_index == 1
		and not panel.previous_button.disabled and panel.next_button.disabled
		and panel.history_detail.text == history_detail_before, "History return changed navigation/selection"):
		return
	panel.view_mode.select(0)
	panel.refresh()
	# A removed selection must not be silently reassigned, even when other rows exist.
	panel.registry.records.erase("orca:ctx_reset_0")
	panel.live_search.text = "missing"
	panel.refresh()
	panel.reset_filters_button.pressed.emit()
	if not _expect(panel.selected_key == "orca:ctx_reset_0" and panel.agent_list.get_selected_items().is_empty()
		and panel.copy_info_button.disabled and panel.detail.text == "캐릭터를 선택하세요."
		and panel.list_keys.size() == 2 and selections == 0 and follow_changes == 0,
		"Removed selection was reassigned by reset"):
		return
	panel.registry.records.clear()
	panel.live_search.text = "missing"
	panel.quick_filter_buttons[1].pressed.emit()
	panel.reset_filters_button.pressed.emit()
	if not _expect(panel.list_keys.is_empty() and panel.empty_state.visible and panel.search_count.text == "0건"
		and panel.quick_filter_counts == [0, 0, 0] and not panel.filter_summary.is_visible_in_tree()
		and selections == 0 and follow_changes == 0, "Reset with empty registry changed navigation or empty state"):
		return
	print("FILTER RESET PASS: 32 control combinations, search normalization, immediate empty restore/counts, keyed selection/detail/copy/highlight/focus/Follow, no navigation signals, History independence, removed selection, empty registry")
	quit(0)


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error("FILTER RESET FAIL: " + message)
	quit(1)
	return false
