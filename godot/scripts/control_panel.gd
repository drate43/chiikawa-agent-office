extends Node

# Builds and lays out the side panels (controls, monitor, overview, attention, F1 help) and toggles
# their visibility for H viewing mode. Widgets other modules share (monitor_panel, overview_panel,
# attention_panel, agent_select, ...) stay on the world; this node owns the controls host/panel and F1 help.
const AGENT_MONITOR := preload("res://scripts/agent_monitor_panel.gd")
const FLOATING_HANDLE := preload("res://scripts/floating_panel_handle.gd")
const HUD_IDLE_RULES := preload("res://scripts/rules/hud_idle_rules.gd")
const HUD_DOCK_RULES := preload("res://scripts/rules/hud_dock_rules.gd")
var world: Node2D
# Folded dockable panel -> [position, user_moved] from before it went to the top-right dock.
var docked_from := {}
# Panel layout file; empty (headless) means no load or save. Set in setup_panel_handles.
var panel_state_path := ""
var panel_state_saved := {}
# HUD auto-hide; off in headless runs so existing tests see the HUD as before (test_hud_autohide.gd turns it on).
var hud_autohide := DisplayServer.get_name() != "headless"
var hud_alpha := 1.0
var status_alpha := 1.0
var status_text_seen := ""
var status_changed_msec := 0
var controls_host: ScrollContainer
var controls_panel: PanelContainer
var controls_help: PanelContainer
var manual_control_notice: Label
var focus_before_help: Control
var panels_before_hide := {}
var floating_handles := {}


func setup_controls() -> void:
	var panel := PanelContainer.new()
	controls_panel = panel
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#273d31", 0.94)
	panel_style.border_color = Color("#a8c991")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(9)
	panel.add_theme_stylebox_override("panel", panel_style)
	controls_host = ScrollContainer.new()
	controls_host.name = "ControlsHost"
	controls_host.position = Vector2(974, 16)
	controls_host.size = Vector2(290, 688)
	controls_host.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	controls_host.mouse_filter = Control.MOUSE_FILTER_STOP
	controls_host.mouse_force_pass_scroll_events = false
	world.get_node("../CanvasLayer").add_child(controls_host)
	panel.custom_minimum_size = Vector2(282, 0)
	controls_host.add_child(panel)
	var layout := VBoxContainer.new()
	panel.add_child(layout)
	var handle_space := Control.new()
	handle_space.custom_minimum_size.y = 26.0
	layout.add_child(handle_space)
	var title := Label.new()
	title.text = "마을 기능"
	layout.add_child(title)
	var tabs := TabContainer.new()
	tabs.name = "FunctionLogTabs"
	tabs.custom_minimum_size = Vector2(260, 620)
	layout.add_child(tabs)
	var feature_scroll := ScrollContainer.new()
	feature_scroll.name = "기능"
	feature_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(feature_scroll)
	var feature_layout := VBoxContainer.new()
	feature_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feature_scroll.add_child(feature_layout)
	var log_scroll := ScrollContainer.new()
	log_scroll.name = "로그"
	log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(log_scroll)
	var log_layout := VBoxContainer.new()
	log_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_scroll.add_child(log_layout)
	layout = feature_layout
	var display_heading := Label.new()
	display_heading.text = "표시 설정"
	layout.add_child(display_heading)
	manual_control_notice = Label.new()
	manual_control_notice.name = "ManualControlNotice"
	manual_control_notice.text = "Agent 1은 Live 세션이 사용 중이라 WASD/방향키로 조작할 수 없습니다."
	manual_control_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	manual_control_notice.add_theme_color_override("font_color", Color("#ffe4a8"))
	manual_control_notice.hide()
	layout.add_child(manual_control_notice)
	var camera_hint := Label.new()
	camera_hint.name = "CameraControlsHint"
	camera_hint.text = "휠: 확대·축소 · 오른쪽 드래그: 이동\n미니맵 클릭/드래그: 위치 이동"
	camera_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(camera_hint)
	var bubble_label := Label.new()
	bubble_label.name = "BubbleModeLabel"
	bubble_label.text = "캐릭터 말풍선"
	layout.add_child(bubble_label)
	var bubble_mode := OptionButton.new()
	bubble_mode.name = "BubbleMode"
	bubble_mode.add_item("세계관 속 행동")
	bubble_mode.add_item("AI 세션의 실제 작업")
	var preferences := ConfigFile.new()
	if preferences.load(world.map_settings_path) == OK:
		world.bubble_mode = clampi(int(preferences.get_value("village", "bubble_mode", 0)), 0, 1)
	bubble_mode.select(world.bubble_mode)
	bubble_mode.tooltip_text = "캐릭터 위 말풍선의 내용을 선택합니다. 세션 작업은 관측된 활동과 짧은 작업 제목을 표시합니다."
	bubble_mode.item_selected.connect(func(index: int) -> void:
		world.bubble_mode = index
		var saved := ConfigFile.new()
		saved.load(world.map_settings_path)
		saved.set_value("village", "bubble_mode", index)
		if saved.save(world.map_settings_path) != OK:
			push_warning("말풍선 설정을 저장하지 못했습니다.")
		world.overview.overview_signature = ""
		world.overview.refresh_overview()
	)
	layout.add_child(bubble_mode)
	var cast_heading := Label.new()
	cast_heading.text = "캐릭터와 시연"
	layout.add_child(cast_heading)
	var explorer_button := Button.new()
	explorer_button.name = "VillageExplorerButton"
	explorer_button.text = "마을 산책 캐릭터 등장 · P"
	explorer_button.pressed.connect(world.explorer.toggle)
	layout.add_child(explorer_button)
	world.agent_select = OptionButton.new()
	world.agent_select.name = "AgentSelect"
	world.agent_select.tooltip_text = "시연하거나 행동을 설정할 캐릭터를 선택합니다."
	for index in range(world.CHARACTER_CAST.size()):
		world.agent_select.add_item("Agent %d" % (index + 1))
	layout.add_child(world.agent_select)
	world.agent_select.item_selected.connect(func(index: int) -> void:
		world.camera_director.stop_auto_camera_tour(false)
		world.selected_agent = index
		world.overview.refresh_monitor()
	)
	var state_select := OptionButton.new()
	state_select.name = "StateSelect"
	state_select.tooltip_text = "Mock 시뮬레이션에서 선택한 캐릭터가 맡을 마을 행동입니다."
	for index in range(world.STATES.size()):
		state_select.add_item("%s → %s" % [world.STATES[index], world.STATE_LABELS[index]])
	layout.add_child(state_select)
	var apply_button := Button.new()
	apply_button.text = "상태 적용"
	apply_button.pressed.connect(func() -> void:
		if not world.live_sessions.values().has(world.agent_select.selected):
			world.controllers[world.agent_select.selected].request_activity(world.STATES[state_select.selected])
	)
	layout.add_child(apply_button)
	var add_button := Button.new()
	add_button.name = "AddMockAgent"
	add_button.text = "Mock Agent 추가"
	add_button.tooltip_text = "최대 10명까지 추가합니다."
	add_button.pressed.connect(func() -> void:
		if world.agents.size() < world.MAX_MOCK_AGENTS:
			world.cast.spawn_agent(world.agents.size())
			world.agent_select.add_item("Agent %d" % world.agents.size())
	)
	layout.add_child(add_button)
	var scenario_button := Button.new()
	scenario_button.name = "MockScenario"
	scenario_button.text = "자동 Mock 시나리오"
	scenario_button.pressed.connect(func() -> void:
		world.mock_demo.scenario_remaining = -1.0 if world.mock_demo.scenario_remaining >= 0.0 else 0.0
	)
	layout.add_child(scenario_button)
	var social_button := Button.new()
	social_button.name = "MockSocialDemo"
	social_button.text = "Mock 세 친구 소셜 데모"
	social_button.pressed.connect(world.mock_demo.start_mock_social_demo)
	layout.add_child(social_button)
	var village_demo_button := Button.new()
	village_demo_button.name = "MockVillageDemo"
	village_demo_button.text = "Mock 마을 작업 시연"
	village_demo_button.pressed.connect(world.mock_demo.start_mock_village_demo)
	layout.add_child(village_demo_button)
	if OS.is_debug_build():
		var cameo_button := Button.new()
		cameo_button.name = "MomongaGuestDemo"
		cameo_button.text = "모몽가 방문 시작/정지"
		cameo_button.tooltip_text = "개발용 시연 · Esc로 종료합니다."
		cameo_button.pressed.connect(func() -> void:
			if is_instance_valid(world.guest_visitors.momonga_guest):
				world.guest_visitors.stop_momonga_guest_demo()
			else:
				world.guest_visitors.start_momonga_guest_demo()
		)
		layout.add_child(cameo_button)
		var shisa_button := Button.new()
		shisa_button.name = "ShisaGuestDemo"
		shisa_button.text = "시사 산책길 방문 시작/정지"
		shisa_button.tooltip_text = "개발용 시연 · Esc로 종료합니다."
		shisa_button.pressed.connect(func() -> void:
			if is_instance_valid(world.guest_visitors.shisa_guest):
				world.guest_visitors.stop_shisa_guest_demo()
			else:
				world.guest_visitors.start_shisa_guest_demo()
		)
		layout.add_child(shisa_button)
	var hint := Label.new()
	hint.text = "도착하면 작업 오브젝트와 상호작용합니다."
	layout.add_child(hint)
	layout = log_layout
	var behavior_heading := Label.new()
	behavior_heading.text = "선택 캐릭터 로그"
	layout.add_child(behavior_heading)
	world.behavior_detail = Label.new()
	world.behavior_detail.name = "BehaviorDetail"
	world.behavior_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(world.behavior_detail)
	world.transition_log = Label.new()
	world.transition_log.name = "TransitionLog"
	world.transition_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(world.transition_log)
	layout = feature_layout
	var mode_heading := Label.new()
	mode_heading.text = "세션과 지도"
	layout.add_child(mode_heading)
	var mode_select := OptionButton.new()
	mode_select.name = "AgentMode"
	mode_select.add_item("Live 세션만 표시")
	mode_select.add_item("Mock 시뮬레이션")
	mode_select.item_selected.connect(func(index: int) -> void:
		world.restoration.observed.clear()
		world.riverside.cancel()
		world.district_rest.cancel()
		world.live_mode = index
		if index == 1:
			for actor_index in range(world.agents.size()):
				world.cast.set_actor_presence(actor_index, true)
			for key in world.agent_slots.live_records.keys():
				world.registry.mark_disconnected(key)
				world.agent_slots.release_live_session(key)
			for key in world.orca_slots.keys():
				world.agent_slots.release_orca_slot(key)
			for key in world.resident_manager.orca_residents.keys():
				world.house_interior.exit(key)
				world.resident_manager.orca_residents[key].set_foraging(false)
				world.resident_manager.orca_residents[key].queue_free()
				world.resident_manager.orca_residents.erase(key)
			for actor_index in range(world.agents.size()):
				world.actor_keys[actor_index] = world.registry.upsert_mock(actor_index, world.controllers[actor_index].agent_activity)
				world.registry.records[world.actor_keys[actor_index]]["characterName"] = "%s Agent %d" % [world.agents[actor_index].behavior_profile.display_name, actor_index + 1]
		else:
			world.agent_slots.live_records.clear()
			world.cast.hide_unassigned_actors()
			world.live_bridge.socket.close()
		world.agent_slots.refresh_live_list()
	)
	layout.add_child(mode_select)
	var map_label := Label.new()
	map_label.name = "MapSelectionLabel"
	map_label.text = "지도 선택"
	layout.add_child(map_label)
	world.map_comparison = OptionButton.new()
	world.map_comparison.name = "MapSelection"
	world.map_comparison.add_item("기본 마을 · 2048×1152")
	world.map_comparison.add_item("확장 마을 · 2304×1280")
	world.map_comparison.tooltip_text = "확장 마을에는 외곽 주거지와 공동 쉼터가 있습니다. 선택은 재시작 후에도 유지됩니다."
	world.map_comparison.item_selected.connect(func(index: int) -> void: world.map_switcher.set_map_comparison(index == 1, true))
	layout.add_child(world.map_comparison)
	layout = log_layout
	var connection_heading := Label.new()
	connection_heading.text = "브리지와 활성 세션"
	layout.add_child(connection_heading)
	world.bridge_status_label = Label.new()
	world.bridge_status_label.name = "BridgeStatus"
	world.bridge_status_label.text = "브리지 연결 중: %s" % world.LIVE_BRIDGE.bridge_endpoint()
	world.bridge_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(world.bridge_status_label)
	world.live_list_label = Label.new()
	world.live_list_label.name = "LiveSessions"
	world.live_list_label.text = "실제 세션 없음"
	world.live_list_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(world.live_list_label)
	var monitor_button := Button.new()
	monitor_button.name = "OpenAgentMonitor"
	monitor_button.text = "에이전트 모니터 열기"
	monitor_button.pressed.connect(func() -> void: world.input_router.select_agent(world.selected_agent))
	layout.add_child(monitor_button)


func _process(_delta: float) -> void:
	if manual_control_notice != null:
		var blocked: bool = world.live_sessions.values().has(0) or world.orca_slots.values().has(0)
		if manual_control_notice.visible != blocked:
			manual_control_notice.visible = blocked
	tick_dock()
	tick_hud(_delta, Time.get_ticks_msec())


# Right-side panels and the overview fold into a top-right dock instead of leaving their bar in place.
func dock_panels() -> Array[Control]:
	return [controls_host, world.monitor_panel, world.overview_panel]


func tick_dock() -> void:
	if floating_handles.is_empty():
		return
	var slot := 0
	var changed := false
	for panel in dock_panels():
		var handle = floating_handles[panel]
		if handle.collapsed:
			if not docked_from.has(panel):
				docked_from[panel] = [panel.position, handle.user_moved]
				changed = true
			# Dragging a docked bar moves its hidden panel; snap it back so the dock stays put.
			panel.position = HUD_DOCK_RULES.dock_position(slot, world.get_viewport_rect().size, handle.size.x)
			slot += 1
		elif docked_from.has(panel):
			panel.position = docked_from[panel][0]
			handle.user_moved = docked_from[panel][1]
			docked_from.erase(panel)
			changed = true
	if changed:
		resize_ui()
	save_panel_state()


# Panels whose fold state and dragged position survive a restart (audit ④ E).
func saved_panels() -> Array[Control]:
	return [controls_host, world.monitor_panel, world.overview_panel, world.minimap]


func panel_state() -> Dictionary:
	var state := {}
	for panel in saved_panels():
		var handle = floating_handles[panel]
		var moved: bool = docked_from[panel][1] if docked_from.has(panel) else handle.user_moved
		var position: Vector2 = docked_from[panel][0] if docked_from.has(panel) else panel.position
		state[panel.name] = {"collapsed": handle.collapsed, "position": position if moved else null}
	return state


func save_panel_state() -> void:
	if panel_state_path.is_empty():
		return
	for panel in saved_panels():
		if floating_handles[panel].dragging:
			return
	var state := panel_state()
	if state == panel_state_saved:
		return
	panel_state_saved = state
	var saved := ConfigFile.new()
	saved.load(panel_state_path) # keeps the other sections (bubble mode, map) of the shared settings file
	for key in state:
		saved.set_value("panels", key, state[key])
	if saved.save(panel_state_path) != OK:
		push_warning("패널 배치를 저장하지 못했습니다.")


# Applies the saved layout; false when there is none (first run).
func restore_panel_state() -> bool:
	var saved := ConfigFile.new()
	if panel_state_path.is_empty() or saved.load(panel_state_path) != OK or not saved.has_section("panels"):
		return false
	for panel in saved_panels():
		var entry: Variant = saved.get_value("panels", panel.name, {})
		if not entry is Dictionary:
			continue
		var handle = floating_handles[panel]
		var position: Variant = HUD_DOCK_RULES.saved_position(entry.get("position"))
		if position != null:
			panel.position = position
			handle.user_moved = true
		if entry.get("collapsed", false) == true and not handle.collapsed:
			handle._toggle_collapsed()
	panel_state_saved = panel_state()
	return true


# The one list of auto-hidden HUD. Never add the attention notice, F1 help, F2 debug or the away diary:
# they are opened on purpose or must stay readable (docs/UX_PANEL_AUDIT_2026-11-03.md ④ A).
func autohide_nodes() -> Array[Control]:
	var nodes: Array[Control] = [controls_host, world.monitor_panel, world.overview_panel, world.minimap]
	for panel in nodes.duplicate():
		if floating_handles.has(panel):
			nodes.append(floating_handles[panel])
	return nodes


func tick_hud(delta: float, now_msec: int) -> void:
	if world.status_label.text != status_text_seen:
		status_text_seen = world.status_label.text
		status_changed_msec = now_msec
		world.status_label.reset_size() # the pill background hugs the text
	if not hud_autohide:
		return
	var input_idle: float = (now_msec - world.last_input_msec) / 1000.0
	hud_alpha = HUD_IDLE_RULES.step_alpha(hud_alpha, input_idle, delta)
	for node in autohide_nodes():
		node.modulate.a = hud_alpha
		# A fully transparent HUD must not catch clicks meant for the map it no longer covers.
		node.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if hud_alpha <= 0.0 else Control.MOUSE_BEHAVIOR_INHERITED
	# Event messages share the status line, so it fades only when both its text and the input are stale.
	status_alpha = HUD_IDLE_RULES.step_alpha(status_alpha, minf(input_idle, (now_msec - status_changed_msec) / 1000.0), delta)
	world.status_label.modulate.a = status_alpha


func setup_monitor() -> void:
	world.overview_panel = PanelContainer.new()
	world.overview_panel.name = "AgentOverview"
	var overview_style := StyleBoxFlat.new()
	overview_style.bg_color = Color("#fff9eb", 0.92)
	overview_style.border_color = Color("#a8c991")
	overview_style.set_border_width_all(1)
	overview_style.set_corner_radius_all(10)
	overview_style.set_content_margin_all(8)
	world.overview_panel.add_theme_stylebox_override("panel", overview_style)
	world.get_node("../CanvasLayer").add_child(world.overview_panel)
	var overview_layout := VBoxContainer.new()
	world.overview_panel.add_child(overview_layout)
	var overview_handle_space := Control.new()
	overview_handle_space.custom_minimum_size.y = 26.0
	overview_layout.add_child(overview_handle_space)
	var heading := Label.new()
	heading.text = "에이전트 작업 현황"
	heading.add_theme_color_override("font_color", Color("#304e35"))
	overview_layout.add_child(heading)
	var overview_scroll := ScrollContainer.new()
	overview_scroll.custom_minimum_size = Vector2(250, 180)
	overview_layout.add_child(overview_scroll)
	world.overview_rows = VBoxContainer.new()
	world.overview_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overview_scroll.add_child(world.overview_rows)
	world.attention_panel = PanelContainer.new()
	world.attention_panel.name = "AgentAttentionNotice"
	var attention_style := StyleBoxFlat.new()
	attention_style.bg_color = Color("#fff9e6", 0.96)
	attention_style.border_color = Color("#c9934d")
	attention_style.set_border_width_all(1)
	attention_style.set_corner_radius_all(8)
	attention_style.set_content_margin_all(6)
	world.attention_panel.add_theme_stylebox_override("panel", attention_style)
	world.get_node("../CanvasLayer").add_child(world.attention_panel)
	var attention_layout := VBoxContainer.new()
	world.attention_panel.add_child(attention_layout)
	var attention_handle_space := Control.new()
	attention_handle_space.custom_minimum_size.y = 26.0
	attention_layout.add_child(attention_handle_space)
	var attention_scroll := ScrollContainer.new()
	attention_scroll.custom_minimum_size = Vector2(280, 0)
	attention_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	attention_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	attention_layout.add_child(attention_scroll)
	world.attention_rows = VBoxContainer.new()
	world.attention_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attention_scroll.add_child(world.attention_rows)
	world.attention_panel.hide()
	world.monitor_panel = AGENT_MONITOR.new()
	world.monitor_panel.registry = world.registry
	world.monitor_panel.actor_visibility = world.actor_visibility
	world.monitor_panel.visibility_toggled.connect(world.actor_visibility.toggle)
	world.get_node("../CanvasLayer").add_child(world.monitor_panel)
	world.monitor_panel.hide()
	world.monitor_panel.closed.connect(func() -> void:
		world.monitor_panel.hide()
		if panels_before_hide.is_empty():
			controls_host.show()
		else:
			panels_before_hide.monitor = false
			panels_before_hide.controls = true
	)
	world.monitor_panel.agent_selected.connect(func(key: String) -> void:
		world.camera_director.quick_focus(key)
		var index: int = world.actor_keys.find(key)
		if index >= 0:
			world.selected_agent = index
			world.agent_select.select(index)
		world.overview.refresh_monitor()
	)
	world.monitor_panel.follow_changed.connect(world.camera_director.set_follow)
	world.overview.refresh_overview()


func setup_controls_help() -> void:
	controls_help = PanelContainer.new()
	controls_help.name = "ControlsHelp"
	var help_style: StyleBoxFlat = controls_panel.get_theme_stylebox("panel").duplicate()
	help_style.bg_color = Color("#273d31", 0.90)
	controls_help.add_theme_stylebox_override("panel", help_style)
	controls_help.mouse_filter = Control.MOUSE_FILTER_STOP
	controls_help.mouse_force_pass_scroll_events = false
	world.get_node("../CanvasLayer").add_child(controls_help)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	controls_help.add_child(layout)
	var help_handle_space := Control.new()
	help_handle_space.custom_minimum_size.y = 26.0
	layout.add_child(help_handle_space)
	var heading := Label.new()
	heading.text = "조작 안내 · F1로 닫기"
	layout.add_child(heading)
	var guide := Label.new()
	guide.name = "Guide"
	guide.add_theme_font_size_override("font_size", 14)
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.text = "P  체험 캐릭터 등장 / 종료\nWASD / 방향키  체험 캐릭터 걷기 (체험 전에는 Mock Agent 1)\nC  체험 캐릭터 다시 따라가기\nT  배정 Live Worker 자동 투어 / 이전 카메라 복원 (10초)\nH  마을 관람 / 패널 복원\nF  전체 지도 화면에 맞추기\n0  배율 초기화 (그룹 해제, 위치·Follow 유지)\nG  같은 Run 배정 캐릭터 그룹 보기 / 이전 카메라 복원\n[ / ]  Live 목록의 이전 / 다음 에이전트\n휠 · 핀치 · 미니맵 옆 + −  확대·축소 (UI 위에서는 스크롤)\n가운데·오른쪽 드래그 / 두 손가락 밀기  카메라 이동\n미니맵 클릭 / 드래그  원하는 위치로 화면 이동\n캐릭터 클릭  상세 정보 열기\n목록 클릭  상세 + Quick Focus (배정 캐릭터로 이동)\n미배정 Worker는 상세만 표시\n선택한 캐릭터 따라가기  이동 후에도 추적\nV  선택한 에이전트 숨김 / 표시 (Live 목록 행의 눈 아이콘 클릭도 같음)\nF2  선택한 에이전트의 이벤트·애니메이션 디버그 패널\nH·T·G·V·F·F2·[ / ]는 다른 UI 조작 중에는 제한됩니다.\n[ / ]는 모니터의 Live 목록이 보일 때만 동작합니다.\n캐릭터 말풍선 대사는 게임 연출이며 실제 작업 상태가 아닙니다(구분은 F2 디버그 패널)."
	layout.add_child(guide)
	# Wrapping updates the minimum height after the container has its final width.
	controls_help.minimum_size_changed.connect(resize_ui.call_deferred)
	controls_help.hide()


func setup_panel_handles() -> void:
	var panels := [
		[controls_host, "조작", true],
		[world.monitor_panel, "모니터", true],
		[world.overview_panel, "현황", true],
		[world.attention_panel, "조치 알림", false],
		[world.minimap, "지도", false],
		[controls_help, "안내", false],
		[world.debug_overlay.panel, "디버그", false],
	]
	for item in panels:
		var handle := FLOATING_HANDLE.new()
		handle.target = item[0]
		handle.title = item[1]
		handle.hide_in_view_mode = item[2]
		handle.world = world
		world.get_node("../CanvasLayer").add_child(handle)
		floating_handles[item[0]] = handle
	# Interactive runs restore the saved layout; the first run starts with the controls panel folded (audit ⑤ ⑦).
	# Headless keeps the layout in memory and the panel open for tests.
	if hud_autohide:
		panel_state_path = world.map_settings_path
		if not restore_panel_state():
			floating_handles[controls_host]._toggle_collapsed()


func is_panel_moved(panel: Control) -> bool:
	return floating_handles.has(panel) and floating_handles[panel].user_moved


func _place_panel(panel: Control, default_position: Vector2) -> void:
	if docked_from.has(panel): # tick_dock owns a docked panel's position
		return
	if not is_panel_moved(panel):
		panel.position = default_position
		return
	var limit := world.get_viewport_rect().size - panel.size
	panel.position = panel.position.clamp(Vector2.ZERO, Vector2(maxf(0.0, limit.x), maxf(0.0, limit.y)))


func toggle_controls_help() -> void:
	if controls_help.visible:
		controls_help.hide()
		if is_instance_valid(focus_before_help) and focus_before_help.is_visible_in_tree():
			focus_before_help.grab_focus()
		focus_before_help = null
		return
	focus_before_help = get_viewport().gui_get_focus_owner()
	if focus_before_help != null:
		focus_before_help.release_focus()
	controls_help.show()
	resize_ui()


func resize_ui() -> void:
	var viewport_size := world.get_viewport_rect().size
	# Right-side panels open below the docked bars.
	var top: float = HUD_DOCK_RULES.panel_top(docked_from.size())
	if world.minimap != null:
		_place_panel(world.minimap, Vector2(12.0, maxf(88.0, viewport_size.y - world.minimap.size.y - 16.0)))
	if controls_host != null:
		controls_host.size = Vector2(minf(290.0, viewport_size.x - 24.0), maxf(180.0, viewport_size.y - top - 16.0))
		_place_panel(controls_host, Vector2(maxf(12.0, viewport_size.x - 306.0), top))
	world.status_label.reset_size()
	if world.monitor_panel != null:
		world.monitor_panel.size = Vector2(minf(390.0, viewport_size.x - 24.0), maxf(180.0, viewport_size.y - top - 16.0))
		_place_panel(world.monitor_panel, Vector2(maxf(12.0, viewport_size.x - 406.0), top))
	if world.overview_panel != null:
		world.overview_panel.size.x = minf(270.0, viewport_size.x - 24.0)
		_place_panel(world.overview_panel, Vector2(12.0, 88.0))
		var overview_visible: bool = viewport_size.x >= 1100.0 and not world.overview.overview_signature.is_empty() and not (floating_handles.has(world.overview_panel) and floating_handles[world.overview_panel].collapsed)
		if panels_before_hide.is_empty():
			world.overview_panel.visible = overview_visible
		else:
			panels_before_hide.overview = overview_visible
	if world.attention_panel != null:
		world.attention_panel.size = Vector2(minf(300.0, viewport_size.x - 24.0), 0.0)
		_place_panel(world.attention_panel, Vector2(12.0, 88.0))
	if controls_help != null:
		controls_help.size = Vector2(minf(470.0, viewport_size.x - 440.0), 0.0)
		_place_panel(controls_help, Vector2(12.0, maxf(16.0, viewport_size.y - controls_help.size.y - 16.0)))


func update_village_panels() -> void:
	if world.minimap != null:
		world.minimap.visible = not world.minimap.ui_collapsed and world.mock_demo.mock_demo_phase.is_empty() and not controls_help.visible
	if world.village_view_mode or not world.mock_demo.mock_demo_phase.is_empty():
		if panels_before_hide.is_empty():
			panels_before_hide = {
				"controls": controls_host.visible,
				"monitor": world.monitor_panel.visible,
				"overview": world.overview_panel.visible,
			}
		controls_host.hide()
		world.monitor_panel.hide()
		world.overview_panel.hide()
	elif not panels_before_hide.is_empty():
		controls_host.visible = panels_before_hide.controls
		world.monitor_panel.visible = panels_before_hide.monitor
		world.overview_panel.visible = panels_before_hide.overview and not world.overview.overview_signature.is_empty()
		panels_before_hide.clear()
		world.overview.refresh_monitor()
