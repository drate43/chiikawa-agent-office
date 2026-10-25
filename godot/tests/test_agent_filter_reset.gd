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
	panel.filters.live_search.grab_focus()
	var detail_before: String = panel.detail_view.detail.text
	var timeline_before: String = panel.detail_view.timeline.text
	var copy_before: String = panel.detail_view.selected_info_text()
	panel.live_list.highlight_until["orca:ctx_reset_0"] = Time.get_ticks_msec() + panel.live_list.HIGHLIGHT_MS
	panel.live_list.set_row_highlight(1, true)
	# Exercise every combination of the five controls, not the number of matching rows.
	for mask in range(32):
		panel.filters.live_search.text = "no_match" if mask & 1 else ""
		panel.filters.orca_run_filter.select(1 if mask & 2 else 0)
		panel.filters.provider_filter.select(3 if mask & 4 else 0)
		panel.filters.status_filter.select(1 if mask & 8 else 0)
		panel.filters.quick_filter_buttons[2 if mask & 16 else 0].pressed.emit()
		panel.refresh()
		var count := 0
		for bit in range(5):
			if mask & (1 << bit):
				count += 1
		if not _expect(panel.filters.filter_summary.is_visible_in_tree() == (count > 0)
			and panel.filters.reset_filters_button.is_visible_in_tree() == (count > 0)
			and panel.filters.filter_summary.text == "필터 적용 중 (%d개)" % count,
			"Active control count/visibility failed for mask %d" % mask):
			return
		panel.filters.reset_filters_button.pressed.emit()
		if not _expect(panel.filters.live_search.text.is_empty() and panel.filters.orca_run_filter.selected == 0
			and panel.filters.provider_filter.selected == 0 and panel.filters.status_filter.selected == 0
			and panel.filters.quick_filter == 0 and panel.filters.quick_filter_buttons[0].button_pressed
			and not panel.filters.quick_filter_buttons[1].button_pressed and not panel.filters.quick_filter_buttons[2].button_pressed,
			"Reset did not restore all controls/buttons for mask %d" % mask):
			return
		if not _expect(panel.live_list.list_keys == ["mock:0", "orca:ctx_reset_0", "orca:ctx_reset_1"]
			and panel.filters.search_count.text == "3건" and panel.filters.quick_filter_counts == [3, 2, 0]
			and not panel.live_list.empty_state.visible and not panel.filters.reset_filters_button.is_visible_in_tree(),
			"Reset did not immediately restore list/counts/empty state"):
			return
		if not _expect(panel.selected_key == "orca:ctx_reset_0" and panel.agent_list.is_selected(1)
			and panel.detail_view.detail.text == detail_before and panel.detail_view.timeline.text == timeline_before
			and panel.detail_view.selected_info_text() == copy_before and not panel.detail_view.copy_info_button.disabled
			and panel.agent_list.get_item_text(1).begins_with(panel.live_list.HIGHLIGHT_MARKER)
			and panel.follow_button.button_pressed and selections == 0 and follow_changes == 0
			and panel.filters.live_search.has_focus(), "Reset lost keyed detail, highlight, copy, Follow or focus, or emitted navigation"):
			return
	panel.filters.live_search.text = "  \t  "
	panel.filters.live_search.text_changed.emit(panel.filters.live_search.text)
	if not _expect(not panel.filters.filter_summary.is_visible_in_tree() and panel.live_list.list_keys.size() == 3,
		"Whitespace-only search counted as active"):
		return
	panel.filters.live_search.text = "ctx_reset"
	panel.filters.live_search.text_changed.emit(panel.filters.live_search.text)
	panel.filters.live_search.text = "task_reset_0"
	panel.filters.live_search.text_changed.emit(panel.filters.live_search.text)
	if not _expect(panel.filters.filter_summary.text == "필터 적용 중 (1개)" and panel.live_list.list_keys == ["orca:ctx_reset_0"],
		"Changing search value counted more than one control"):
		return
	panel.filters.reset_filters_button.pressed.emit()
	# History filters, event identity, navigation and mode must be independent of Live reset.
	panel.set_orca_history({"entries": [
		{"entityType": "worker", "dispatchId": "ctx_history", "runId": "run_history", "eventType": "started", "receivedAt": "2026-10-24T01:00:00"},
		{"entityType": "worker", "dispatchId": "ctx_history", "runId": "run_history", "eventType": "completed", "receivedAt": "2026-10-24T01:00:01"}], "pollingGaps": []})
	panel.view_mode.select(1)
	panel.history.history_run_filter.select(1)
	panel.history.history_worker_filter.select(1)
	panel.refresh()
	panel.history.move(1)
	var history_before: Dictionary = panel.history.selected_history_event.duplicate(true)
	var history_detail_before: String = panel.history.history_detail.text
	panel.filters.live_search.text = "missing"
	panel.filters.provider_filter.select(2)
	panel.filters.quick_filter = 1
	panel.filters.reset_filters_button.pressed.emit()
	if not _expect(panel.view_mode.selected == 1 and panel.history.history_view.visible
		and not panel.filters.reset_filters_button.is_visible_in_tree() and panel.filters.live_search.text == "missing"
		and panel.filters.provider_filter.selected == 2 and panel.filters.quick_filter == 1,
		"History allowed Live reset or changed mode"):
		return
	panel.view_mode.select(0)
	panel.refresh()
	panel.filters.reset_filters_button.pressed.emit()
	if not _expect(panel.history.history_run_filter.selected == 1 and panel.history.history_worker_filter.selected == 1
		and panel.history.selected_history_event == history_before and panel.history.history_detail.text == history_detail_before,
		"Live reset changed retained History filters/event/detail"):
		return
	panel.view_mode.select(1)
	panel.refresh()
	if not _expect(panel.history.history_indices == [0, 1] and panel.history.selected_history_index == 1
		and not panel.history.previous_button.disabled and panel.history.next_button.disabled
		and panel.history.history_detail.text == history_detail_before, "History return changed navigation/selection"):
		return
	panel.view_mode.select(0)
	panel.refresh()
	# A removed selection must not be silently reassigned, even when other rows exist.
	panel.registry.records.erase("orca:ctx_reset_0")
	panel.filters.live_search.text = "missing"
	panel.refresh()
	panel.filters.reset_filters_button.pressed.emit()
	if not _expect(panel.selected_key == "orca:ctx_reset_0" and panel.agent_list.get_selected_items().is_empty()
		and panel.detail_view.copy_info_button.disabled and panel.detail_view.detail.text == "캐릭터를 선택하세요."
		and panel.live_list.list_keys.size() == 2 and selections == 0 and follow_changes == 0,
		"Removed selection was reassigned by reset"):
		return
	panel.registry.records.clear()
	panel.filters.live_search.text = "missing"
	panel.filters.quick_filter_buttons[1].pressed.emit()
	panel.filters.reset_filters_button.pressed.emit()
	if not _expect(panel.live_list.list_keys.is_empty() and panel.live_list.empty_state.visible and panel.filters.search_count.text == "0건"
		and panel.filters.quick_filter_counts == [0, 0, 0] and not panel.filters.filter_summary.is_visible_in_tree()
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
