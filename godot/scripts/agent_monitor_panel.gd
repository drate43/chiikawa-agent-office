extends PanelContainer

# Monitor panel shell: owns the Live/History switch, selection and follow state, and composes
# monitor_filters / monitor_live_list / monitor_detail / monitor_history (see docs/MODULES.md).
signal agent_selected(key: String)
signal follow_changed(enabled: bool)
signal closed
signal visibility_toggled(key: String)

const Filters := preload("res://scripts/monitor_filters.gd")
const LiveList := preload("res://scripts/monitor_live_list.gd")
const Detail := preload("res://scripts/monitor_detail.gd")
const History := preload("res://scripts/monitor_history.gd")

var filters := Filters.new()
var live_list := LiveList.new()
var detail_view := Detail.new()
var history := History.new()
var agent_list: ItemList # the Live list widget, read by other modules and tests
var follow_button: CheckButton
var selected_key := ""
var social_reaction := ""
var registry
var actor_visibility # set by the world: hidden agents get a closed-eye row icon
var view_mode: OptionButton
var live_view: VBoxContainer


func _ready() -> void:
	name = "AgentMonitor"
	for part in [filters, live_list, detail_view, history]:
		part.panel = self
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
	var handle_space := Control.new()
	handle_space.custom_minimum_size.y = 26.0
	layout.add_child(handle_space)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := Label.new()
	title.text = "에이전트 모니터"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "조작 패널로"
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
	filters.build(live_view)
	live_list.build(live_view)
	agent_list = live_list.agent_list
	follow_button = CheckButton.new()
	follow_button.name = "FollowAgent"
	follow_button.text = "선택한 캐릭터 따라가기"
	follow_button.toggled.connect(func(enabled: bool) -> void: follow_changed.emit(enabled))
	live_view.add_child(follow_button)
	detail_view.build(live_view)
	history.build(layout)
	refresh()


func show_agent(key: String) -> void:
	selected_key = key
	view_mode.select(0)
	filters.provider_filter.select(0)
	filters.status_filter.select(0)
	visible = true
	refresh()


func _process(_delta: float) -> void:
	detail_view.tick_copy_feedback()
	live_list.tick_highlights()


func set_orca_runs(runs: Array, connection: String) -> void:
	filters.set_orca_runs(runs, connection)


func set_orca_history(history_data: Dictionary) -> void:
	history.set_orca_history(history_data)


func select_adjacent_live_agent(direction: int) -> void:
	live_list.select_adjacent_live_agent(direction)


func refresh(behavior: String = "정보 없음", zone: String = "정보 없음") -> void:
	filters.update_summary()
	if registry == null or agent_list == null:
		return
	live_list.observe_states()
	var showing_history := view_mode.selected == 1
	live_view.visible = not showing_history
	history.history_view.visible = showing_history
	detail_view.copy_info_button.disabled = showing_history or not registry.records.has(selected_key)
	if showing_history:
		history.refresh()
		return
	detail_view.render_orca_run()
	live_list.rebuild()
	detail_view.render(behavior, zone)
