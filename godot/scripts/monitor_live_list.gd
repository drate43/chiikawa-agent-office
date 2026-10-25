extends RefCounted

# Live agent list of agent_monitor_panel.gd: filtered rows, hidden-eye icons, state-change highlight, keyboard selection.
const MonitorRules := preload("res://scripts/rules/monitor_rules.gd")
const HIGHLIGHT_MS := 3000
const HIGHLIGHT_COLOR := Color(0.55, 0.73, 0.43, 0.22)
const HIGHLIGHT_MARKER := "★ "
const EYE_HIT_WIDTH := 28.0 # clicks left of this x on a Live row toggle its eye

static var eye_icons: Array[Texture2D] = []

var panel
var agent_list: ItemList
var empty_state: Label
var list_keys: Array[String] = []
var list_signature := ""
var observed_states := {}
var highlight_until := {}


func build(live_view: VBoxContainer) -> void:
	empty_state = Label.new()
	empty_state.name = "QuickFilterEmptyState"
	empty_state.text = "조건에 맞는 에이전트가 없습니다."
	empty_state.add_theme_font_size_override("font_size", 12)
	live_view.add_child(empty_state)
	agent_list = ItemList.new()
	agent_list.name = "MonitorAgentList"
	agent_list.custom_minimum_size = Vector2(360, 120)
	agent_list.item_selected.connect(on_item_selected)
	agent_list.item_clicked.connect(func(index: int, at_position: Vector2, button: int) -> void:
		if button == MOUSE_BUTTON_LEFT and at_position.x <= EYE_HIT_WIDTH and index >= 0 and index < list_keys.size():
			panel.visibility_toggled.emit(list_keys[index])
	)
	live_view.add_child(agent_list)


func tick_highlights() -> void:
	if highlight_until.is_empty() or agent_list == null:
		return
	var now := Time.get_ticks_msec()
	for key in highlight_until.keys():
		if now < int(highlight_until[key]):
			continue
		highlight_until.erase(key)
		var row := list_keys.find(key)
		if row >= 0:
			set_row_highlight(row, false)


# Applies the filters, updates the quick-filter counts and rebuilds rows when anything shown changed.
func rebuild() -> void:
	var registry = panel.registry
	var filters = panel.filters
	var selected_run: String = filters.selected_run_id()
	var keys: Array = registry.records.keys()
	keys.sort()
	var next_keys: Array[String] = []
	var labels := PackedStringArray()
	var query: String = filters.query()
	var provider: String = filters.PROVIDERS[filters.provider_filter.selected]
	var wanted_status: String = filters.STATUSES[filters.status_filter.selected]
	filters.quick_filter_counts = [0, 0, 0]
	for key in keys:
		var record: Dictionary = registry.records[key]
		var status: String = registry.status(key)
		if not MonitorRules.passes_live_filters(record, status, selected_run, provider, wanted_status, query):
			continue
		var matches := [true, MonitorRules.is_running(record), not MonitorRules.confirmed_attention(record).is_empty()]
		for index in range(matches.size()):
			if matches[index]:
				filters.quick_filter_counts[index] += 1
		if not matches[filters.quick_filter]:
			continue
		next_keys.append(key)
		labels.append(MonitorRules.live_row_label(record, status))
	filters.apply_counts(next_keys.size())
	empty_state.visible = next_keys.is_empty()
	empty_state.text = "조건에 맞는 에이전트가 없습니다." if query.is_empty() else "검색 조건에 맞는 에이전트가 없습니다."
	var selected_key: String = panel.selected_key
	var actor_visibility = panel.actor_visibility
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
				set_row_highlight(index, true)
		if list_keys.has(selected_key):
			agent_list.select(list_keys.find(selected_key))


func observe_states() -> void:
	var now := Time.get_ticks_msec()
	var records: Dictionary = panel.registry.records
	for key in records:
		var record: Dictionary = records[key]
		if record.get("provider") == "mock":
			continue
		var current := MonitorRules.observe_record(record)
		if MonitorRules.should_highlight(observed_states.get(key, {}), current):
			highlight_until[key] = now + HIGHLIGHT_MS
			var row := list_keys.find(key)
			if row >= 0:
				set_row_highlight(row, true)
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


func set_row_highlight(row: int, active: bool) -> void:
	var label := agent_list.get_item_text(row)
	if active:
		agent_list.set_item_custom_bg_color(row, HIGHLIGHT_COLOR)
		if not label.begins_with(HIGHLIGHT_MARKER):
			agent_list.set_item_text(row, HIGHLIGHT_MARKER + label)
	else:
		agent_list.set_item_custom_bg_color(row, Color.TRANSPARENT)
		if label.begins_with(HIGHLIGHT_MARKER):
			agent_list.set_item_text(row, label.trim_prefix(HIGHLIGHT_MARKER))


func on_item_selected(index: int) -> void:
	if index < 0 or index >= list_keys.size():
		return
	panel.selected_key = list_keys[index]
	panel.detail_view.copy_info_button.disabled = not panel.registry.records.has(panel.selected_key)
	panel.agent_selected.emit(panel.selected_key)


func select_adjacent_live_agent(direction: int) -> void:
	var records: Dictionary = panel.registry.records
	var selected_key: String = panel.selected_key
	var live_keys: Array[String] = []
	for key in list_keys:
		if records.has(key) and records[key].get("provider") != "mock":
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
	on_item_selected(row)
