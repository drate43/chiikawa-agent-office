extends RefCounted

# History view of agent_monitor_panel.gd: Orca event log with Run / Worker filters, prev/next and detail text.
const MonitorRules := preload("res://scripts/rules/monitor_rules.gd")

var panel
var history_view: VBoxContainer
var history_run_filter: OptionButton
var history_worker_filter: OptionButton
var history_list: ItemList
var history_detail: Label
var history_gap: Label
var previous_button: Button
var next_button: Button
var orca_history: Dictionary = {"entries": [], "pollingGaps": []}
var history_indices: Array[int] = []
var selected_history_index := -1
var selected_history_event: Dictionary = {}


func build(layout: VBoxContainer) -> void:
	history_view = VBoxContainer.new()
	history_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(history_view)
	var filters := HBoxContainer.new()
	history_view.add_child(filters)
	history_run_filter = OptionButton.new()
	history_run_filter.name = "HistoryRunFilter"
	history_run_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_child(history_run_filter)
	history_worker_filter = OptionButton.new()
	history_worker_filter.name = "HistoryWorkerFilter"
	history_worker_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_child(history_worker_filter)
	history_run_filter.item_selected.connect(func(_index: int) -> void: refresh())
	history_worker_filter.item_selected.connect(func(_index: int) -> void: refresh())
	history_gap = Label.new()
	history_gap.name = "HistoryPollingGap"
	history_gap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history_view.add_child(history_gap)
	history_list = ItemList.new()
	history_list.name = "HistoryEventList"
	history_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_list.custom_minimum_size = Vector2(320, 120)
	history_list.item_selected.connect(select)
	history_view.add_child(history_list)
	var navigation := HBoxContainer.new()
	history_view.add_child(navigation)
	previous_button = Button.new()
	previous_button.text = "이전"
	previous_button.pressed.connect(func() -> void: move(-1))
	navigation.add_child(previous_button)
	next_button = Button.new()
	next_button.text = "다음"
	next_button.pressed.connect(func() -> void: move(1))
	navigation.add_child(next_button)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.custom_minimum_size = Vector2(320, 100)
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_view.add_child(detail_scroll)
	history_detail = Label.new()
	history_detail.name = "HistoryEventDetail"
	history_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(history_detail)
	update_filters()


func set_orca_history(history: Dictionary) -> void:
	orca_history = history.duplicate(true)
	update_filters()
	refresh()


func update_filters() -> void:
	var selected_run := history_run_filter.get_item_text(history_run_filter.selected) if history_run_filter.selected >= 0 else "전체 Run"
	var selected_worker := history_worker_filter.get_item_text(history_worker_filter.selected) if history_worker_filter.selected >= 0 else "전체 Worker"
	var runs := PackedStringArray()
	var workers := PackedStringArray()
	for event in orca_history.get("entries", []):
		if typeof(event) != TYPE_DICTIONARY:
			continue
		var run_id := String(event.get("runId", ""))
		var dispatch_id := MonitorRules.value_or_unknown(event.get("dispatchId"))
		if not run_id.is_empty() and not runs.has(run_id):
			runs.append(run_id)
		if event.get("entityType") == "worker" and dispatch_id != "정보 없음" and not workers.has(dispatch_id):
			workers.append(dispatch_id)
	runs.sort()
	workers.sort()
	history_run_filter.clear()
	history_run_filter.add_item("전체 Run")
	history_worker_filter.clear()
	history_worker_filter.add_item("전체 Worker")
	for run_id in runs:
		history_run_filter.add_item(run_id)
	for dispatch_id in workers:
		history_worker_filter.add_item(dispatch_id)
	var run_index := -1
	var worker_index := -1
	for index in range(history_run_filter.item_count):
		if history_run_filter.get_item_text(index) == selected_run:
			run_index = index
	for index in range(history_worker_filter.item_count):
		if history_worker_filter.get_item_text(index) == selected_worker:
			worker_index = index
	history_run_filter.select(maxi(0, run_index))
	history_worker_filter.select(maxi(0, worker_index))


func refresh() -> void:
	if history_list == null:
		return
	var entries: Array = orca_history.get("entries", [])
	var selected_run := history_run_filter.get_item_text(history_run_filter.selected) if history_run_filter.selected > 0 else ""
	var selected_worker := history_worker_filter.get_item_text(history_worker_filter.selected) if history_worker_filter.selected > 0 else ""
	history_indices.clear()
	history_list.clear()
	for index in range(entries.size()):
		var event: Variant = entries[index]
		if typeof(event) != TYPE_DICTIONARY:
			continue
		if not MonitorRules.history_matches(event, selected_run, selected_worker):
			continue
		history_indices.append(index)
		history_list.add_item(MonitorRules.history_row_text(event))
	history_gap.text = MonitorRules.history_gap_text(orca_history.get("pollingGaps", []))
	if history_indices.is_empty():
		selected_history_index = -1
		selected_history_event = {}
		history_detail.text = "확인된 Orca 이력이 없습니다."
		previous_button.disabled = true
		next_button.disabled = true
		return
	var list_index := 0
	if not selected_history_event.is_empty():
		for index in range(history_indices.size()):
			if MonitorRules.same_history_event(entries[history_indices[index]], selected_history_event):
				list_index = index
				break
	select(list_index)


func move(offset: int) -> void:
	var current := history_indices.find(selected_history_index)
	select(clampi(current + offset, 0, history_indices.size() - 1))


func select(index: int) -> void:
	if index < 0 or index >= history_indices.size():
		return
	selected_history_index = history_indices[index]
	selected_history_event = orca_history["entries"][selected_history_index]
	history_list.select(index)
	history_list.ensure_current_is_visible()
	previous_button.disabled = index == 0
	next_button.disabled = index == history_indices.size() - 1
	history_detail.text = MonitorRules.history_detail_text(selected_history_event)
