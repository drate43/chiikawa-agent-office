extends PanelContainer

signal agent_selected(key: String)
signal follow_changed(enabled: bool)
signal closed
signal visibility_toggled(key: String)

const PROVIDERS := ["all", "claude", "codex", "orca", "mock"]
const STATUSES := ["all", "working", "waiting_approval", "completed", "failed", "interrupted", "disconnected", "unknown"]
const QUICK_FILTERS := ["전체", "실행 중", "조치 필요"]
const COPY_FEEDBACK_MS := 1500
const HIGHLIGHT_MS := 3000
const HIGHLIGHT_COLOR := Color(0.55, 0.73, 0.43, 0.22)
const HIGHLIGHT_MARKER := "★ "
const EYE_HIT_WIDTH := 28.0 # clicks left of this x on a Live row toggle its eye

static var eye_icons: Array[Texture2D] = []

var provider_filter: OptionButton
var orca_run_filter: OptionButton
var orca_run_detail: Label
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
var empty_state: Label
var agent_list: ItemList
var copy_info_button: Button
var copy_feedback: Label
var copy_feedback_until := 0
var detail: Label
var timeline: Label
var progress_bar: ProgressBar
var follow_button: CheckButton
var list_keys: Array[String] = []
var selected_key := ""
var social_reaction := ""
var registry
var actor_visibility # set by the world: hidden agents get a closed-eye row icon
var list_signature := ""
var observed_states := {}
var highlight_until := {}
var view_mode: OptionButton
var live_view: VBoxContainer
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


func _ready() -> void:
	name = "AgentMonitor"
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#273d31", 0.96)
	panel_style.border_color = Color("#a8c991")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(9)
	add_theme_stylebox_override("panel", panel_style)
	position = Vector2(870, 16)
	custom_minimum_size = Vector2(390, 0)
	size = Vector2(390, 680)
	var layout := VBoxContainer.new()
	add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := Label.new()
	title.text = "에이전트 모니터"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "접기"
	close_button.pressed.connect(func() -> void: closed.emit())
	header.add_child(close_button)
	view_mode = OptionButton.new()
	view_mode.name = "MonitorViewMode"
	view_mode.add_item("Live")
	view_mode.add_item("History")
	view_mode.item_selected.connect(func(_index: int) -> void: refresh())
	layout.add_child(view_mode)
	live_view = VBoxContainer.new()
	live_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(live_view)
	orca_run_filter = OptionButton.new()
	orca_run_filter.name = "OrcaRunFilter"
	orca_run_filter.add_item("전체 Run")
	orca_run_filter.item_selected.connect(func(_index: int) -> void: refresh())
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
	provider_filter.item_selected.connect(func(_index: int) -> void: refresh())
	status_filter.item_selected.connect(func(_index: int) -> void: refresh())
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
			refresh())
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
	live_search.text_changed.connect(func(_text: String) -> void: refresh())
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
	reset_filters_button.pressed.connect(_on_reset_filters_pressed)
	filter_summary_row.add_child(reset_filters_button)
	empty_state = Label.new()
	empty_state.name = "QuickFilterEmptyState"
	empty_state.text = "조건에 맞는 에이전트가 없습니다."
	empty_state.add_theme_font_size_override("font_size", 12)
	live_view.add_child(empty_state)
	agent_list = ItemList.new()
	agent_list.name = "MonitorAgentList"
	agent_list.custom_minimum_size = Vector2(360, 120)
	agent_list.item_selected.connect(_on_item_selected)
	agent_list.item_clicked.connect(func(index: int, at_position: Vector2, button: int) -> void:
		if button == MOUSE_BUTTON_LEFT and at_position.x <= EYE_HIT_WIDTH and index >= 0 and index < list_keys.size():
			visibility_toggled.emit(list_keys[index])
	)
	live_view.add_child(agent_list)
	follow_button = CheckButton.new()
	follow_button.name = "FollowAgent"
	follow_button.text = "선택한 캐릭터 따라가기"
	follow_button.toggled.connect(func(enabled: bool) -> void: follow_changed.emit(enabled))
	live_view.add_child(follow_button)
	var copy_row := HBoxContainer.new()
	live_view.add_child(copy_row)
	copy_info_button = Button.new()
	copy_info_button.name = "CopyAgentInfo"
	copy_info_button.text = "정보 복사"
	copy_info_button.add_theme_font_size_override("font_size", 12)
	copy_info_button.disabled = true
	copy_info_button.pressed.connect(_on_copy_info_pressed)
	copy_row.add_child(copy_info_button)
	copy_feedback = Label.new()
	copy_feedback.name = "CopyAgentInfoFeedback"
	copy_feedback.add_theme_font_size_override("font_size", 12)
	copy_row.add_child(copy_feedback)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 100)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	live_view.add_child(scroll)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(info)
	orca_run_detail = Label.new()
	orca_run_detail.name = "OrcaRunDetail"
	orca_run_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(orca_run_detail)
	detail = Label.new()
	detail.name = "MonitorDetail"
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(detail)
	progress_bar = ProgressBar.new()
	progress_bar.name = "PlanProgress"
	progress_bar.show_percentage = false
	progress_bar.max_value = 100
	info.add_child(progress_bar)
	var history_title := Label.new()
	history_title.text = "최근 이벤트 (최대 20건)"
	info.add_child(history_title)
	timeline = Label.new()
	timeline.name = "AgentTimeline"
	timeline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(timeline)
	_build_history_view(layout)
	refresh()


func _build_history_view(layout: VBoxContainer) -> void:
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
	history_run_filter.item_selected.connect(func(_index: int) -> void: _refresh_history())
	history_worker_filter.item_selected.connect(func(_index: int) -> void: _refresh_history())
	history_gap = Label.new()
	history_gap.name = "HistoryPollingGap"
	history_gap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history_view.add_child(history_gap)
	history_list = ItemList.new()
	history_list.name = "HistoryEventList"
	history_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_list.custom_minimum_size = Vector2(320, 120)
	history_list.item_selected.connect(_on_history_selected)
	history_view.add_child(history_list)
	var navigation := HBoxContainer.new()
	history_view.add_child(navigation)
	previous_button = Button.new()
	previous_button.text = "이전"
	previous_button.pressed.connect(func() -> void: _move_history(-1))
	navigation.add_child(previous_button)
	next_button = Button.new()
	next_button.text = "다음"
	next_button.pressed.connect(func() -> void: _move_history(1))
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
	_update_history_filters()


func show_agent(key: String) -> void:
	selected_key = key
	view_mode.select(0)
	provider_filter.select(0)
	status_filter.select(0)
	visible = true
	refresh()


func _process(_delta: float) -> void:
	if copy_feedback_until > 0 and Time.get_ticks_msec() >= copy_feedback_until:
		copy_feedback.text = ""
		copy_feedback_until = 0
	if highlight_until.is_empty() or agent_list == null:
		return
	var now := Time.get_ticks_msec()
	for key in highlight_until.keys():
		if now < int(highlight_until[key]):
			continue
		highlight_until.erase(key)
		var row := list_keys.find(key)
		if row >= 0:
			_set_row_highlight(row, false)


func set_orca_runs(runs: Array, connection: String) -> void:
	var selected_id := ""
	if orca_run_filter.selected > 0 and orca_run_filter.selected - 1 < orca_runs.size():
		selected_id = String(orca_runs[orca_run_filter.selected - 1].get("id", ""))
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
	refresh()


func set_orca_history(history: Dictionary) -> void:
	orca_history = history.duplicate(true)
	_update_history_filters()
	_refresh_history()


func _update_history_filters() -> void:
	var selected_run := history_run_filter.get_item_text(history_run_filter.selected) if history_run_filter.selected >= 0 else "전체 Run"
	var selected_worker := history_worker_filter.get_item_text(history_worker_filter.selected) if history_worker_filter.selected >= 0 else "전체 Worker"
	var runs := PackedStringArray()
	var workers := PackedStringArray()
	for event in orca_history.get("entries", []):
		if typeof(event) != TYPE_DICTIONARY:
			continue
		var run_id := String(event.get("runId", ""))
		var dispatch_id := _value(event.get("dispatchId"))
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


func refresh(behavior: String = "정보 없음", zone: String = "정보 없음") -> void:
	if filter_summary != null:
		var active_count := 0
		for active in [not live_search.text.strip_edges().is_empty(), orca_run_filter.selected > 0,
			provider_filter.selected > 0, status_filter.selected > 0, quick_filter != 0]:
			if active:
				active_count += 1
		filter_summary.text = "필터 적용 중 (%d개)" % active_count
		filter_summary.get_parent().visible = active_count > 0
	if registry == null or agent_list == null:
		return
	_observe_states()
	var showing_history := view_mode.selected == 1
	live_view.visible = not showing_history
	history_view.visible = showing_history
	copy_info_button.disabled = showing_history or not registry.records.has(selected_key)
	if showing_history:
		_refresh_history()
		return
	_render_orca_run()
	var selected_run := ""
	if orca_run_filter.selected > 0 and orca_run_filter.selected - 1 < orca_runs.size():
		selected_run = String(orca_runs[orca_run_filter.selected - 1].get("id", ""))
	var keys: Array = registry.records.keys()
	keys.sort()
	var next_keys: Array[String] = []
	var labels := PackedStringArray()
	var query := live_search.text.strip_edges().to_lower()
	quick_filter_counts = [0, 0, 0]
	for key in keys:
		var record: Dictionary = registry.records[key]
		if not selected_run.is_empty() and record.get("runId", "") != selected_run:
			continue
		if PROVIDERS[provider_filter.selected] != "all" and record.get("provider") != PROVIDERS[provider_filter.selected]:
			continue
		if STATUSES[status_filter.selected] != "all" and registry.status(key) != STATUSES[status_filter.selected]:
			continue
		if not _matches_live_search(record, query):
			continue
		var matches := [true, _is_running(record), not _confirmed_attention(record).is_empty()]
		for index in range(matches.size()):
			if matches[index]:
				quick_filter_counts[index] += 1
		if not matches[quick_filter]:
			continue
		next_keys.append(key)
		var progress: Dictionary = record.get("taskProgress", {})
		var task_title := _value(record.get("taskTitle", "")) if record.get("provider") == "orca" else _value(progress.get("taskTitle", ""))
		labels.append("%s · %s · %s" % [record.get("characterName", record.get("sessionId", "?")),
			record.get("provider", "?"), task_title if task_title != "정보 없음" else registry.status(key)])
	for index in range(quick_filter_buttons.size()):
		quick_filter_buttons[index].text = "%s (%d)" % [QUICK_FILTERS[index], quick_filter_counts[index]]
	empty_state.visible = next_keys.is_empty()
	empty_state.text = "조건에 맞는 에이전트가 없습니다." if query.is_empty() else "검색 조건에 맞는 에이전트가 없습니다."
	search_count.text = "%d건" % next_keys.size()
	var hidden_keys := next_keys.filter(func(key: String) -> bool: return actor_visibility != null and actor_visibility.is_hidden(key))
	var signature := selected_run + "|" + "|".join(next_keys) + "|" + "|".join(labels) + "|" + selected_key + "|" + ",".join(hidden_keys)
	if signature != list_signature:
		list_signature = signature
		list_keys = next_keys
		agent_list.clear()
		for index in range(labels.size()):
			agent_list.add_item(labels[index], _eye_icon(hidden_keys.has(next_keys[index])))
		for index in range(list_keys.size()):
			if highlight_until.has(list_keys[index]):
				_set_row_highlight(index, true)
		if list_keys.has(selected_key):
			agent_list.select(list_keys.find(selected_key))
	_render_detail(behavior, zone)


func _on_reset_filters_pressed() -> void:
	if view_mode.selected != 0:
		return
	live_search.text = ""
	orca_run_filter.select(0)
	provider_filter.select(0)
	status_filter.select(0)
	quick_filter = 0
	for index in range(quick_filter_buttons.size()):
		quick_filter_buttons[index].set_pressed_no_signal(index == 0)
	refresh()


func _matches_live_search(record: Dictionary, query: String) -> bool:
	if query.is_empty():
		return true
	var task_id: Variant = record.get("orcaTaskId")
	if record.get("provider") != "orca":
		task_id = record.get("taskProgress", {}).get("taskId")
		# Registry fallback keys and provider session IDs are not observed Task/Worker IDs.
		if task_id == record.get("key"):
			task_id = null
	for value in [record.get("dispatchId"), task_id, record.get("runId")]:
		if value != null and not String(value).is_empty() and String(value).to_lower().contains(query):
			return true
	return false


func _is_running(record: Dictionary) -> bool:
	if record.get("connectionStatus", "") != "connected" or record.get("lifecycle", "unknown") in ["completed", "failed", "interrupted"]:
		return false
	if record.get("provider") == "mock":
		return false
	if record.get("provider") == "orca":
		# Orca's fallback lifecycle can be running even when Worker state is unknown.
		return record.get("orcaWorkerState", "unknown") in ["running", "working", "busy"]
	return record.get("lifecycle", "unknown") == "running"


func _confirmed_attention(record: Dictionary) -> String:
	if record.get("connectionStatus", "") != "connected" or record.get("lifecycle", "unknown") in ["completed", "failed", "interrupted"]:
		return ""
	if record.get("provider") == "orca" and bool(record.get("orcaRequiresAction", false)):
		for category in ["question", "approval", "input_required"]:
			if record.get("orcaAttentionCategories", []).has(category):
				return category
	elif record.get("provider") in ["claude", "codex"] and record.get("currentActivity") == "waiting_approval" and record.get("lastEvent") in ["approval", "input_required"]:
		return String(record.get("lastEvent"))
	return ""


func _observe_states() -> void:
	var now := Time.get_ticks_msec()
	for key in registry.records:
		var record: Dictionary = registry.records[key]
		if record.get("provider") == "mock":
			continue
		var provider := String(record.get("provider", ""))
		var lifecycle := String(record.get("lifecycle", "unknown"))
		var worker_state := String(record.get("orcaWorkerState", "unknown")) if provider == "orca" else "unknown"
		var outcome := String(record.get("orcaOutcome", "unknown")) if provider == "orca" else "unknown"
		var attention := _confirmed_attention(record)
		var current := {"connected": record.get("connectionStatus", "connected") == "connected",
			"lifecycle": lifecycle, "workerState": worker_state, "outcome": outcome,
			"attention": attention}
		var previous: Dictionary = observed_states.get(key, {})
		if not previous.is_empty() and previous.connected and current.connected:
			var started: bool = (lifecycle == "running" and previous.lifecycle != "running") or (provider == "orca" and worker_state in ["running", "working", "busy"] and previous.workerState != worker_state)
			var completed: bool = lifecycle == "completed" and previous.lifecycle != "completed" and (provider != "orca" or outcome == "succeeded")
			var failed: bool = lifecycle == "failed" and previous.lifecycle != "failed"
			var needs_action: bool = not attention.is_empty() and previous.attention != attention
			if started or completed or failed or needs_action:
				highlight_until[key] = now + HIGHLIGHT_MS
				var row := list_keys.find(key)
				if row >= 0:
					_set_row_highlight(row, true)
		observed_states[key] = current


# 16px eye drawn in code: open = visible, struck through = hidden.
static func _eye_icon(closed: bool) -> Texture2D:
	if eye_icons.is_empty():
		for is_closed in [false, true]:
			var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
			var color := Color("#8a8f86") if is_closed else Color("#304e35")
			for x in range(16):
				var half := 4.5 * sqrt(maxf(0.0, 1.0 - pow((x - 7.5) / 7.5, 2.0)))
				image.set_pixel(x, clampi(roundi(7.5 - half), 0, 15), color)
				image.set_pixel(x, clampi(roundi(7.5 + half), 0, 15), color)
				if is_closed:
					image.set_pixel(x, clampi(15 - x, 0, 15), color)
			if not is_closed:
				for pupil in [Vector2i(7, 7), Vector2i(8, 7), Vector2i(7, 8), Vector2i(8, 8), Vector2i(6, 7), Vector2i(9, 8)]:
					image.set_pixelv(pupil, color)
			eye_icons.append(ImageTexture.create_from_image(image))
	return eye_icons[1 if closed else 0]


func _set_row_highlight(row: int, active: bool) -> void:
	var label := agent_list.get_item_text(row)
	if active:
		agent_list.set_item_custom_bg_color(row, HIGHLIGHT_COLOR)
		if not label.begins_with(HIGHLIGHT_MARKER):
			agent_list.set_item_text(row, HIGHLIGHT_MARKER + label)
	else:
		agent_list.set_item_custom_bg_color(row, Color.TRANSPARENT)
		if label.begins_with(HIGHLIGHT_MARKER):
			agent_list.set_item_text(row, label.trim_prefix(HIGHLIGHT_MARKER))


func _refresh_history() -> void:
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
		if not selected_run.is_empty() and String(event.get("runId", "")) != selected_run:
			continue
		if not selected_worker.is_empty() and (event.get("entityType") != "worker" or String(event.get("dispatchId", "")) != selected_worker):
			continue
		history_indices.append(index)
		var identity := _value(event.get("dispatchId")) if event.get("entityType") == "worker" else _value(event.get("taskId")) if event.get("entityType") == "task" else _value(event.get("runId"))
		var time_text := String(event.get("receivedAt", ""))
		if time_text.length() >= 19:
			time_text = time_text.substr(11, 8)
		history_list.add_item("%s · %s %s · %s" % [time_text, event.get("entityType", "unknown"), identity, event.get("eventType", "unknown")])
	var gaps: Array = orca_history.get("pollingGaps", [])
	if gaps.is_empty():
		history_gap.text = ""
	else:
		var latest: Dictionary = gaps.back()
		history_gap.text = "Orca 조회 공백 %d건 · 최근 %s ~ %s (이 구간의 상태 변화는 확인할 수 없습니다.)" % [gaps.size(), _value(latest.get("startedAt")), _value(latest.get("endedAt")) if latest.get("endedAt") != null else "현재"]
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
			var candidate: Dictionary = entries[history_indices[index]]
			if candidate.get("entityType") == selected_history_event.get("entityType") \
				and candidate.get("runId") == selected_history_event.get("runId") \
				and candidate.get("taskId") == selected_history_event.get("taskId") \
				and candidate.get("dispatchId") == selected_history_event.get("dispatchId") \
				and candidate.get("eventType") == selected_history_event.get("eventType") \
				and candidate.get("receivedAt") == selected_history_event.get("receivedAt"):
				list_index = index
				break
	_select_history(list_index)


func _on_history_selected(index: int) -> void:
	_select_history(index)


func _move_history(offset: int) -> void:
	var current := history_indices.find(selected_history_index)
	_select_history(clampi(current + offset, 0, history_indices.size() - 1))


func _select_history(index: int) -> void:
	if index < 0 or index >= history_indices.size():
		return
	selected_history_index = history_indices[index]
	selected_history_event = orca_history["entries"][selected_history_index]
	history_list.select(index)
	history_list.ensure_current_is_visible()
	previous_button.disabled = index == 0
	next_button.disabled = index == history_indices.size() - 1
	var event: Dictionary = orca_history["entries"][selected_history_index]
	history_detail.text = "확인 시각: %s\n마지막 확인: %s\n대상: %s\nRun: %s\nTask: %s\nWorker: %s\nAgent: %s\n변화: %s\n수명 상태: %s\nWorker 상태: %s\n결과: %s\n원본 관측 시각: %s\n출처: %s" % [
		_value(event.get("receivedAt")), _value(event.get("lastReceivedAt")), _value(event.get("entityType")),
		_value(event.get("runId")), _value(event.get("taskId")), _value(event.get("dispatchId")),
		_value(event.get("agent")), _value(event.get("eventType")), _value(event.get("lifecycle")),
		_value(event.get("workerState")), _value(event.get("outcome")), _value(event.get("observedAt")),
		_value(event.get("source"))]


func _render_orca_run() -> void:
	if orca_run_filter.selected <= 0 or orca_run_filter.selected - 1 >= orca_runs.size():
		orca_run_detail.text = "Orca 연결: %s · Run %d개" % [orca_connection, orca_runs.size()]
		return
	var run: Dictionary = orca_runs[orca_run_filter.selected - 1]
	var lines := PackedStringArray(["Run: %s · 집계 상태: %s" % [run.get("id", ""), run.get("derivedStatus", "unknown")]])
	for task in run.get("tasks", []):
		lines.append("Task %s · %s · %s" % [task.get("id", ""), task.get("title", ""), task.get("status", "unknown")])
	for worker in run.get("workers", []):
		var categories := PackedStringArray()
		for category in worker.get("attentionCategories", []):
			categories.append(String(category))
		var attention := " · 조치 필요: %s" % ", ".join(categories) if worker.get("requiresAction", false) else ""
		lines.append("Worker %s · %s · %s · 결과 %s · 마지막 활동 %s%s" % [worker.get("dispatchId", ""), _value(worker.get("agent")),
			worker.get("workerState", "unknown"), worker.get("outcome", "unknown"), _orca_activity_time(worker.get("lastEventAt")), attention])
	orca_run_detail.text = "\n".join(lines)


func _on_item_selected(index: int) -> void:
	if index < 0 or index >= list_keys.size():
		return
	selected_key = list_keys[index]
	copy_info_button.disabled = not registry.records.has(selected_key)
	agent_selected.emit(selected_key)


func select_adjacent_live_agent(direction: int) -> void:
	var live_keys: Array[String] = []
	for key in list_keys:
		if registry.records.has(key) and registry.records[key].get("provider") != "mock":
			live_keys.append(key)
	if live_keys.is_empty():
		return
	if live_keys.size() == 1 and selected_key == live_keys[0]:
		return
	var current := live_keys.find(selected_key)
	var next := 0 if current < 0 and direction > 0 else live_keys.size() - 1 if current < 0 else posmod(current + direction, live_keys.size())
	var row := list_keys.find(live_keys[next])
	agent_list.select(row)
	agent_list.ensure_current_is_visible()
	_on_item_selected(row)


func _selected_info_text() -> String:
	if registry == null or view_mode.selected != 0 or not registry.records.has(selected_key):
		return ""
	var record: Dictionary = registry.records[selected_key]
	var provider := String(record.get("provider", ""))
	var lines := PackedStringArray()
	if not provider.is_empty():
		lines.append("Provider: " + provider)
	# Provider session IDs are not confirmed Orca Worker mappings.
	var worker_id: Variant = record.get("dispatchId")
	var task_id: Variant = record.get("orcaTaskId")
	if provider != "orca":
		task_id = record.get("taskProgress", {}).get("taskId")
		# Registry fallback task IDs repeat the record key, not an observed Task ID.
		if task_id == record.get("key", selected_key):
			task_id = null
	for field in [["Worker", worker_id], ["Task", task_id], ["Run", record.get("runId")]]:
		if field[1] != null and not String(field[1]).strip_edges().is_empty():
			lines.append("%s: %s" % [field[0], field[1]])
	var status_text: String = registry.status(selected_key)
	if provider == "orca":
		status_text = _value(record.get("orcaWorkerState", "unknown"))
	lines.append("Status: " + status_text)
	var activity: Variant = record.get("currentActivity", "unknown")
	if activity == null or String(activity).is_empty():
		activity = "unknown"
	lines.append("Activity: " + String(activity))
	lines.append("Source: " + ("FIXTURE" if provider == "mock" else "LIVE"))
	return "\n".join(lines)


func _on_copy_info_pressed() -> void:
	var text := _selected_info_text()
	if text.is_empty():
		return
	DisplayServer.clipboard_set(text)
	copy_feedback.text = "복사했습니다."
	copy_feedback_until = Time.get_ticks_msec() + COPY_FEEDBACK_MS


func _render_detail(behavior: String, zone: String) -> void:
	if not registry.records.has(selected_key):
		detail.text = "캐릭터를 선택하세요."
		progress_bar.hide()
		timeline.text = "이벤트 없음"
		return
	var record: Dictionary = registry.records[selected_key]
	if record.get("provider") == "orca":
		_render_orca_detail(record)
		return
	var progress: Dictionary = record.get("taskProgress", {})
	var name_text := String(record.get("characterName", "정보 없음"))
	var parent := String(record.get("parentAgentId", ""))
	var children := PackedStringArray()
	for other_key in registry.records:
		var other: Dictionary = registry.records[other_key]
		if not String(other.get("parentAgentId", "")).is_empty() and other.get("parentAgentId") in [record.get("agentId"), record.get("sessionId")]:
			children.append(String(other.get("agentId", other.get("sessionId", ""))))
	var plan_lines := PackedStringArray()
	var next_step := "정보 없음"
	for step in progress.get("steps", []):
		var step_status := String(step.get("status", "pending"))
		var mark := "✓" if step_status == "completed" else "▶" if step_status == "in_progress" else "○"
		plan_lines.append("%s %s (%s)" % [mark, step.get("step", ""), step_status])
		if next_step == "정보 없음" and step_status == "pending":
			next_step = String(step.get("step", ""))
	var has_plan: bool = progress.get("progressType") == "explicit_plan" and progress.get("totalSteps") != null and int(progress.get("totalSteps")) > 0
	progress_bar.visible = has_plan
	if has_plan:
		progress_bar.value = 100.0 * float(progress.get("completedSteps", 0)) / float(progress.get("totalSteps", 1))
	var progress_text := "확인된 계획 단계 완료: %d/%d (%.0f%%)" % [int(progress.get("completedSteps", 0)),
		int(progress.get("totalSteps", 0)), progress_bar.value] if has_plan else "계획 단계 미관측 · 진행률 없음"
	var elapsed := maxi(0, int((Time.get_unix_time_from_system() * 1000.0 - float(progress.get("startedAt", 0))) / 1000.0))
	var blocked := "" if progress.get("blockedReason") == null else String(progress.get("blockedReason"))
	var action := "\n사용자 조치: 해당 Claude Code 또는 Codex 세션에서 확인해 주세요." if not blocked.is_empty() and record.get("provider") != "mock" else ""
	var source: Dictionary = record.get("activitySource", {})
	var source_text := ""
	if not source.is_empty():
		source_text = "\n활동 근거: %s · %s · %s" % [_value(source.get("event")), _value(source.get("provider")), _value(source.get("sessionId"))]
		if source.has("observedAt"):
			source_text += " · 관측 %s" % _format_time(float(source.observedAt))
	var detail_text := "이름: %s\n구분: %s%s\n세션: %s\n에이전트: %s\n부모: %s\n자식: %s\n프로젝트: %s\n현재 작업: %s\n현재 단계: %s\n다음 단계: %s\n%s\n%s\n활동: %s · 상태: %s\n월드 행동: %s · %s\n최근 도구: %s · 결과: %s\n마지막 활동: %s · 경과 %d초\n연결: %s\n%s%s" % [
		name_text, record.get("provider", "정보 없음"), " (시뮬레이션)" if record.get("provider") == "mock" else "",
		_value(record.get("sessionId", "")), _value(record.get("agentId", "")), _value(parent), _value(", ".join(children)),
		_value(progress.get("projectName", record.get("projectName", ""))), _value(progress.get("taskTitle", "")),
		_value(progress.get("currentStep", "")), next_step, progress_text,
		"\n".join(plan_lines) if has_plan else "완료 이벤트: 최근 이벤트 타임라인에서 확인해 주세요.",
		_value(progress.get("currentActivity", "")), _value(progress.get("lifecycle", "")), behavior, zone,
		_value(progress.get("latestTool", "")), _value(progress.get("latestToolResult", "")),
		_format_time(float(progress.get("lastEventAt", 0))), elapsed,
		_value(progress.get("connectionStatus", "")), blocked, action]
	detail_text += source_text
	if not social_reaction.is_empty():
		detail_text += "\n소셜 연출 (게임 효과): " + social_reaction
	if detail.text != detail_text:
		detail.text = detail_text
	_render_timeline()


func _render_orca_detail(record: Dictionary) -> void:
	progress_bar.hide()
	var worker: Dictionary = {}
	for run in orca_runs:
		if run.get("id") != record.get("runId"):
			continue
		for item in run.get("workers", []):
			if item.get("dispatchId") == record.get("dispatchId"):
				worker = item
				break
		break
	var categories := PackedStringArray()
	for category in record.get("orcaAttentionCategories", []):
		categories.append(String(category))
	var needs_input: bool = bool(record.get("orcaRequiresAction", false)) and (categories.has("question") or categories.has("approval") or categories.has("input_required"))
	var action := "입력 필요" if needs_input else "상태 확인 권장" if record.get("orcaRequiresAction", false) else "없음"
	var role := "세계관 주민 (확인된 자식 Worker)" if record.get("worldRole") == "resident" else "Worker"
	var detail_text := "이름: %s\n구분: Orca\n월드 역할: %s\nWorker: %s\nTask: %s\nRun: %s\n현재 작업: %s\nWorker 상태: %s\n결과: %s\n조치 필요: %s\n주의 항목: %s\n마지막 활동: %s\n연결: %s" % [
		_value(record.get("characterName")), role, _value(record.get("dispatchId")),
		_value(record.get("orcaTaskId")), _value(record.get("runId")),
		_value(record.get("taskTitle")), _value(record.get("orcaWorkerState")),
		_value(record.get("orcaOutcome")), action, _value(", ".join(categories)),
		_orca_activity_time(worker.get("lastEventAt")), _value(record.get("connectionStatus"))]
	if record.get("worldRole") == "resident":
		detail_text += "\n부모 Worker: " + _value(record.get("parentAgentId"))
	var activity := String(record.get("currentActivity", "unknown"))
	if activity != "unknown":
		detail_text += "\n확인된 활동: " + activity
		var evidence: Variant = worker.get("activityEvidence")
		if typeof(evidence) == TYPE_DICTIONARY and evidence.get("source") == "official_worker_transcript":
			detail_text += " · 근거: Orca Worker 기록의 " + String(evidence.get("tool", "unknown"))
	if not social_reaction.is_empty():
		detail_text += "\n소셜 연출 (게임 효과): " + social_reaction
	if detail.text != detail_text:
		detail.text = detail_text
	_render_timeline()


func _render_timeline() -> void:
	var lines := PackedStringArray()
	var is_orca: bool = registry.records[selected_key].get("provider") == "orca"
	for event in registry.recent(selected_key, 20):
		var event_text := "%s · %s%s" % [event.kind, event.activity, " (시뮬레이션)" if event.simulated else ""]
		lines.append(event_text if is_orca else "%s %s" % [_format_time(float(event.at)), event_text])
	var timeline_text := "\n".join(lines) if not lines.is_empty() else "이벤트 없음"
	if timeline.text != timeline_text:
		timeline.text = timeline_text


func _orca_activity_time(value: Variant) -> String:
	if value == null:
		return "정보 없음"
	if typeof(value) in [TYPE_INT, TYPE_FLOAT]:
		return _format_time(float(value))
	var label := str(value)
	return "정보 없음" if label.is_empty() else label


func _value(value: Variant) -> String:
	if value == null:
		return "정보 없음"
	var result := String(value)
	return "정보 없음" if result.is_empty() else result


func _format_time(milliseconds: float) -> String:
	if milliseconds <= 0.0:
		return "정보 없음"
	var parts := Time.get_datetime_dict_from_unix_time(int(milliseconds / 1000.0))
	return "%02d:%02d:%02d" % [parts.hour, parts.minute, parts.second]
