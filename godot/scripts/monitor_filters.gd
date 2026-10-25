extends RefCounted

# Live filter bar of agent_monitor_panel.gd: Run / provider / status filters, quick filters, ID search, reset.
const PROVIDERS := ["all", "claude", "codex", "orca", "mock"]
const STATUSES := ["all", "working", "waiting_approval", "completed", "failed", "interrupted", "disconnected", "unknown"]
const QUICK_FILTERS := ["전체", "실행 중", "조치 필요"]

var panel
var provider_filter: OptionButton
var orca_run_filter: OptionButton
var orca_runs: Array = []
var orca_connection := "disconnected"
var status_filter: OptionButton
var quick_filter := 0
var quick_filter_buttons: Array[Button] = []
var quick_filter_counts := [0, 0, 0]
var live_search: LineEdit
var search_count: Label
var filter_summary: Label
var reset_filters_button: Button


func build(live_view: VBoxContainer) -> void:
	orca_run_filter = OptionButton.new()
	orca_run_filter.name = "OrcaRunFilter"
	orca_run_filter.add_item("전체 Run")
	orca_run_filter.item_selected.connect(func(_index: int) -> void: panel.refresh())
	live_view.add_child(orca_run_filter)
	var filters := HBoxContainer.new()
	live_view.add_child(filters)
	provider_filter = OptionButton.new()
	provider_filter.name = "ProviderFilter"
	for value in PROVIDERS:
		provider_filter.add_item(value)
	filters.add_child(provider_filter)
	status_filter = OptionButton.new()
	status_filter.name = "StatusFilter"
	for value in STATUSES:
		status_filter.add_item(value)
	filters.add_child(status_filter)
	provider_filter.item_selected.connect(func(_index: int) -> void: panel.refresh())
	status_filter.item_selected.connect(func(_index: int) -> void: panel.refresh())
	var quick_filters := HBoxContainer.new()
	quick_filters.name = "QuickFilters"
	live_view.add_child(quick_filters)
	var quick_group := ButtonGroup.new()
	for index in range(QUICK_FILTERS.size()):
		var button := Button.new()
		button.name = "QuickFilter%d" % index
		button.toggle_mode = true
		button.button_group = quick_group
		button.button_pressed = index == quick_filter
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 12)
		button.text = "%s (0)" % QUICK_FILTERS[index]
		button.pressed.connect(func() -> void:
			quick_filter = index
			panel.refresh())
		quick_filters.add_child(button)
		quick_filter_buttons.append(button)
	var search_row := HBoxContainer.new()
	live_view.add_child(search_row)
	live_search = LineEdit.new()
	live_search.name = "LiveIdSearch"
	live_search.placeholder_text = "Worker / Task / Run ID 검색"
	live_search.tooltip_text = "확인된 ID의 일부로 검색합니다 (대소문자 구분 없음)."
	live_search.clear_button_enabled = true
	live_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	live_search.add_theme_font_size_override("font_size", 12)
	live_search.text_changed.connect(func(_text: String) -> void: panel.refresh())
	search_row.add_child(live_search)
	search_count = Label.new()
	search_count.name = "LiveSearchCount"
	search_count.add_theme_font_size_override("font_size", 12)
	search_row.add_child(search_count)
	var filter_summary_row := HBoxContainer.new()
	live_view.add_child(filter_summary_row)
	filter_summary = Label.new()
	filter_summary.name = "LiveFilterSummary"
	filter_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_summary.add_theme_font_size_override("font_size", 12)
	filter_summary_row.add_child(filter_summary)
	reset_filters_button = Button.new()
	reset_filters_button.name = "ResetLiveFilters"
	reset_filters_button.text = "필터 초기화"
	reset_filters_button.add_theme_font_size_override("font_size", 12)
	reset_filters_button.pressed.connect(on_reset_pressed)
	filter_summary_row.add_child(reset_filters_button)


func selected_run_id() -> String:
	if orca_run_filter.selected > 0 and orca_run_filter.selected - 1 < orca_runs.size():
		return String(orca_runs[orca_run_filter.selected - 1].get("id", ""))
	return ""


func query() -> String:
	return live_search.text.strip_edges().to_lower()


func update_summary() -> void:
	if filter_summary == null:
		return
	var active_count := 0
	for active in [not live_search.text.strip_edges().is_empty(), orca_run_filter.selected > 0,
		provider_filter.selected > 0, status_filter.selected > 0, quick_filter != 0]:
		if active:
			active_count += 1
	filter_summary.text = "필터 적용 중 (%d개)" % active_count
	filter_summary.get_parent().visible = active_count > 0


func apply_counts(shown: int) -> void:
	for index in range(quick_filter_buttons.size()):
		quick_filter_buttons[index].text = "%s (%d)" % [QUICK_FILTERS[index], quick_filter_counts[index]]
	search_count.text = "%d건" % shown


func set_orca_runs(runs: Array, connection: String) -> void:
	var selected_id := selected_run_id()
	orca_runs = runs
	orca_connection = connection
	orca_run_filter.clear()
	orca_run_filter.add_item("전체 Run")
	var next_index := 0
	for run in orca_runs:
		orca_run_filter.add_item("Orca " + String(run.get("id", "")))
		if run.get("id") == selected_id:
			next_index = orca_run_filter.item_count - 1
	orca_run_filter.select(next_index)
	panel.refresh()


func on_reset_pressed() -> void:
	if panel.view_mode.selected != 0:
		return
	live_search.text = ""
	orca_run_filter.select(0)
	provider_filter.select(0)
	status_filter.select(0)
	quick_filter = 0
	for index in range(quick_filter_buttons.size()):
		quick_filter_buttons[index].set_pressed_no_signal(index == 0)
	panel.refresh()
