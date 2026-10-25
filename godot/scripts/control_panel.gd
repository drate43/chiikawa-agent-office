extends Node

# Builds and lays out the side panels (controls, monitor, overview, attention, F1 help) and toggles
# their visibility for H viewing mode. Widgets other modules share (monitor_panel, overview_panel,
# attention_panel, agent_select, ...) stay on the world; this node owns the controls host/panel and F1 help.
const AGENT_MONITOR := preload("res://scripts/agent_monitor_panel.gd")
var world: Node2D
var controls_host: ScrollContainer
var controls_panel: PanelContainer
var controls_help: PanelContainer
var focus_before_help: Control
var panels_before_hide := {}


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
	var title := Label.new()
	title.text = "MockAgent 상태 선택"
	layout.add_child(title)
	world.agent_select = OptionButton.new()
	world.agent_select.name = "AgentSelect"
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
	add_button.text = "Mock Agent 추가 (최대 10명)"
	add_button.pressed.connect(func() -> void:
		if world.agents.size() < world.MAX_MOCK_AGENTS:
			world.cast.spawn_agent(world.agents.size())
			world.agent_select.add_item("Agent %d" % world.agents.size())
	)
	layout.add_child(add_button)
	var scenario_button := Button.new()
	scenario_button.name = "MockScenario"
	scenario_button.text = "자동 Mock 시나리오 시작/정지"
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
	village_demo_button.text = "Mock 마을 작업 시연 시작/정지"
	village_demo_button.pressed.connect(world.mock_demo.start_mock_village_demo)
	layout.add_child(village_demo_button)
	if OS.is_debug_build():
		var cameo_button := Button.new()
		cameo_button.name = "MomongaGuestDemo"
		cameo_button.text = "개발용 모몽가 방문 시작/정지 (Esc 종료)"
		cameo_button.pressed.connect(func() -> void:
			if is_instance_valid(world.guest_visitors.momonga_guest):
				world.guest_visitors.stop_momonga_guest_demo()
			else:
				world.guest_visitors.start_momonga_guest_demo()
		)
		layout.add_child(cameo_button)
		var shisa_button := Button.new()
		shisa_button.name = "ShisaGuestDemo"
		shisa_button.text = "개발용 시사 산책길 방문 시작/정지 (Esc 종료)"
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
	world.behavior_detail = Label.new()
	world.behavior_detail.name = "BehaviorDetail"
	layout.add_child(world.behavior_detail)
	world.transition_log = Label.new()
	world.transition_log.name = "TransitionLog"
	layout.add_child(world.transition_log)
	var mode_select := OptionButton.new()
	mode_select.name = "AgentMode"
	mode_select.add_item("Live 자동 연결")
	mode_select.add_item("Mock 전용")
	mode_select.item_selected.connect(func(index: int) -> void:
		world.restoration.observed.clear()
		world.riverside.cancel()
		world.district_rest.cancel()
		world.live_mode = index
		if index == 1:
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
		else:
			world.agent_slots.live_records.clear()
			world.live_bridge.socket.close()
		world.agent_slots.refresh_live_list()
	)
	layout.add_child(mode_select)
	if OS.is_debug_build():
		world.map_comparison = OptionButton.new()
		world.map_comparison.name = "DevMapComparison"
		world.map_comparison.add_item("개발 지도: 기본 2560×960")
		world.map_comparison.add_item("개발 지도: 확장 후보 3200×960")
		world.map_comparison.tooltip_text = "Live/Mock 공통 · 직접 선택한 지도는 이 프로젝트에서 재시작 후 복원됩니다."
		world.map_comparison.item_selected.connect(func(index: int) -> void: world.map_switcher.set_map_comparison(index == 1, true))
		layout.add_child(world.map_comparison)
	world.bridge_status_label = Label.new()
	world.bridge_status_label.name = "BridgeStatus"
	world.bridge_status_label.text = "브리지 연결 중: %s" % world.LIVE_BRIDGE.bridge_endpoint()
	layout.add_child(world.bridge_status_label)
	world.live_list_label = Label.new()
	world.live_list_label.name = "LiveSessions"
	world.live_list_label.text = "실제 세션 없음"
	layout.add_child(world.live_list_label)
	var monitor_button := Button.new()
	monitor_button.name = "OpenAgentMonitor"
	monitor_button.text = "에이전트 모니터 열기"
	monitor_button.pressed.connect(func() -> void: world.input_router.select_agent(world.selected_agent))
	layout.add_child(monitor_button)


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
	var attention_scroll := ScrollContainer.new()
	attention_scroll.custom_minimum_size = Vector2(280, 0)
	attention_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	world.attention_panel.add_child(attention_scroll)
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
	var heading := Label.new()
	heading.text = "조작 안내 · F1로 닫기"
	layout.add_child(heading)
	var guide := Label.new()
	guide.name = "Guide"
	guide.add_theme_font_size_override("font_size", 14)
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.text = "T  배정 Live Worker 자동 투어 / 이전 카메라 복원 (10초)\nH  마을 관람 / 패널 복원\n0  배율 초기화 (그룹 해제, 위치·Follow 유지)\nG  같은 Run 배정 캐릭터 그룹 보기 / 이전 카메라 복원\n[ / ]  Live 목록의 이전 / 다음 에이전트\n휠  확대·축소 (UI 위에서는 스크롤)\n가운데 / 오른쪽 드래그  카메라 이동\n미니맵 클릭 / 드래그  원하는 위치로 화면 이동\n캐릭터 클릭  상세 정보 열기\n목록 클릭  상세 + Quick Focus (배정 캐릭터로 이동)\n미배정 Worker는 상세만 표시\n선택한 캐릭터 따라가기  이동 후에도 추적\nWASD / 방향키  수동 조작 가능한 Mock Agent 1만 이동\nV  선택한 에이전트 숨김 / 표시 (Live 목록 행의 눈 아이콘 클릭도 같음)\nF2  선택한 에이전트의 이벤트·애니메이션 디버그 패널\nH·T·G·V·F2·[ / ]는 다른 UI 조작 중에는 제한됩니다.\n[ / ]는 모니터의 Live 목록이 보일 때만 동작합니다."
	layout.add_child(guide)
	# Wrapping updates the minimum height after the container has its final width.
	controls_help.minimum_size_changed.connect(resize_ui.call_deferred)
	controls_help.hide()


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
	if world.minimap != null:
		world.minimap.position = Vector2(12.0, maxf(88.0, viewport_size.y - world.minimap.size.y - 16.0))
	if controls_host != null:
		controls_host.position = Vector2(maxf(12.0, viewport_size.x - 306.0), 16.0)
		controls_host.size = Vector2(minf(290.0, viewport_size.x - 24.0), maxf(180.0, viewport_size.y - 32.0))
	world.status_label.size.x = maxf(140.0, viewport_size.x - 440.0)
	if world.monitor_panel != null:
		world.monitor_panel.position = Vector2(maxf(12.0, viewport_size.x - 406.0), 16.0)
		world.monitor_panel.size = Vector2(minf(390.0, viewport_size.x - 24.0), maxf(180.0, viewport_size.y - 32.0))
	if world.overview_panel != null:
		world.overview_panel.position = Vector2(12.0, 88.0)
		world.overview_panel.size.x = minf(270.0, viewport_size.x - 24.0)
		var overview_visible := viewport_size.x >= 1100.0
		if panels_before_hide.is_empty():
			world.overview_panel.visible = overview_visible
		else:
			panels_before_hide.overview = overview_visible
	if world.attention_panel != null:
		world.attention_panel.position = Vector2(12.0, 88.0)
		world.attention_panel.size = Vector2(minf(300.0, viewport_size.x - 24.0), 0.0)
	if controls_help != null:
		controls_help.size = Vector2(minf(470.0, viewport_size.x - 440.0), 0.0)
		controls_help.position = Vector2(12.0, maxf(88.0, viewport_size.y - controls_help.size.y - 16.0))


func update_village_panels() -> void:
	if world.minimap != null:
		world.minimap.visible = world.mock_demo.mock_demo_phase.is_empty() and not controls_help.visible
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
		world.overview_panel.visible = panels_before_hide.overview
		panels_before_hide.clear()
		world.overview.refresh_monitor()
