extends Node2D

const AGENT_SCENE := preload("res://scenes/mock_agent.tscn")
const CHARACTER_CAST := [
	{"manifest": preload("res://assets/candidates/chiikawa_grass_pull_v1/action_manifest.tres"), "profile": preload("res://assets/candidates/chiikawa_grass_pull_v1/behavior_profile.tres"), "walk": preload("res://assets/candidates/chiikawa_agy_motion_poc/chiikawa_walk_8dir.res"), "speed": 110.0},
	{"manifest": preload("res://assets/candidates/hachiware_actions_v2/action_manifest.tres"), "profile": preload("res://assets/candidates/hachiware_actions_v2/behavior_profile.tres"), "walk": preload("res://assets/candidates/hachiware_actions_v2/walk_placeholder.res"), "speed": 125.0},
	{"manifest": preload("res://assets/candidates/usagi_actions_v3/action_manifest.tres"), "profile": preload("res://assets/candidates/usagi_actions_v3/behavior_profile.tres"), "walk": preload("res://assets/candidates/usagi_actions_v3/walk_placeholder.res"), "speed": 155.0},
]
const LIVE_BRIDGE := preload("res://scripts/live_agent_bridge.gd")
const BRIDGE_DISCONNECTED_STATUS := "브리지 연결 끊김 · Mock 조작은 계속 가능합니다."
const BEHAVIOR_CONTROLLER := preload("res://scripts/behavior_controller.gd")
const INTERACTION_OBJECT := preload("res://scripts/interaction_object.gd")
const AGENT_REGISTRY := preload("res://scripts/agent_registry.gd")
const AGENT_MONITOR := preload("res://scripts/agent_monitor_panel.gd")
const VILLAGE_ART := preload("res://scripts/village_art.gd")
const VILLAGE_DAY_NIGHT := preload("res://scripts/village_day_night.gd")
const VILLAGE_MINIMAP := preload("res://scripts/village_minimap.gd")
const VILLAGE_PROP := preload("res://scripts/village_prop.gd")
const TEMPORARY_RESIDENT := preload("res://scripts/temporary_resident.gd")
const LAYOUT := preload("res://world/village_layout.tres")
const DISTRICT_CANDIDATE := preload("res://world/village_district_candidate.tres")
const ZONE_ORDER := ["central", "meadow", "forest", "study", "exam", "battle", "rest", "hamlet", "east_trail", "riverside"]
const TOUR_DWELL_SECONDS := 10.0
const BACKGROUND_MAX_FPS := 30
const MAX_MOCK_AGENTS := 10
const SOCIAL_PHASES := ["greet", "acknowledge", "gather", "encourage", "relax"]
const SOCIAL_SECONDS := {"greet": 1.0, "acknowledge": 0.8, "gather": 2.2, "encourage": 1.0, "celebrate": 1.2, "relax": 1.0}
const ZONE_OBJECTS := {"meadow": "Weed", "forest": "GatheringBush", "study": "StudyBook", "exam": "ExamDesk", "battle": "TrainingMonster", "rest": "RestSpot", "central": "RestSpot", "hamlet": "RestSpot"}
const WORLD_SIZE := Vector2i(2560, 960)
const EXPANDED_SIZE := Vector2i(3200, 960)
var world_size := WORLD_SIZE
var expanded_map := false
var pending_existing_map := false
var map_comparison: OptionButton
# user:// is shared by equal project names; scope this preference to this checkout.
# Headless runs (tests) get a per-process suffix so they never read or write the user's saved choices.
var _user_scope := ProjectSettings.globalize_path("res://").sha256_text() + ("_headless_%d" % OS.get_process_id() if DisplayServer.get_name() == "headless" else "")
var map_settings_path := "user://dev_map_%s.cfg" % _user_scope
var house_interior: Node2D
var district_rest: Node2D
var restoration = preload("res://scripts/community_restoration.gd").new()
var restoration_fixture_mode := false
var restoration_save_path := "user://community_restoration_%s" % _user_scope
const TILE_SIZE := 32
const STATES := ["coding", "researching", "planning", "testing", "debugging", "reviewing", "waiting_approval", "unknown", "idle", "completed"]
const STATE_LABELS := ["잡초 뽑기", "자료 채집", "공부", "검정시험 연출", "토벌", "검토", "승인 대기", "상태 미확인", "휴식", "보수 수령"]
const STATE_ZONES := {
	"coding": "meadow",
	"researching": "forest",
	"planning": "study",
	"testing": "exam",
	"debugging": "battle",
	"reviewing": "study",
	"waiting_approval": "rest",
	"unknown": "rest",
	"idle": "rest",
	"completed": "central",
}
const ZONE_NAMES := {
	"central": "생활 광장",
	"meadow": "잡초 뽑기 풀밭",
	"forest": "채집 숲",
	"study": "공부 공간",
	"exam": "검정시험장",
	"battle": "토벌 숲",
	"rest": "휴식 공간",
	"hamlet": "마을 주거지",
	"east_trail": "동쪽 산책길",
	"riverside": "강변 공동 물터",
}
var ZONES: Dictionary = LAYOUT.zones.duplicate(true)
var ZONE_INFO: Dictionary = LAYOUT.zone_info.duplicate(true)
var LINKS: Array = LAYOUT.links.duplicate(true)
var PROP_CANDIDATES: Array = LAYOUT.props

var agents: Array[CharacterBody2D] = []
var controllers: Array[Node] = []
var interactions := {}
var paths: Array[PackedVector2Array] = []
var blocking_props: Array[Vector2] = []
@export_range(0.0, 1.0) var rest_guest_start_phase := 0.55
@export_range(0.0, 1.0) var rest_guest_end_phase := 0.85
@export_range(0.0, 30.0) var rest_guest_fade_seconds := 2.0

var rest_guest: Node2D
var shisa_guest: Node2D
var shisa_demo_elapsed := 0.0
var momonga_guest: Node2D
var momonga_demo_elapsed := 0.0
var momonga_encounter := {}
var momonga_encounter_cooldown := 0.0
var momonga_hidden_labels: Array[Label] = []
var momonga_speech_layout := {}
var riverside: Node2D
var movement_dust: Node2D
var day_night: Node
var minimap: Control
var controls_host: ScrollContainer
var drag_camera := false
var path_graph := AStar2D.new()
var zone_ids := {}
var selected_agent := 0
var actor_keys: Array[String] = []
var registry = AGENT_REGISTRY.new()
var monitor_panel: PanelContainer
var overview_panel: PanelContainer
var overview_rows: VBoxContainer
var overview_signature := ""
var attention_panel: PanelContainer
var attention_rows: VBoxContainer
var attention_signature := ""
var controls_panel: PanelContainer
var controls_help: PanelContainer
var focus_before_help: Control
var follow_selected := false
var focus_tween: Tween
var auto_camera_tour := false
var tour_target_key := ""
var tour_target_slot := -1
var tour_remaining := 0.0
var camera_before_tour := {}
var tour_forced_village_view := false
var foreground_max_fps := -1
var group_camera_run_id := ""
var camera_before_group := {}
var group_camera_fits := true
var companion_indicators := {}
var social_focus_remaining := 0.0
var social_focus_indices: Array[int] = []
var social_focus_returning := false
var monitor_refresh_remaining := 0.0
var live_sessions := {}
var live_records := {}
var orca_runs: Array = []
var orca_workers := {}
var orca_slots := {}
var orca_residents := {}
var orca_completion_elapsed := {}
var orca_connection := "disconnected"
var live_mode := 0
var live_bridge: Node
var live_list_label: Label
var bridge_status_label: Label
var status_before_bridge_disconnect := ""
var agent_labels: Array[Label] = []
var agent_badges: Array[Label] = []
var agent_select: OptionButton
var behavior_detail: Label
var transition_log: Label
var mock_scenario: Array[String] = ["coding", "researching", "planning", "testing", "debugging", "idle"]
var scenario_index := 0
var scenario_remaining := -1.0
var mock_demo_phase := ""
var mock_demo_elapsed := 0.0
var mock_demo_completion_shown := false
var village_view_mode := false
var panels_before_hide := {}
var resident_greeting := {}
var resident_greeting_seen := {}
var social_scene := {}
var social_seen_runs := {}
var social_success_pending := {}
var social_cooldown := 0.0
var social_effects: Array[Label] = []
var social_tweens := {}

@onready var ground: TileMapLayer = $Ground
@onready var navigation_region: NavigationRegion2D = $NavigationRegion2D
@onready var camera: Camera2D = $Camera2D
@onready var status_label: Label = $"../CanvasLayer/Status"


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_enter_background_eco_mode()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_restore_foreground_fps(DisplayServer.get_name() != "headless" and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED)


func _enter_background_eco_mode() -> void:
	if foreground_max_fps >= 0:
		return
	foreground_max_fps = Engine.max_fps
	Engine.max_fps = BACKGROUND_MAX_FPS if foreground_max_fps == 0 else mini(foreground_max_fps, BACKGROUND_MAX_FPS)


func _restore_foreground_fps(minimized: bool) -> void:
	if minimized or foreground_max_fps < 0:
		return
	Engine.max_fps = foreground_max_fps
	foreground_max_fps = -1


func _exit_tree() -> void:
	_restore_foreground_fps(false)


func _ready() -> void:
	restoration.configure(restoration_save_path, restoration_fixture_mode)
	_setup_input()
	_setup_ground()
	_setup_paths()
	_setup_props()
	_setup_navigation()
	_setup_art()
	_setup_zone_labels()
	_setup_interactions()
	movement_dust = preload("res://scripts/village_movement_dust.gd").new()
	movement_dust.name = "MovementDust"
	add_child(movement_dust)
	_setup_day_night()
	riverside = preload("res://scripts/riverside_life.gd").new()
	riverside.world = self
	add_child(riverside)
	riverside.set_process(false)
	district_rest = preload("res://scripts/riverside_life.gd").new()
	district_rest.world = self
	district_rest.zone_name = "outer_living"
	district_rest.is_rest_place = true
	add_child(district_rest)
	district_rest.set_process(false)
	district_rest.visible = false
	house_interior = preload("res://scripts/village_house_interior.gd").new()
	house_interior.world = self
	house_interior.name = "HouseInterior"
	add_child(house_interior)
	_setup_agents()
	_setup_rest_guest()
	_setup_controls()
	_setup_monitor()
	_setup_controls_help()
	minimap = VILLAGE_MINIMAP.new()
	minimap.world = self
	$"../CanvasLayer".add_child(minimap)
	camera.limit_right = world_size.x
	camera.limit_bottom = world_size.y
	camera.position = world_size / 2.0
	get_viewport().size_changed.connect(_resize_ui)
	_resize_ui()
	live_bridge = LIVE_BRIDGE.new()
	live_bridge.session_update.connect(_on_live_session)
	live_bridge.snapshot_received.connect(_on_live_snapshot)
	live_bridge.orca_snapshot_received.connect(_on_orca_snapshot.bind(true))
	live_bridge.orca_history_received.connect(_on_orca_history)
	live_bridge.connection_changed.connect(_on_bridge_connection)
	add_child(live_bridge)
	status_label.text = "F1: 조작 안내 · H: 마을 보기 · 0: 배율 초기화\n휠: 확대·축소 · 가운데/오른쪽 드래그: 이동"
	status_label.add_theme_color_override("font_color", Color("#304e35"))
	status_label.add_theme_color_override("font_shadow_color", Color("#f8f4dd"))
	status_label.add_theme_constant_override("shadow_offset_x", 1)
	status_label.add_theme_constant_override("shadow_offset_y", 1)
	if OS.is_debug_build():
		var settings := ConfigFile.new()
		if settings.load(map_settings_path) == OK and settings.get_value("village", "map", "base") == "expanded_candidate":
			_apply_map_comparison(true)
	queue_redraw()
	for frame in range(4):
		await get_tree().physics_frame
	monitor_panel.view_mode.item_selected.connect(func(_mode: int) -> void: _update_companion_indicators())
	if not live_sessions.values().has(0) and not orca_slots.values().has(0):
		assign_agent_state(0, "planning")
	if not live_sessions.values().has(1) and not orca_slots.values().has(1):
		assign_agent_state(1, "testing")
	if not live_sessions.values().has(2) and not orca_slots.values().has(2):
		assign_agent_state(2, "planning")


func _process(delta: float) -> void:
	if is_instance_valid(shisa_guest):
		shisa_demo_elapsed += delta
		_update_guest_bob(shisa_guest, shisa_demo_elapsed)
	if is_instance_valid(momonga_guest):
		momonga_demo_elapsed += delta
		_update_guest_bob(momonga_guest, momonga_demo_elapsed)
	if expanded_map and not pending_existing_map:
		_relocate_resident_homes(true)
	riverside._process(delta)
	if expanded_map:
		district_rest._process(delta)
	if pending_existing_map:
		_relocate_resident_homes(false)
		_return_outside_actors()
		if district_rest.visit.is_empty() and _actors_inside_existing():
			_apply_map_comparison(false)
	_tick_momonga_encounter(delta)
	_update_rest_guest()
	_tick_social(delta)
	_tick_resident_greeting(delta)
	_tick_mock_village_demo(delta)
	for key in orca_completion_elapsed.keys():
		if not orca_slots.has(key):
			orca_completion_elapsed.erase(key)
			continue
		var index: int = orca_slots[key]
		var terminal_status := registry.status(key)
		if (terminal_status == "completed" and controllers[index].behavior_state == "Working" and agents[index].task_state == "completed") or terminal_status in ["failed", "interrupted"]:
			orca_completion_elapsed[key] += delta
			if orca_completion_elapsed[key] >= 2.5:
				_release_orca_slot(key)
	if house_interior.room.visible:
		pass
	elif auto_camera_tour:
		_update_auto_camera_tour(delta)
	elif not group_camera_run_id.is_empty():
		_update_group_camera(delta)
	_update_companion_indicators()
	if not house_interior.room.visible and follow_selected and not agents.is_empty() and (focus_tween == null or not focus_tween.is_running()):
		camera.global_position = orca_residents[monitor_panel.selected_key].global_position if orca_residents.has(monitor_panel.selected_key) else agents[selected_agent].global_position
	for index in range(agents.size()):
		if not live_sessions.values().has(index) and not orca_slots.values().has(index):
			registry.upsert_mock(index, controllers[index].agent_activity)
	if scenario_remaining >= 0.0:
		scenario_remaining -= delta
		if scenario_remaining < 0.0:
			for index in range(agents.size()):
				if not live_sessions.values().has(index) and not orca_slots.values().has(index):
					controllers[index].request_activity(mock_scenario[(scenario_index + index) % mock_scenario.size()])
			scenario_index += 1
			scenario_remaining = 9.0
	_update_momonga_speech_labels()
	_refresh_behavior_detail()
	monitor_refresh_remaining -= delta
	if monitor_refresh_remaining <= 0.0 and monitor_panel != null:
		monitor_refresh_remaining = 0.2
		_refresh_monitor()


func _input(event: InputEvent) -> void:
	if house_interior.room.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			house_interior.close()
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
		return
	# F1 must also work while a GUI control has focus or H hides the side panels.
	if event is InputEventKey and event.keycode == KEY_F1:
		if event.pressed and not event.echo:
			_toggle_controls_help()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if house_interior.room.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if controls_help.visible or (focus_owner != null and focus_owner != monitor_panel.agent_list):
			return
		if auto_camera_tour:
			_stop_auto_camera_tour(true)
		else:
			camera_before_tour = {"position": camera.global_position, "zoom": camera.zoom, "follow": follow_selected}
			_exit_group_camera(false)
			if focus_tween != null:
				focus_tween.kill()
			drag_camera = false
			follow_selected = false
			monitor_panel.follow_button.set_pressed_no_signal(false)
			if not village_view_mode:
				village_view_mode = true
				tour_forced_village_view = true
				_update_village_panels()
			auto_camera_tour = true
			_update_auto_camera_tour(0.0)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_G:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if controls_help.visible or (focus_owner != null and focus_owner != monitor_panel.agent_list):
			return
		_stop_auto_camera_tour(false)
		if not group_camera_run_id.is_empty():
			_exit_group_camera(true)
		elif monitor_panel.view_mode.selected == 0:
			var record: Dictionary = registry.records.get(monitor_panel.selected_key, {})
			var run_id := String(record.get("runId", "")).strip_edges()
			if record.get("provider", "") == "orca" and orca_slots.has(monitor_panel.selected_key) and not run_id.is_empty():
				group_camera_run_id = run_id
				if _group_camera_indices().size() >= 2:
					camera_before_group = {"position": camera.global_position, "zoom": camera.zoom, "follow": follow_selected}
					if focus_tween != null:
						focus_tween.kill()
					follow_selected = false
					monitor_panel.follow_button.set_pressed_no_signal(false)
					_update_group_camera()
				else:
					group_camera_run_id = ""
					status_label.text = "그룹 카메라: 같은 Run의 배정 캐릭터가 2명 이상 필요합니다."
			else:
				status_label.text = "그룹 카메라: runId가 확인된 배정 Live Orca Worker를 선택하세요."
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_BRACKETLEFT, KEY_BRACKETRIGHT]:
		if monitor_panel == null or not monitor_panel.visible or monitor_panel.view_mode.selected != 0:
			return
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner != null and focus_owner != monitor_panel.agent_list:
			return
		monitor_panel.select_adjacent_live_agent(-1 if event.keycode == KEY_BRACKETLEFT else 1)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner != null and not focus_owner is ItemList:
			return
		if auto_camera_tour:
			tour_forced_village_view = false
		village_view_mode = not village_view_mode
		_update_village_panels()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and (is_instance_valid(momonga_guest) or is_instance_valid(shisa_guest)):
		stop_shisa_guest_demo()
		stop_momonga_guest_demo()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and not mock_demo_phase.is_empty():
		stop_mock_village_demo()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_0:
		_stop_auto_camera_tour(false)
		_exit_group_camera(false)
		camera.zoom = Vector2.ONE
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var clicked: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
			if expanded_map and not pending_existing_map and Rect2(house_interior.door_position() + Vector2(-48, -112), Vector2(96, 132)).has_point(clicked):
				house_interior.open()
				get_viewport().set_input_as_handled()
			else:
				_select_actor_at(clicked)
		elif event.button_index in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			drag_camera = event.pressed
			if drag_camera:
				_stop_auto_camera_tour(false)
				_exit_group_camera(false)
				if focus_tween != null:
					focus_tween.kill()
				follow_selected = false
				if monitor_panel != null:
					monitor_panel.follow_button.set_pressed_no_signal(false)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_stop_auto_camera_tour(false)
			_exit_group_camera(false)
			var step := 1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12
			var scale_value := clampf(camera.zoom.x * step, 0.8, 1.55)
			camera.zoom = Vector2.ONE * scale_value
	elif event is InputEventMouseMotion and drag_camera:
		camera.position -= event.relative / camera.zoom


func _tour_worker_keys() -> Array[String]:
	var keys: Array[String] = []
	if orca_connection != "connected":
		return keys
	# Current snapshot membership, not retained history or Provider Session IDs.
	for run in orca_runs:
		if typeof(run) != TYPE_DICTIONARY:
			continue
		for worker in run.get("workers", []):
			if typeof(worker) != TYPE_DICTIONARY:
				continue
			var key := "orca:" + String(worker.get("dispatchId", ""))
			if not orca_slots.has(key) or keys.has(key):
				continue
			var index: int = orca_slots[key]
			var record: Dictionary = registry.records.get(key, {})
			if index >= 0 and index < agents.size() and actor_keys[index] == key and record.get("provider", "") == "orca" and record.get("connectionStatus", "") == "connected" and record.get("lifecycle", "") not in ["completed", "failed", "interrupted"]:
				keys.append(key)
	keys.sort_custom(func(a: String, b: String) -> bool: return orca_slots[a] < orca_slots[b])
	return keys


func _stop_auto_camera_tour(restore: bool) -> void:
	if not auto_camera_tour:
		return
	auto_camera_tour = false
	tour_target_key = ""
	tour_target_slot = -1
	tour_remaining = 0.0
	if tour_forced_village_view:
		village_view_mode = false
		_update_village_panels()
	tour_forced_village_view = false
	if restore and not camera_before_tour.is_empty():
		camera.global_position = camera_before_tour.position
		camera.zoom = camera_before_tour.zoom
		follow_selected = camera_before_tour.follow
		monitor_panel.follow_button.set_pressed_no_signal(follow_selected)
	camera_before_tour.clear()
	status_label.text = "자동 투어 종료 · T: 다시 시작"


func _update_auto_camera_tour(delta: float) -> void:
	var keys := _tour_worker_keys()
	if keys.is_empty():
		tour_target_key = ""
		tour_remaining = 0.0
		status_label.text = "자동 투어: 배정 Live Worker 대기 중 · T: 이전 카메라 복원"
		return
	if not keys.has(tour_target_key):
		tour_target_key = keys[0]
		for key in keys:
			if orca_slots[key] >= tour_target_slot:
				tour_target_key = key
				break
		tour_remaining = TOUR_DWELL_SECONDS
	else:
		tour_remaining -= delta
		if tour_remaining <= 0.0:
			tour_target_key = keys[(keys.find(tour_target_key) + 1) % keys.size()]
			tour_remaining = TOUR_DWELL_SECONDS
	tour_target_slot = orca_slots[tour_target_key]
	var screen := _group_world_screen_rect()
	var target_zoom := Vector2.ONE * clampf(camera_before_tour.zoom.x, 0.8, 1.55)
	var target_position: Vector2 = agents[tour_target_slot].global_position + Vector2(0, -48) - (screen.get_center() - get_viewport_rect().size * 0.5) / target_zoom
	var weight := 1.0 - exp(-5.0 * delta)
	camera.zoom = camera.zoom.lerp(target_zoom, weight)
	camera.global_position = camera.global_position.lerp(target_position, weight)
	status_label.text = "자동 투어: %d/%d · %s · T: 이전 카메라 복원" % [keys.find(tour_target_key) + 1, keys.size(), agents[tour_target_slot].behavior_profile.display_name]


func _group_camera_indices() -> Array[int]:
	var indices: Array[int] = []
	for key in orca_slots:
		var index: int = orca_slots[key]
		if registry.records.get(key, {}).get("runId", "") == group_camera_run_id and index >= 0 and index < agents.size() and actor_keys[index] == key and not indices.has(index):
			indices.append(index)
	return indices


func _exit_group_camera(restore: bool) -> void:
	for label in companion_indicators.values():
		label.free()
	companion_indicators.clear()
	social_focus_remaining = 0.0
	social_focus_indices.clear()
	social_focus_returning = false
	if group_camera_run_id.is_empty():
		return
	group_camera_run_id = ""
	if restore and not camera_before_group.is_empty():
		camera.global_position = camera_before_group.position
		camera.zoom = camera_before_group.zoom
		follow_selected = camera_before_group.follow
		monitor_panel.follow_button.set_pressed_no_signal(follow_selected)
	camera_before_group.clear()


func _update_group_camera(delta: float = 0.0) -> void:
	var indices := _group_camera_indices()
	if indices.size() < 2:
		_exit_group_camera(true)
		status_label.text = "그룹 카메라 종료: 같은 Run의 배정 캐릭터가 2명 미만입니다."
		return
	if social_focus_remaining > 0.0:
		for index in social_focus_indices:
			if not indices.has(index) or not _social_available(index):
				social_focus_remaining = 0.0
				break
		social_focus_remaining = maxf(0.0, social_focus_remaining - delta)
		if social_focus_remaining > 0.0:
			indices = social_focus_indices.duplicate()
		else:
			social_focus_indices.clear()
	var bounds := Rect2(agents[indices[0]].global_position, Vector2.ZERO)
	for index in indices:
		bounds = bounds.expand(agents[index].global_position)
	# Include the sprite above its feet and a margin on every side.
	bounds.position -= Vector2(64, 120)
	bounds.size += Vector2(128, 160)
	var screen := _group_world_screen_rect()
	var fit_zoom := minf(screen.size.x / bounds.size.x, screen.size.y / bounds.size.y)
	group_camera_fits = fit_zoom >= 0.8
	# Reserve a little room for social emphasis even when the whole Run is a pair.
	var max_zoom := 1.4 if indices.size() == 2 and social_focus_remaining <= 0.0 else 1.55
	var target_zoom := Vector2.ONE * clampf(fit_zoom, 0.8, max_zoom)
	var target_position := bounds.get_center() - (screen.get_center() - get_viewport_rect().size * 0.5) / target_zoom
	if social_focus_returning:
		var weight := 1.0 - exp(-8.0 * delta)
		camera.zoom = camera.zoom.lerp(target_zoom, weight)
		camera.global_position = camera.global_position.lerp(target_position, weight)
		if social_focus_remaining <= 0.0 and camera.global_position.distance_to(target_position) < 0.1 and camera.zoom.distance_to(target_zoom) < 0.001:
			social_focus_returning = false
	else:
		camera.zoom = target_zoom
		camera.global_position = target_position
	status_label.text = "그룹 카메라: %d명 · G: 이전 카메라 복원" % indices.size() if group_camera_fits else "그룹 카메라: 최소 배율 0.8에서도 모두 담을 수 없습니다."


func _group_world_screen_rect() -> Rect2:
	var screen := Rect2(Vector2(16, 88), get_viewport_rect().size - Vector2(32, 104))
	if monitor_panel.visible:
		screen.size.x = maxf(1.0, monitor_panel.position.x - 16.0 - screen.position.x)
	elif controls_host.visible:
		screen.size.x = maxf(1.0, controls_host.position.x - 16.0 - screen.position.x)
	if overview_panel.visible or attention_panel.visible:
		var left_edge: float = maxf(overview_panel.position.x + overview_panel.size.x if overview_panel.visible else 0.0, attention_panel.position.x + attention_panel.size.x if attention_panel.visible else 0.0) + 16.0
		screen.size.x = maxf(1.0, screen.end.x - left_edge)
		screen.position.x = left_edge
	screen.size = Vector2(maxf(1.0, screen.size.x), maxf(1.0, screen.size.y))
	return screen


func _update_companion_indicators() -> void:
	var eligible := {}
	if not group_camera_run_id.is_empty() and monitor_panel.view_mode.selected == 0:
		for index in _group_camera_indices():
			var key: String = actor_keys[index]
			if registry.records.get(key, {}).get("provider", "") == "orca" and registry.status(key) not in ["completed", "failed", "interrupted"]:
				eligible[key] = index
	for key in companion_indicators.keys():
		if not eligible.has(key):
			companion_indicators[key].free()
			companion_indicators.erase(key)
	if eligible.is_empty():
		return
	# Use the actual camera transform, including Camera2D's world limits.
	camera.force_update_scroll()
	var transform := get_viewport().get_canvas_transform()
	var screen := _group_world_screen_rect()
	if screen.size.x <= 20.0 or screen.size.y <= 20.0:
		for key in eligible:
			if companion_indicators.has(key):
				companion_indicators[key].hide()
		return
	var obstacles: Array[Rect2] = []
	for panel in [controls_help, status_label]:
		if panel.is_visible_in_tree():
			obstacles.append(panel.get_global_rect().grow(4.0))
	for bubble in agent_badges + agent_labels + social_effects:
		if is_instance_valid(bubble) and bubble.is_visible_in_tree():
			obstacles.append(bubble.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, bubble.size))
	for key in eligible:
		var index: int = eligible[key]
		var projected: Vector2 = transform * (agents[index].global_position + Vector2(0, -48))
		var showing: bool = companion_indicators.has(key) and companion_indicators[key].visible
		# Retain visibility until ten pixels inside; new indicators need six outside.
		var inside := screen.grow(-10.0 if showing else 6.0).has_point(projected)
		if inside:
			if companion_indicators.has(key):
				companion_indicators[key].hide()
			continue
		if not companion_indicators.has(key):
			var label := Label.new()
			label.name = "OffscreenCompanion%d" % index
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.add_theme_font_size_override("font_size", 14)
			label.add_theme_color_override("font_color", Color("#fff9e6"))
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#273d31", 0.96)
			style.set_corner_radius_all(6)
			style.set_content_margin_all(6)
			label.add_theme_stylebox_override("normal", style)
			$"../CanvasLayer".add_child(label)
			companion_indicators[key] = label
		var label: Label = companion_indicators[key]
		var direction := projected - screen.get_center()
		var arrows := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
		var arrow: String = arrows[posmod(roundi(direction.angle() / (PI / 4.0)), 8)]
		label.text = "%s %s" % [agents[index].behavior_profile.display_name, arrow]
		label.size = label.get_combined_minimum_size()
		label.show()
		# Pick the nearest edge position that avoids other labels and world bubbles.
		var safe := screen.grow(-6.0)
		var limit := safe.end - label.size
		var ideal := projected.clamp(safe.position, limit)
		var candidates: Array[Vector2] = [Vector2(safe.position.x, ideal.y), Vector2(limit.x, ideal.y), Vector2(ideal.x, safe.position.y), Vector2(ideal.x, limit.y)]
		for y in range(ceili(safe.position.y), floori(limit.y) + 1, 8):
			candidates.append(Vector2(safe.position.x, y))
			candidates.append(Vector2(limit.x, y))
		for x in range(ceili(safe.position.x), floori(limit.x) + 1, 8):
			candidates.append(Vector2(x, safe.position.y))
			candidates.append(Vector2(x, limit.y))
		var best := ideal
		var best_score := INF
		for candidate in candidates:
			var rect := Rect2(candidate, label.size)
			var score := (rect.get_center() - projected).length_squared()
			for obstacle in obstacles:
				if rect.grow(3.0).intersects(obstacle):
					score += 10000000.0
			if score < best_score:
				best_score = score
				best = candidate
		label.position = best
		obstacles.append(label.get_rect())


func _select_actor_at(world_position: Vector2) -> bool:
	var closest := -1
	var distance := 58.0
	for index in range(agents.size()):
		var candidate := agents[index].global_position + Vector2(0, -48)
		var measured := candidate.distance_to(world_position)
		if measured < distance:
			distance = measured
			closest = index
	var resident_key := ""
	for key in orca_residents:
		var measured: float = (orca_residents[key].global_position + Vector2(0, -24)).distance_to(world_position)
		if measured < distance:
			distance = measured
			resident_key = key
	if not resident_key.is_empty():
		controls_host.hide()
		monitor_panel.show_agent(resident_key)
		return true
	if closest < 0:
		return false
	_select_agent(closest)
	return true


func _select_agent(index: int) -> void:
	if index < 0 or index >= agents.size():
		return
	_stop_auto_camera_tour(false)
	_exit_group_camera(false)
	if focus_tween != null:
		focus_tween.kill()
	selected_agent = index
	agent_select.select(index)
	controls_host.hide()
	monitor_panel.show_agent(actor_keys[index])
	if not panels_before_hide.is_empty():
		panels_before_hide.controls = false
		panels_before_hide.monitor = true
		monitor_panel.hide()
	_refresh_monitor()


func _refresh_monitor() -> void:
	if monitor_panel == null:
		return
	_refresh_overview()
	if not monitor_panel.visible:
		return
	var selected_key: String = monitor_panel.selected_key
	var index := actor_keys.find(selected_key)
	if index >= 0:
		monitor_panel.social_reaction = String(social_scene.get("phase", "")) if social_scene.get("indices", []).has(index) else ""
		monitor_panel.refresh(controllers[index].behavior_state, controllers[index].zone_name)
	else:
		monitor_panel.social_reaction = ""
		monitor_panel.refresh()


func _setup_input() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)


func _setup_ground() -> void:
	ground.clear()
	var image := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(64):
			var color := Color("#b3d494") if x < 32 else Color("#b6d697")
			image.set_pixel(x, y, color)
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(image)
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	source.create_tile(Vector2i(0, 0))
	source.create_tile(Vector2i(1, 0))
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	var source_id := tile_set.add_source(source)
	ground.tile_set = tile_set
	for y in range(world_size.y / TILE_SIZE):
		for x in range(world_size.x / TILE_SIZE):
			ground.set_cell(Vector2i(x, y), source_id, Vector2i((x + y) % 2, 0))


func _setup_navigation() -> void:
	var polygon := NavigationPolygon.new()
	polygon.agent_radius = 8.0
	var source := NavigationMeshSourceGeometryData2D.new()
	source.add_traversable_outline(PackedVector2Array([
		Vector2(8, 8), Vector2(world_size.x - 8, 8), Vector2(world_size.x - 8, world_size.y - 8), Vector2(8, world_size.y - 8),
	]))
	for obstacle in blocking_props:
		var hole := PackedVector2Array()
		for vertex in range(12):
			var angle := TAU * float(vertex) / 12.0
			hole.append(obstacle + Vector2(cos(angle), sin(angle)) * 55.0)
		source.add_obstruction_outline(hole)
	NavigationServer2D.bake_from_source_geometry_data(polygon, source)
	navigation_region.navigation_polygon = polygon

func _setup_props() -> void:
	for index in range(PROP_CANDIDATES.size()):
		var item: Array = PROP_CANDIDATES[index]
		var prop = VILLAGE_PROP.new()
		prop.position = item[1]
		prop.configure(item[0], index)
		prop.z_index = 0
		add_child(prop)
		if item[0] in ["tree", "rock"]:
			blocking_props.append(item[1])


func _setup_art() -> void:
	var art = VILLAGE_ART.new()
	art.name = "VillageArt"
	art.z_index = -5
	add_child(art)
	art.configure(ZONES, paths, world_size)

func _setup_paths() -> void:
	paths.clear()
	path_graph.clear()
	zone_ids.clear()
	var next_id := 0
	for zone_name in ZONE_ORDER + (["outer_living"] if expanded_map else []):
		zone_ids[zone_name] = next_id
		path_graph.add_point(next_id, ZONES[zone_name])
		next_id += 1
	for link in LINKS:
		var start: Vector2 = ZONES[link[0]]
		var end: Vector2 = ZONES[link[1]]
		var control: Vector2 = link[2]
		var points := PackedVector2Array()
		var previous_id: int = zone_ids[link[0]]
		for step in range(13):
			var t := float(step) / 12.0
			var point := start * pow(1.0 - t, 2.0) + control * 2.0 * (1.0 - t) * t + end * t * t
			points.append(point)
			if step > 0 and step < 12:
				path_graph.add_point(next_id, point)
				path_graph.connect_points(previous_id, next_id)
				previous_id = next_id
				next_id += 1
		path_graph.connect_points(previous_id, zone_ids[link[1]])
		paths.append(points)


func _setup_zone_labels() -> void:
	for zone_name in ZONE_NAMES:
		var label := Label.new()
		label.text = ZONE_NAMES[zone_name]
		label.position = ZONES[zone_name] + Vector2(-89, 91)
		label.add_theme_font_size_override("font_size", 19)
		label.add_theme_color_override("font_color", Color("#26492e"))
		label.add_theme_color_override("font_shadow_color", Color("#fff9e6"))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		label.z_index = 4
		add_child(label)


func _setup_interactions() -> void:
	for zone_name in ZONE_OBJECTS:
		interactions[zone_name] = []
		for slot in range(int(ZONE_INFO[zone_name]["interactionSlots"])):
			var stand_at: Vector2 = ZONES[zone_name] + Vector2((slot % 5 - 2) * 92, (slot / 5 - 0.5) * 92)
			var object = INTERACTION_OBJECT.new()
			var prop_offset := Vector2(0, -42)
			if ZONE_OBJECTS[zone_name] == "Weed":
				prop_offset = Vector2(42, -20)
			elif ZONE_OBJECTS[zone_name] == "TrainingMonster":
				prop_offset = Vector2(20, 70)
			elif ZONE_OBJECTS[zone_name] in ["StudyBook", "ExamDesk"]:
				prop_offset = Vector2(0, 34)
			object.position = stand_at + prop_offset
			object.configure(ZONE_OBJECTS[zone_name], "%s_%02d" % [zone_name, slot], stand_at)
			if zone_name == "forest" and slot == 0:
				object.regrow_seconds = object.FORAGING_REGROW_SECONDS
			elif zone_name == "battle" and slot == 0:
				object.regrow_seconds = object.HUNTING_RESPAWN_SECONDS
			elif zone_name == "meadow":
				object.regrow_seconds = object.WEED_REGROW_SECONDS
			if object.regrow_seconds > 0.0:
				object.resource_available.connect(_on_resource_available)
			object.show_when_available = slot < 3
			object.visible = object.show_when_available
			object.cycle_completed.connect(_on_interaction_cycle)
			object.z_index = 0
			add_child(object)
			interactions[zone_name].append(object)

	var target = interactions.battle[0]
	var partner = INTERACTION_OBJECT.new()
	partner.position = target.position
	partner.configure("TrainingMonster", "battle_partner", target.action_position + Vector2(-100, 0))
	partner.regrow_seconds = target.HUNTING_RESPAWN_SECONDS
	partner.hunting_target = target
	target.hunting_points = [target, partner]
	partner.hunting_points = target.hunting_points
	partner.cycle_completed.connect(_on_interaction_cycle)
	partner.resource_available.connect(_on_resource_available)
	add_child(partner)
	interactions.battle.append(partner)


func _setup_day_night() -> void:
	var environment_items: Array[CanvasItem] = [ground, movement_dust]
	for child in get_children():
		if child.get_script() in [VILLAGE_ART, VILLAGE_PROP, INTERACTION_OBJECT]:
			environment_items.append(child)
	day_night = VILLAGE_DAY_NIGHT.new()
	day_night.name = "DayNight"
	# Resolve game time before the world samples the guest visibility.
	day_night.process_priority = -1
	add_child(day_night)
	day_night.configure(environment_items)


func _setup_agents() -> void:
	for index in range(CHARACTER_CAST.size()):
		_spawn_agent(index)


func _setup_rest_guest(candidate_path: String = "res://assets/candidates/kurimanju_front_poc/front_reference_S.png") -> void:
	if is_instance_valid(rest_guest):
		_update_rest_guest()
		return
	rest_guest = _create_rest_guest(candidate_path, "KurimanjuGuest", Vector2(-50, 105), "쿠리만쥬")
	_update_rest_guest()


func _create_rest_guest(candidate_path: String, guest_name: String, offset: Vector2, title: String) -> Node2D:
	# Local unapproved still only; never register this world guest as an agent.
	var image_path := ProjectSettings.globalize_path(candidate_path)
	if not FileAccess.file_exists(image_path):
		return null
	var image := Image.load_from_file(image_path)
	if image == null or image.is_empty():
		return null
	var guest := Node2D.new()
	guest.name = guest_name
	guest.position = ZONES["rest"] + offset
	guest.z_index = 1
	add_child(guest)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.position = Vector2(0, -50) # Candidate foot baseline: 114 of 128 pixels.
	guest.add_child(sprite)
	var label := Label.new()
	label.name = "GuestLabel"
	label.text = title + "\n로컬 PoC 게스트 · 미승인"
	label.position.y = -126
	# Fit the rendered two-line text; the two guests stand 190 pixels apart.
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("#664d38"))
	label.add_theme_color_override("font_shadow_color", Color("#fff9e6"))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guest.add_child(label)
	label.size = label.get_combined_minimum_size()
	label.position.x = -label.size.x * 0.5
	return guest


func _update_rest_guest() -> void:
	if not is_instance_valid(rest_guest):
		return
	# A cyclic phase envelope avoids timers/tweens surviving phase jumps.
	var duration := fposmod(rest_guest_end_phase - rest_guest_start_phase, 1.0)
	var elapsed := fposmod(day_night.phase - rest_guest_start_phase, 1.0)
	var alpha := 0.0
	if duration > 0.0 and elapsed < duration:
		var fade := minf(rest_guest_fade_seconds / VILLAGE_DAY_NIGHT.CYCLE_SECONDS, duration * 0.5)
		alpha = 1.0
		if fade > 0.0:
			alpha = smoothstep(0.0, fade, elapsed) * smoothstep(0.0, fade, duration - elapsed)
	if is_instance_valid(momonga_guest):
		alpha = 1.0
	rest_guest.modulate.a = alpha
	rest_guest.visible = alpha > 0.0
	_update_guest_bob(rest_guest, elapsed * VILLAGE_DAY_NIGHT.CYCLE_SECONDS)


func _update_guest_bob(guest: Node2D, elapsed_seconds: float) -> void:
	var sprite: Sprite2D = guest.get_node("Sprite")
	# Whole still only: a subpixel breathing drift, never a fabricated walk.
	sprite.position.y = -50.0
	if guest.visible:
		sprite.position.y += sin(elapsed_seconds * TAU / 6.0) * 0.35


func start_momonga_guest_demo() -> void:
	if not OS.is_debug_build() or is_instance_valid(momonga_guest):
		return
	momonga_guest = _create_rest_guest("res://assets/candidates/momonga_front_poc/front_reference_S.png", "MomongaGuest", Vector2(140, 105), "모몽가")
	momonga_demo_elapsed = 0.0
	_update_rest_guest()


func stop_momonga_guest_demo() -> void:
	if momonga_encounter.get("guest") == momonga_guest:
		_end_momonga_encounter(true)
	if is_instance_valid(momonga_guest):
		momonga_guest.queue_free()
	momonga_guest = null
	_update_rest_guest()


# Both debug visitors share the existing encounter slot and its cancellation hooks.
func start_shisa_guest_demo() -> void:
	if not OS.is_debug_build() or is_instance_valid(shisa_guest):
		return
	shisa_guest = _create_rest_guest("res://assets/candidates/shisa_front_poc/official_front_S.png", "ShisaGuest", ZONES["east_trail"] - ZONES["rest"] + Vector2(0, 40), "시사")
	shisa_demo_elapsed = 0.0


func stop_shisa_guest_demo() -> void:
	if momonga_encounter.get("guest") == shisa_guest:
		_end_momonga_encounter(true)
	if is_instance_valid(shisa_guest):
		shisa_guest.queue_free()
	shisa_guest = null


func _encounter_guest() -> Node2D:
	if not momonga_encounter.is_empty():
		var guest = momonga_encounter.get("guest")
		return guest if is_instance_valid(guest) else null
	if is_instance_valid(shisa_guest) and not shisa_guest.is_queued_for_deletion():
		return shisa_guest
	return momonga_guest


# Only Codex currently emits an explicit idle event. Orca status and Claude Stop
# do not establish idle; retain their existing neutral visuals without visiting.
func _confirmed_live_npc_idle(index: int) -> bool:
	var key: String = actor_keys[index]
	var record: Dictionary = registry.records.get(key, {})
	return live_mode != 1 and live_sessions.get(key, -1) == index and record.get("provider") == "codex" and record.get("currentActivity") == "idle" and record.get("lastEvent") == "session_idle" and record.get("lifecycle") == "waiting" and record.get("connected", false) and record.get("connectionStatus") == "connected"


func _momonga_encounter_available(index: int = 0) -> bool:
	if (riverside != null and not riverside.visit.is_empty()) or (district_rest != null and not district_rest.visit.is_empty()):
		return false
	var guest := _encounter_guest()
	if index < 0 or index >= agents.size() or not is_instance_valid(guest) or guest.is_queued_for_deletion() or not guest.is_visible_in_tree():
		return false
	var actor = agents[index]
	var controller = controllers[index]
	var key: String = actor_keys[index]
	var record: Dictionary = registry.records.get(key, {})
	var mock_demo: bool = live_mode == 1 and record.get("provider") == "mock" and index == 0
	if not mock_demo and not _confirmed_live_npc_idle(index):
		return false
	if not momonga_encounter.is_empty() and momonga_encounter.get("key") != key:
		return false
	if not social_scene.is_empty() or not resident_greeting.is_empty() or not mock_demo_phase.is_empty():
		return false
	if controller.agent_activity not in ["idle", "unknown"] or not controller.pending_activity.is_empty() or controller.behavior_state != "Resting" or actor.task_state != "idle":
		return false
	if registry.status(key) in ["waiting_approval", "disconnected", "failed", "interrupted"] or record.get("orcaRequiresAction", false):
		return false
	if actor.controlled and Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO:
		return false
	return true


func _tick_momonga_encounter(delta: float) -> void:
	momonga_encounter_cooldown = maxf(0.0, momonga_encounter_cooldown - delta)
	var index: int = momonga_encounter.get("index", -1)
	if momonga_encounter.is_empty():
		for candidate in range(agents.size()):
			if _momonga_encounter_available(candidate) and agents[candidate].route.is_empty() and agents[candidate].reaction_kind.is_empty() and agents[candidate].social_destination == Vector2.INF:
				index = candidate
				break
	if not _momonga_encounter_available(index):
		_end_momonga_encounter()
		return
	var actor = agents[index]
	if momonga_encounter.is_empty():
		if momonga_encounter_cooldown > 0.0 or not actor.route.is_empty() or not actor.reaction_kind.is_empty() or actor.social_destination != Vector2.INF:
			return
		var guest := _encounter_guest()
		var destination: Vector2 = guest.position + Vector2(-140 if guest == shisa_guest else -90, 0)
		var route := path_graph.get_point_path(path_graph.get_closest_point(actor.position), path_graph.get_closest_point(destination))
		route.append(destination)
		# Release the old rest reservation; normal idle navigation restores it afterward.
		controllers[index].clear_assignment()
		momonga_encounter = {"index": index, "key": actor_keys[index], "live": _confirmed_live_npc_idle(index), "phase": "approach", "remaining": 60.0, "destination": destination, "guest": guest, "origin": actor.position}
		actor.assign_task("idle", route)
		return
	momonga_encounter.remaining -= delta
	if momonga_encounter.phase == "approach":
		if actor.route.is_empty():
			if actor.position.distance_to(momonga_encounter.destination) > 20.0:
				_end_momonga_encounter(true)
				return
			momonga_encounter.phase = "greet"
			momonga_encounter.remaining = 1.0
			actor.face_toward(_encounter_guest().position)
			actor.show_reaction("social_greet")
			social_effects[index].text = "인사 (게임 연출)"
	elif momonga_encounter.phase == "greet" and momonga_encounter.remaining <= 0.0:
		momonga_encounter.phase = "reply"
		momonga_encounter.remaining = 0.8
		social_effects[index].text = "시사 화답 (게임 연출)" if _encounter_guest() == shisa_guest else "모몽가 화답 (게임 연출)"
	elif momonga_encounter.phase == "reply":
		# Tiny whole-still reply, without editing pixels or implying a walk sheet.
		_encounter_guest().get_node("Sprite").position.y -= sin(clampf((0.8 - momonga_encounter.remaining) / 0.8, 0.0, 1.0) * PI) * 1.5
		if momonga_encounter.remaining <= 0.0:
			if _encounter_guest() == shisa_guest or momonga_encounter.get("live", false):
				# Return to the neutral activity's actual departure point before reserving rest.
				momonga_encounter.phase = "return"
				momonga_encounter.remaining = 60.0
				actor.clear_reaction()
				social_effects[index].text = ""
				var origin: Vector2 = momonga_encounter.origin
				var route := path_graph.get_point_path(path_graph.get_closest_point(actor.position), path_graph.get_closest_point(origin))
				route.append(origin)
				actor.assign_task("idle", route)
			else:
				_end_momonga_encounter(true)
	elif momonga_encounter.phase == "return" and actor.route.is_empty():
		_end_momonga_encounter(true)
	if not momonga_encounter.is_empty() and momonga_encounter.remaining <= 0.0 and momonga_encounter.phase in ["approach", "return"]:
		_end_momonga_encounter(true)
	_update_momonga_speech_labels()


func _end_momonga_encounter(resume_idle: bool = false) -> void:
	if momonga_encounter.is_empty():
		return
	var index: int = momonga_encounter.index
	momonga_encounter.clear()
	momonga_encounter_cooldown = 20.0
	var actor = agents[index]
	if actor.reaction_kind == "social_greet":
		actor.clear_reaction()
	if social_effects[index].text in ["인사 (게임 연출)", "모몽가 화답 (게임 연출)", "시사 화답 (게임 연출)"]:
		social_effects[index].text = ""
	_update_momonga_speech_labels()
	if is_instance_valid(momonga_guest):
		_update_guest_bob(momonga_guest, momonga_demo_elapsed)
	if is_instance_valid(shisa_guest):
		_update_guest_bob(shisa_guest, shisa_demo_elapsed)
	if actor.task_state == "idle" and controllers[index].behavior_state == "Resting":
		actor.route.clear()
		actor.route_index = 0
		actor.velocity = Vector2.ZERO
		if resume_idle and controllers[index].agent_activity in ["idle", "unknown"] and controllers[index].pending_activity.is_empty():
			_route_agent_state(index, "idle")


func _update_momonga_speech_labels() -> void:
	# Restore only labels hidden by this encounter, then remeasure moving actors.
	for label in momonga_hidden_labels:
		if is_instance_valid(label):
			label.show()
	momonga_hidden_labels.clear()
	var index: int = momonga_encounter.get("index", momonga_speech_layout.get("index", 0))
	var speech := social_effects[index]
	if momonga_encounter.get("phase", "") not in ["greet", "reply"]:
		if not momonga_speech_layout.is_empty():
			speech.position = momonga_speech_layout.position
			speech.size = momonga_speech_layout.size
			momonga_speech_layout.clear()
		return
	if momonga_speech_layout.is_empty():
		momonga_speech_layout = {"index": index, "position": speech.position, "size": speech.size}
	# Reuse the existing social Label, centred above the speaker's head.
	speech.size = speech.get_combined_minimum_size()
	speech.position = Vector2(-speech.size.x * 0.5, agent_labels[index].position.y)
	var transform := speech.get_global_transform_with_canvas()
	var bounds: Rect2 = transform * Rect2(Vector2.ZERO, speech.size)
	var viewport := get_viewport_rect().grow(-6.0)
	var clamped := Vector2(clampf(bounds.position.x, viewport.position.x, viewport.end.x - bounds.size.x), clampf(bounds.position.y, viewport.position.y, viewport.end.y - bounds.size.y))
	speech.global_position += transform.basis_xform_inv(clamped - bounds.position)
	bounds = speech.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, speech.size)
	var labels: Array[Label] = agent_labels + agent_badges
	for guest in [rest_guest, momonga_guest, shisa_guest]:
		if is_instance_valid(guest) and not guest.is_queued_for_deletion():
			labels.append(guest.get_node("GuestLabel"))
	for resident in orca_residents.values():
		labels.append(resident.status_label)
		labels.append(resident.greeting_label)
	for label in labels:
		if label.is_visible_in_tree() and bounds.grow(3.0).intersects(label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, label.size)):
			momonga_hidden_labels.append(label)
			label.hide()


func _spawn_agent(index: int) -> void:
	var agent: CharacterBody2D = AGENT_SCENE.instantiate()
	var character: Dictionary = CHARACTER_CAST[index % CHARACTER_CAST.size()]
	agent.action_manifest = character.manifest
	agent.behavior_profile = character.profile
	agent.get_node("Sprite").sprite_frames = character.walk
	agent.name = "Agent%d" % (index + 1)
	agent.position = ZONES["central"] + Vector2(((index % 3) - 1) * 140, 36 + floori(float(index) / 3.0) * 96)
	agent.controlled = index == 0
	add_child(agent)
	agent.ground_motion.connect(movement_dust.record_motion)
	var name_label := Label.new()
	name_label.text = String(agent.behavior_profile.display_name)
	name_label.position = Vector2(-64, -158 if agent.behavior_profile.character_id == "usagi" else -125)
	name_label.size.x = 128.0
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color("#2e4935"))
	name_label.add_theme_color_override("font_shadow_color", Color("#fff9e6"))
	name_label.add_theme_constant_override("shadow_offset_x", 1)
	name_label.add_theme_constant_override("shadow_offset_y", 1)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agent.add_child(name_label)
	agent_labels.append(name_label)
	var badge := Label.new()
	badge.name = "TaskBadge"
	badge.position = name_label.position + Vector2(12, -49)
	badge.size.x = 104.0
	badge.size.y = 39.0
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", Color("#315940"))
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("#fff9e6", 0.94)
	badge_style.border_color = Color("#b1c6a4")
	badge_style.set_border_width_all(1)
	badge_style.set_corner_radius_all(8)
	badge.add_theme_stylebox_override("normal", badge_style)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agent.add_child(badge)
	agent_badges.append(badge)
	var social_effect := Label.new()
	social_effect.name = "SocialEffect"
	social_effect.position = badge.position + Vector2(0, -29)
	social_effect.size.x = 104.0
	social_effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	social_effect.add_theme_font_size_override("font_size", 15)
	social_effect.add_theme_color_override("font_color", Color("#714d83"))
	social_effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agent.add_child(social_effect)
	social_effects.append(social_effect)
	agents.append(agent)
	actor_keys.append(registry.upsert_mock(index))
	registry.records[actor_keys[-1]]["characterName"] = "%s Agent %d" % [name_label.text, index + 1]
	var controller = BEHAVIOR_CONTROLLER.new()
	controller.name = "BehaviorController"
	agent.add_child(controller)
	controller.setup(index, agent)
	agent.behavior_style = controller.style
	agent.move_speed = float(character.speed)
	controller.transition_requested.connect(func(activity: String) -> void: _route_agent_state(index, activity))
	controller.next_action_requested.connect(func(activity: String) -> void: _route_agent_state(index, activity, true))
	controllers.append(controller)


func _setup_controls() -> void:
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
	$"../CanvasLayer".add_child(controls_host)
	panel.custom_minimum_size = Vector2(282, 0)
	controls_host.add_child(panel)
	var layout := VBoxContainer.new()
	panel.add_child(layout)
	var title := Label.new()
	title.text = "MockAgent 상태 선택"
	layout.add_child(title)
	agent_select = OptionButton.new()
	agent_select.name = "AgentSelect"
	for index in range(CHARACTER_CAST.size()):
		agent_select.add_item("Agent %d" % (index + 1))
	layout.add_child(agent_select)
	agent_select.item_selected.connect(func(index: int) -> void:
		_stop_auto_camera_tour(false)
		selected_agent = index
		_refresh_monitor()
	)
	var state_select := OptionButton.new()
	state_select.name = "StateSelect"
	for index in range(STATES.size()):
		state_select.add_item("%s → %s" % [STATES[index], STATE_LABELS[index]])
	layout.add_child(state_select)
	var apply_button := Button.new()
	apply_button.text = "상태 적용"
	apply_button.pressed.connect(func() -> void:
		if not live_sessions.values().has(agent_select.selected):
			controllers[agent_select.selected].request_activity(STATES[state_select.selected])
	)
	layout.add_child(apply_button)
	var add_button := Button.new()
	add_button.name = "AddMockAgent"
	add_button.text = "Mock Agent 추가 (최대 10명)"
	add_button.pressed.connect(func() -> void:
		if agents.size() < MAX_MOCK_AGENTS:
			_spawn_agent(agents.size())
			agent_select.add_item("Agent %d" % agents.size())
	)
	layout.add_child(add_button)
	var scenario_button := Button.new()
	scenario_button.name = "MockScenario"
	scenario_button.text = "자동 Mock 시나리오 시작/정지"
	scenario_button.pressed.connect(func() -> void:
		scenario_remaining = -1.0 if scenario_remaining >= 0.0 else 0.0
	)
	layout.add_child(scenario_button)
	var social_button := Button.new()
	social_button.name = "MockSocialDemo"
	social_button.text = "Mock 세 친구 소셜 데모"
	social_button.pressed.connect(start_mock_social_demo)
	layout.add_child(social_button)
	var village_demo_button := Button.new()
	village_demo_button.name = "MockVillageDemo"
	village_demo_button.text = "Mock 마을 작업 시연 시작/정지"
	village_demo_button.pressed.connect(start_mock_village_demo)
	layout.add_child(village_demo_button)
	if OS.is_debug_build():
		var cameo_button := Button.new()
		cameo_button.name = "MomongaGuestDemo"
		cameo_button.text = "개발용 모몽가 방문 시작/정지 (Esc 종료)"
		cameo_button.pressed.connect(func() -> void:
			if is_instance_valid(momonga_guest):
				stop_momonga_guest_demo()
			else:
				start_momonga_guest_demo()
		)
		layout.add_child(cameo_button)
		var shisa_button := Button.new()
		shisa_button.name = "ShisaGuestDemo"
		shisa_button.text = "개발용 시사 산책길 방문 시작/정지 (Esc 종료)"
		shisa_button.pressed.connect(func() -> void:
			if is_instance_valid(shisa_guest):
				stop_shisa_guest_demo()
			else:
				start_shisa_guest_demo()
		)
		layout.add_child(shisa_button)
	var hint := Label.new()
	hint.text = "도착하면 작업 오브젝트와 상호작용합니다."
	layout.add_child(hint)
	behavior_detail = Label.new()
	behavior_detail.name = "BehaviorDetail"
	layout.add_child(behavior_detail)
	transition_log = Label.new()
	transition_log.name = "TransitionLog"
	layout.add_child(transition_log)
	var mode_select := OptionButton.new()
	mode_select.name = "AgentMode"
	mode_select.add_item("Live 자동 연결")
	mode_select.add_item("Mock 전용")
	mode_select.item_selected.connect(func(index: int) -> void:
		restoration.observed.clear()
		riverside.cancel()
		district_rest.cancel()
		live_mode = index
		if index == 1:
			for key in live_records.keys():
				registry.mark_disconnected(key)
				_release_live_session(key)
			for key in orca_slots.keys():
				_release_orca_slot(key)
			for key in orca_residents.keys():
				house_interior.exit(key)
				orca_residents[key].set_foraging(false)
				orca_residents[key].queue_free()
				orca_residents.erase(key)
		else:
			live_records.clear()
			live_bridge.socket.close()
		_refresh_live_list()
	)
	layout.add_child(mode_select)
	if OS.is_debug_build():
		map_comparison = OptionButton.new()
		map_comparison.name = "DevMapComparison"
		map_comparison.add_item("개발 지도: 기본 2560×960")
		map_comparison.add_item("개발 지도: 확장 후보 3200×960")
		map_comparison.tooltip_text = "Live/Mock 공통 · 직접 선택한 지도는 이 프로젝트에서 재시작 후 복원됩니다."
		map_comparison.item_selected.connect(func(index: int) -> void: set_map_comparison(index == 1, true))
		layout.add_child(map_comparison)
	bridge_status_label = Label.new()
	bridge_status_label.name = "BridgeStatus"
	bridge_status_label.text = "브리지 연결 중: %s" % LIVE_BRIDGE.bridge_endpoint()
	layout.add_child(bridge_status_label)
	live_list_label = Label.new()
	live_list_label.name = "LiveSessions"
	live_list_label.text = "실제 세션 없음"
	layout.add_child(live_list_label)
	var monitor_button := Button.new()
	monitor_button.name = "OpenAgentMonitor"
	monitor_button.text = "에이전트 모니터 열기"
	monitor_button.pressed.connect(func() -> void: _select_agent(selected_agent))
	layout.add_child(monitor_button)


func _setup_monitor() -> void:
	overview_panel = PanelContainer.new()
	overview_panel.name = "AgentOverview"
	var overview_style := StyleBoxFlat.new()
	overview_style.bg_color = Color("#fff9eb", 0.92)
	overview_style.border_color = Color("#a8c991")
	overview_style.set_border_width_all(1)
	overview_style.set_corner_radius_all(10)
	overview_style.set_content_margin_all(8)
	overview_panel.add_theme_stylebox_override("panel", overview_style)
	$"../CanvasLayer".add_child(overview_panel)
	var overview_layout := VBoxContainer.new()
	overview_panel.add_child(overview_layout)
	var heading := Label.new()
	heading.text = "에이전트 작업 현황"
	heading.add_theme_color_override("font_color", Color("#304e35"))
	overview_layout.add_child(heading)
	var overview_scroll := ScrollContainer.new()
	overview_scroll.custom_minimum_size = Vector2(250, 180)
	overview_layout.add_child(overview_scroll)
	overview_rows = VBoxContainer.new()
	overview_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overview_scroll.add_child(overview_rows)
	attention_panel = PanelContainer.new()
	attention_panel.name = "AgentAttentionNotice"
	var attention_style := StyleBoxFlat.new()
	attention_style.bg_color = Color("#fff9e6", 0.96)
	attention_style.border_color = Color("#c9934d")
	attention_style.set_border_width_all(1)
	attention_style.set_corner_radius_all(8)
	attention_style.set_content_margin_all(6)
	attention_panel.add_theme_stylebox_override("panel", attention_style)
	$"../CanvasLayer".add_child(attention_panel)
	var attention_scroll := ScrollContainer.new()
	attention_scroll.custom_minimum_size = Vector2(280, 0)
	attention_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	attention_panel.add_child(attention_scroll)
	attention_rows = VBoxContainer.new()
	attention_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attention_scroll.add_child(attention_rows)
	attention_panel.hide()
	monitor_panel = AGENT_MONITOR.new()
	monitor_panel.registry = registry
	$"../CanvasLayer".add_child(monitor_panel)
	monitor_panel.hide()
	monitor_panel.closed.connect(func() -> void:
		monitor_panel.hide()
		if panels_before_hide.is_empty():
			controls_host.show()
		else:
			panels_before_hide.monitor = false
			panels_before_hide.controls = true
	)
	monitor_panel.agent_selected.connect(func(key: String) -> void:
		_stop_auto_camera_tour(false)
		_exit_group_camera(false)
		var index := actor_keys.find(key)
		if focus_tween != null:
			focus_tween.kill()
		if index >= 0:
			selected_agent = index
			agent_select.select(index)
			focus_tween = create_tween()
			focus_tween.tween_property(camera, "global_position", agents[index].global_position, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		elif orca_residents.has(key):
			follow_selected = false
			monitor_panel.follow_button.set_pressed_no_signal(false)
			focus_tween = create_tween()
			focus_tween.tween_property(camera, "global_position", orca_residents[key].global_position, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		elif follow_selected:
			follow_selected = false
			monitor_panel.follow_button.set_pressed_no_signal(false)
		_refresh_monitor()
	)
	monitor_panel.follow_changed.connect(func(enabled: bool) -> void:
		_stop_auto_camera_tour(false)
		_exit_group_camera(false)
		follow_selected = enabled
	)
	_refresh_overview()


func _setup_controls_help() -> void:
	controls_help = PanelContainer.new()
	controls_help.name = "ControlsHelp"
	var help_style: StyleBoxFlat = controls_panel.get_theme_stylebox("panel").duplicate()
	help_style.bg_color = Color("#273d31", 0.90)
	controls_help.add_theme_stylebox_override("panel", help_style)
	controls_help.mouse_filter = Control.MOUSE_FILTER_STOP
	controls_help.mouse_force_pass_scroll_events = false
	$"../CanvasLayer".add_child(controls_help)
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
	guide.text = "T  배정 Live Worker 자동 투어 / 이전 카메라 복원 (10초)\nH  마을 관람 / 패널 복원\n0  배율 초기화 (그룹 해제, 위치·Follow 유지)\nG  같은 Run 배정 캐릭터 그룹 보기 / 이전 카메라 복원\n[ / ]  Live 목록의 이전 / 다음 에이전트\n휠  확대·축소 (UI 위에서는 스크롤)\n가운데 / 오른쪽 드래그  카메라 이동\n캐릭터 클릭  상세 정보 열기\n목록 클릭  상세 + Quick Focus (배정 캐릭터로 이동)\n미배정 Worker는 상세만 표시\n선택한 캐릭터 따라가기  이동 후에도 추적\nWASD / 방향키  수동 조작 가능한 Mock Agent 1만 이동\nH·T·G·[ / ]는 다른 UI 조작 중에는 제한됩니다.\n[ / ]는 모니터의 Live 목록이 보일 때만 동작합니다."
	layout.add_child(guide)
	# Wrapping updates the minimum height after the container has its final width.
	controls_help.minimum_size_changed.connect(_resize_ui.call_deferred)
	controls_help.hide()


func _toggle_controls_help() -> void:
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
	_resize_ui()


func _resize_ui() -> void:
	var viewport_size := get_viewport_rect().size
	if minimap != null:
		minimap.position = Vector2(12.0, maxf(88.0, viewport_size.y - minimap.size.y - 16.0))
	if controls_host != null:
		controls_host.position = Vector2(maxf(12.0, viewport_size.x - 306.0), 16.0)
		controls_host.size = Vector2(minf(290.0, viewport_size.x - 24.0), maxf(180.0, viewport_size.y - 32.0))
	status_label.size.x = maxf(140.0, viewport_size.x - 440.0)
	if monitor_panel != null:
		monitor_panel.position = Vector2(maxf(12.0, viewport_size.x - 406.0), 16.0)
		monitor_panel.size = Vector2(minf(390.0, viewport_size.x - 24.0), maxf(180.0, viewport_size.y - 32.0))
	if overview_panel != null:
		overview_panel.position = Vector2(12.0, 88.0)
		overview_panel.size.x = minf(270.0, viewport_size.x - 24.0)
		var overview_visible := viewport_size.x >= 1100.0
		if panels_before_hide.is_empty():
			overview_panel.visible = overview_visible
		else:
			panels_before_hide.overview = overview_visible
	if attention_panel != null:
		attention_panel.position = Vector2(12.0, 88.0)
		attention_panel.size = Vector2(minf(300.0, viewport_size.x - 24.0), 0.0)
	if controls_help != null:
		controls_help.size = Vector2(minf(470.0, viewport_size.x - 440.0), 0.0)
		controls_help.position = Vector2(12.0, maxf(88.0, viewport_size.y - controls_help.size.y - 16.0))


func _update_village_panels() -> void:
	if minimap != null:
		minimap.visible = not village_view_mode and mock_demo_phase.is_empty()
	if village_view_mode or not mock_demo_phase.is_empty():
		if panels_before_hide.is_empty():
			panels_before_hide = {
				"controls": controls_host.visible,
				"monitor": monitor_panel.visible,
				"overview": overview_panel.visible,
			}
		controls_host.hide()
		monitor_panel.hide()
		overview_panel.hide()
	elif not panels_before_hide.is_empty():
		controls_host.visible = panels_before_hide.controls
		monitor_panel.visible = panels_before_hide.monitor
		overview_panel.visible = panels_before_hide.overview
		panels_before_hide.clear()
		_refresh_monitor()


func _refresh_overview() -> void:
	if overview_rows == null:
		return
	_refresh_attention_notice()
	var rows := PackedStringArray()
	var row_indices: Array[int] = []
	for index in range(actor_keys.size()):
		var key := actor_keys[index]
		var record: Dictionary = registry.records.get(key, {})
		if record.is_empty():
			continue
		var progress: Dictionary = record.get("taskProgress", {})
		var title := "" if progress.get("taskTitle") == null else String(progress.get("taskTitle"))
		if title.is_empty():
			title = "시뮬레이션" if record.get("provider") == "mock" else "작업명 미관측"
		var activity := String(progress.get("currentActivity", record.get("currentActivity", "unknown")))
		var blocked := "" if progress.get("blockedReason") == null else String(progress.get("blockedReason"))
		var icon := _activity_icon(activity, registry.status(key), blocked, String(progress.get("lifecycle", "")))
		var provider := String(record.get("provider", ""))
		var row := "%s %s · %s\n%s · %s%s" % [icon, record.get("characterName", "Agent %d" % (index + 1)),
			provider.capitalize(), title, activity, " · 조치 필요" if not blocked.is_empty() else ""]
		rows.append(row)
		row_indices.append(index)
		var state_label := _worker_state_label(record, registry.status(key), activity, blocked)
		var bubble := state_label
		if provider == "orca" and not String(progress.get("taskTitle", "")).is_empty():
			var short_title: String = String(progress.taskTitle)
			bubble += "\n" + (short_title.substr(0, 11) + "…" if short_title.length() > 11 else short_title)
		if agent_badges[index].text != bubble:
			agent_badges[index].text = bubble
	var signature := "|".join(rows)
	if signature == overview_signature:
		return
	overview_signature = signature
	for child in overview_rows.get_children():
		child.queue_free()
	for index in range(rows.size()):
		var button := Button.new()
		button.name = "AgentRow%d" % index
		button.text = rows[index]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 52.0
		button.pressed.connect(_select_agent.bind(row_indices[index]))
		overview_rows.add_child(button)


func _refresh_attention_notice() -> void:
	var notices := PackedStringArray()
	var keys: Array[String] = []
	var record_keys: Array = registry.records.keys()
	record_keys.sort()
	for key in record_keys:
		var record: Dictionary = registry.records[key]
		if record.get("connectionStatus", "connected") != "connected" or record.get("lifecycle", "running") in ["completed", "failed", "interrupted"]:
			continue
		var provider := String(record.get("provider", ""))
		var reason := ""
		if provider == "orca" and bool(record.get("orcaRequiresAction", false)):
			var categories: Array = record.get("orcaAttentionCategories", [])
			if categories.has("question"):
				reason = "질문"
			elif categories.has("approval"):
				reason = "승인"
			elif categories.has("input_required"):
				reason = "입력"
		elif provider in ["claude", "codex"] and record.get("currentActivity") == "waiting_approval":
			if record.get("lastEvent") == "approval":
				reason = "승인"
			elif record.get("lastEvent") == "input_required":
				reason = "입력"
		if reason.is_empty():
			continue
		keys.append(key)
		var identity := "Worker " + String(record.get("dispatchId", record.get("sessionId", key))) if provider == "orca" else provider.capitalize() + " " + String(record.get("sessionId", key))
		notices.append("조치 필요 · %s\n%s" % [reason, identity])
	var signature := "|".join(keys) + "|" + "|".join(notices)
	if signature == attention_signature:
		return
	attention_signature = signature
	for child in attention_rows.get_children():
		attention_rows.remove_child(child)
		child.queue_free()
	attention_panel.visible = not keys.is_empty()
	attention_panel.size.y = minf(148.0, 12.0 + keys.size() * 52.0)
	overview_panel.position.y = 96.0 + attention_panel.size.y if attention_panel.visible else 88.0
	for index in range(keys.size()):
		var button := Button.new()
		button.name = "Attention%d" % index
		button.text = notices[index]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 48.0
		button.pressed.connect(_open_attention.bind(keys[index]))
		attention_rows.add_child(button)


func _open_attention(key: String) -> void:
	if not registry.records.has(key):
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner != null and attention_rows.is_ancestor_of(focus_owner):
		focus_owner.release_focus()
	if village_view_mode:
		village_view_mode = false
		_update_village_panels()
	controls_host.hide()
	monitor_panel.show_agent(key)
	monitor_panel.agent_selected.emit(key)
	if not panels_before_hide.is_empty():
		panels_before_hide.controls = false
		panels_before_hide.monitor = true
		monitor_panel.hide()
	_refresh_monitor()


func _activity_icon(activity: String, status: String, blocked: String, lifecycle: String) -> String:
	if not blocked.is_empty():
		return "❗"
	if lifecycle == "completed":
		return "✓"
	if status == "waiting_approval" or status == "disconnected":
		return "❗"
	match activity:
		"coding": return "🌱"
		"researching": return "🔍"
		"planning": return "📖"
		"testing": return "📝"
		"debugging": return "⚔️"
		"reviewing": return "📖"
	return "·"


func _worker_state_label(record: Dictionary, status: String, activity: String, blocked: String) -> String:
	if record.get("provider") == "mock" and activity == "completed":
		return "Mock 완료"
	if status == "disconnected":
		return "연결 끊김"
	if status == "failed":
		return "오류 발생"
	if status == "interrupted":
		return "작업 중단"
	if status == "completed":
		return "완료"
	if status == "waiting_approval" or record.get("orcaAttentionCategories", []).has("approval"):
		return "승인 필요"
	if not blocked.is_empty():
		return "조치 필요"
	if record.get("lifecycle") == "waiting":
		return "대기 중"
	if record.get("provider") == "orca":
		return "작업 중"
	match activity:
		"planning", "reviewing": return "공부 중"
		"testing": return "시험 중"
		"debugging": return "토벌 중"
		"idle", "unknown": return "대기 중"
	return "작업 중"


func assign_agent_state(agent_index: int, new_state: String) -> void:
	if agent_index < 0 or agent_index >= agents.size() or not STATE_ZONES.has(new_state):
		return
	if new_state not in ["idle", "unknown"] and social_scene.get("indices", []).has(agent_index):
		_end_social()
	if momonga_encounter.get("index", -1) == agent_index and new_state not in ["idle", "unknown"]:
		_end_momonga_encounter()
	if new_state != "idle":
		riverside.cancel_key(actor_keys[agent_index])
		district_rest.cancel_key(actor_keys[agent_index])
	controllers[agent_index].request_activity(new_state, true)


func _route_agent_state(agent_index: int, new_state: String, next_point: bool = false) -> void:
	if agent_index < 0 or agent_index >= agents.size() or not STATE_ZONES.has(new_state):
		return
	if new_state == "idle" and district_rest.owns(actor_keys[agent_index]) and district_rest.eligible(actor_keys[agent_index]):
		return
	if momonga_encounter.get("index", -1) == agent_index:
		_end_momonga_encounter()
	riverside.cancel_key(actor_keys[agent_index])
	district_rest.cancel_key(actor_keys[agent_index])
	if new_state == "idle" and controllers[agent_index].foraged_items == 1 and district_rest._pantry_allowed(agent_index) and not district_rest.pantry_item:
		controllers[agent_index].clear_assignment()
		agents[agent_index].clear_reaction()
		if district_rest.start(actor_keys[agent_index]):
			return
	var agent := agents[agent_index]
	var zone_name: String = STATE_ZONES[new_state]
	var action_point = _find_action_point(zone_name, agent_index, new_state, next_point)
	if action_point == null:
		if zone_name in ["forest", "meadow", "battle"]:
			controllers[agent_index].clear_assignment()
			agent.task_state = new_state
			controllers[agent_index].waiting_for_resource = true
			return
		if not next_point:
			controllers[agent_index].pending_activity = new_state
			controllers[agent_index].aggregation_remaining = 0.5
		return
	action_point.visual_offset = Vector2.ZERO
	action_point.z_index = 0
	if action_point.kind == "Weed":
		var front_action: String = agent.action_animation_for("grass_pull", "S")
		if not front_action.is_empty() and agent.sprite.sprite_frames.has_animation(front_action):
			action_point.visual_offset = action_point.action_position + Vector2(10, 2) - action_point.global_position
			action_point.z_index = 2
		action_point.queue_redraw()
	var from_id := path_graph.get_closest_point(agent.position)
	var target_id: int = zone_ids[zone_name]
	var route := path_graph.get_point_path(from_id, target_id)
	while not route.is_empty() and route[-1].distance_to(ZONES[zone_name]) <= 80.0:
		route.remove_at(route.size() - 1)
	if zone_name == "meadow":
		# Enter each work row from its outer edge so occupied slots do not block the shared center path.
		var bounds: Rect2 = ZONE_INFO[zone_name]["bounds"]
		var lane_y := bounds.position.y - 20.0 if action_point.action_position.y < ZONES[zone_name].y else bounds.end.y + 20.0
		route = PackedVector2Array([Vector2(bounds.end.x - 15.0, lane_y), Vector2(action_point.action_position.x, lane_y)])
	route.append(action_point.action_position)
	controllers[agent_index].begin_navigation(new_state, zone_name, action_point, route)
	if mock_demo_phase.is_empty():
		status_label.text = "F1: 조작 안내 · H: 마을 보기 · 0: 배율 초기화\nAgent %d: %s → %s" % [agent_index + 1, new_state, ZONE_NAMES[zone_name]]


func _find_action_point(zone_name: String, agent_index: int, activity: String, exclude_current: bool = false):
	var slots: Array = interactions[zone_name]
	if zone_name == "battle" and not exclude_current:
		# Prefer the same monster's two real positions before static training props.
		slots = [slots[0], slots[-1]] + slots.slice(1, slots.size() - 1)
	var current = controllers[agent_index].action_point
	if not exclude_current and current != null and slots.has(current) and current.supported_actions.has(activity) and current.reserved_by == agent_index and (current.regrow_seconds <= 0.0 or current.reservation_state == "occupied"):
		return current
	for offset in range(slots.size()):
		var slot = slots[offset if zone_name == "battle" and not exclude_current else (agent_index + offset) % slots.size()]
		if slot == current:
			continue
		if slot.reserve(agent_index, activity):
			return slot
	return null


func _on_interaction_cycle(interaction_id: String) -> void:
	for controller in controllers:
		controller.on_interaction_cycle(interaction_id)
	for controller in controllers:
		if controller.style == "cheerful" and controller.action_point != null:
			for other in controllers:
				if other != controller and other.action_point != null and other.action_point.interaction_id == interaction_id and controller.actor.global_position.distance_to(other.actor.global_position) < 150.0:
					controller.show_cheer()


func _on_resource_available(_interaction_id: String) -> void:
	for index in range(controllers.size()):
		var controller = controllers[index]
		if controller.waiting_for_resource and controller.action_point == null and controller.agent_activity in ["coding", "researching", "debugging"] and controller.pending_activity.is_empty():
			_route_agent_state(index, controller.agent_activity)


func _refresh_behavior_detail() -> void:
	if behavior_detail == null or controllers.is_empty() or selected_agent >= controllers.size():
		return
	var controller = controllers[selected_agent]
	var point: String = "없음" if controller.action_point == null else controller.action_point.interaction_id
	var action_name: String = "exam (게임 검정시험 연출)" if controller.current_action_type == "exam" else controller.current_action_type
	var social := "없음"
	if social_scene.get("indices", []).has(selected_agent):
		social = "%s (게임 연출)" % social_scene.get("phase", "")
	behavior_detail.text = "행동: %s | 장소: %s\n작업: %s | 지점: %s | 재생: %s\n소셜 반응: %s" % [controller.behavior_state, controller.zone_name, action_name, point, controller.current_animation, social]
	transition_log.text = "\n".join(controller.event_log)


func start_mock_social_demo() -> void:
	if agents.size() < 3 or not social_scene.is_empty() or social_cooldown > 0.0:
		return
	for index in range(3):
		if live_sessions.values().has(index) or orca_slots.values().has(index):
			return
	scenario_remaining = -1.0
	for index in range(3):
		agents[index].controlled = false
		controllers[index].clear_assignment()
		controllers[index].agent_activity = "idle"
		registry.upsert_mock(index, "idle")
	_start_social([0, 1, 2], "mock-demo", true)
	status_label.text = "Mock 소셜 데모: 인사 → 모임 → 확인된 Mock 성공 → 휴식"


func start_mock_village_demo() -> void:
	if not mock_demo_phase.is_empty():
		stop_mock_village_demo()
		return
	if agents.size() < 3:
		return
	for index in range(3):
		if live_sessions.values().has(index) or orca_slots.values().has(index):
			return
	scenario_remaining = -1.0
	mock_demo_phase = "work"
	_update_village_panels()
	_end_social()
	social_cooldown = 0.0
	for index in range(3):
		agents[index].controlled = false
		controllers[index].clear_assignment()
		controllers[index].agent_activity = "idle"
		registry.upsert_mock(index, "idle")
	mock_demo_elapsed = 0.0
	for index in range(3):
		assign_agent_state(index, ["coding", "planning", "debugging"][index])
	status_label.text = "Mock 시연: 치이카와 잡초 뽑기 · 하치와레 공부 · 우사기 토벌 (Esc 중단)"


func stop_mock_village_demo() -> void:
	mock_demo_phase = ""
	_end_social()
	agents[0].controlled = true
	_update_village_panels()
	status_label.text = "Mock 마을 작업 시연 정지"


func _tick_mock_village_demo(delta: float) -> void:
	if mock_demo_phase.is_empty():
		return
	mock_demo_elapsed += delta
	if mock_demo_phase == "work":
		var all_working := true
		for index in range(3):
			all_working = all_working and controllers[index].behavior_state in ["Working", "Reacting"] and agents[index].route.is_empty()
		if not all_working or mock_demo_elapsed < 2.0:
			return
		mock_demo_phase = "rest_for_greeting"
		mock_demo_elapsed = 0.0
		for index in range(3):
			controllers[index].dwell_remaining = 0.0
			assign_agent_state(index, "idle")
		status_label.text = "Mock 시연: 세 친구가 인사하러 이동합니다."
	elif mock_demo_phase == "rest_for_greeting":
		for index in range(3):
			if not _social_available(index):
				return
		social_cooldown = 0.0
		_start_social([0, 1, 2], "mock-village-demo")
		if not social_scene.is_empty():
			mock_demo_phase = "greeting"
			status_label.text = "Mock 시연: 세 친구가 인사하고 응원합니다."
	elif mock_demo_phase == "greeting":
		if not social_scene.is_empty():
			return
		mock_demo_phase = "clear_rest"
		mock_demo_elapsed = 0.0
		controllers[0].dwell_remaining = 0.0
		assign_agent_state(0, "coding")
		status_label.text = "Mock 시연: 치이카와가 다시 풀밭으로 향합니다."
	elif mock_demo_phase == "clear_rest":
		if agents[0].global_position.distance_to(agents[1].global_position) < 160.0:
			return
		mock_demo_phase = "exam"
		mock_demo_elapsed = 0.0
		controllers[1].dwell_remaining = 0.0
		assign_agent_state(1, "testing")
		status_label.text = "Mock 시연: 하치와레 검정시험 연출"
	elif mock_demo_phase == "exam":
		if controllers[1].behavior_state != "Working" or agents[1].task_state != "testing":
			return
		controllers[1].apply_verified_test_result("passed", controllers[1].last_test_result_sequence + 1)
		mock_demo_phase = "exam_result"
		mock_demo_elapsed = 0.0
		status_label.text = "Mock 시연: 확인된 Mock 시험 통과"
	elif mock_demo_phase == "exam_result" and mock_demo_elapsed >= 1.0:
		mock_demo_phase = "completion"
		mock_demo_elapsed = 0.0
		mock_demo_completion_shown = false
		controllers[1].dwell_remaining = 0.0
		assign_agent_state(1, "completed")
		status_label.text = "Mock 시연: 확인된 Mock 작업 완료"
	elif mock_demo_phase == "completion" and agents[1].task_state == "completed" and controllers[1].behavior_state == "Working":
		if not mock_demo_completion_shown:
			mock_demo_completion_shown = true
			mock_demo_elapsed = 0.0
		elif mock_demo_elapsed >= 2.0:
			mock_demo_phase = "idle"
			mock_demo_elapsed = 0.0
			for index in range(3):
				controllers[index].dwell_remaining = 0.0
				assign_agent_state(index, "idle")
			status_label.text = "Mock 시연: 세 친구가 휴식 공간으로 돌아갑니다."
	elif mock_demo_phase == "idle":
		for index in range(3):
			if agents[index].task_state != "idle" or not agents[index].route.is_empty() or controllers[index].behavior_state != "Resting":
				return
		mock_demo_phase = ""
		agents[0].controlled = true
		_update_village_panels()
		status_label.text = "Mock 시연 완료: 세 친구가 휴식 중입니다."


func _social_available(index: int) -> bool:
	if index < 0 or index >= mini(3, agents.size()):
		return false
	if district_rest.owns(actor_keys[index]):
		return false
	var controller = controllers[index]
	var record: Dictionary = registry.records.get(actor_keys[index], {})
	return controller.agent_activity in ["idle", "unknown"] and controller.pending_activity.is_empty() and agents[index].task_state == "idle" and agents[index].route.is_empty() and not agents[index].controlled and registry.status(actor_keys[index]) not in ["waiting_approval", "disconnected", "failed", "interrupted"] and record.get("lifecycle") != "waiting"


func _start_social(indices: Array, run_id: String, mock_success: bool = false, celebration_only: bool = false) -> void:
	if not social_scene.is_empty() or social_cooldown > 0.0 or indices.is_empty():
		return
	for index in indices:
		if not _social_available(index):
			return
	_end_momonga_encounter()
	_end_resident_greeting()
	social_scene = {"indices": indices.duplicate(), "run_id": run_id, "mock_success": mock_success,
		"success": celebration_only, "phases": ["celebrate", "relax"] if celebration_only else SOCIAL_PHASES.duplicate(),
		"step": -1, "timer": 0.0, "phase": ""}
	_advance_social()


func _tick_social(delta: float) -> void:
	social_cooldown = maxf(0.0, social_cooldown - delta)
	if social_scene.is_empty():
		if social_cooldown <= 0.0:
			for run_id in social_success_pending.keys():
				var idle_indices := []
				for key in orca_slots:
					var index: int = orca_slots[key]
					if registry.records.get(key, {}).get("runId", "") == run_id and _social_available(index):
						idle_indices.append(index)
				social_success_pending.erase(run_id)
				if not idle_indices.is_empty():
					_start_social(idle_indices.slice(0, 3), run_id, false, true)
				break
		return
	for index in social_scene.indices:
		if not _social_available(index):
			_end_social()
			return
	social_scene.timer -= delta
	if social_scene.timer <= 0.0:
		_advance_social()


func _advance_social() -> void:
	if social_scene.is_empty():
		return
	social_scene.step += 1
	if social_scene.step >= social_scene.phases.size():
		_end_social()
		return
	var phase: String = social_scene.phases[social_scene.step]
	if phase == "relax" and (bool(social_scene.mock_success) or bool(social_scene.success)):
		social_scene.mock_success = false
		social_scene.success = false
		social_success_pending.erase(social_scene.run_id)
		social_scene.phases.insert(social_scene.step, "celebrate")
		phase = "celebrate"
	social_scene.phase = phase
	social_scene.timer = SOCIAL_SECONDS[phase]
	_focus_social_moment(phase)
	var indices: Array = social_scene.indices
	var center := Vector2.ZERO
	for index in indices:
		center += agents[index].global_position
	center /= float(indices.size())
	for order in range(indices.size()):
		var index: int = indices[order]
		var actor = agents[index]
		var style: String = controllers[index].style
		var cue := "…" if style == "cautious" else "♪" if style == "cheerful" else "!"
		var label: String = {"greet": "인사", "acknowledge": "화답", "gather": "모임", "encourage": "응원", "celebrate": "축하", "relax": "휴식"}[phase]
		social_effects[index].text = "%s %s" % [cue, label]
		actor.show_reaction("social_" + phase)
		if social_tweens.has(index):
			social_tweens[index].kill()
		actor.social_lift = 0.0
		if phase == "gather":
			# Keep separate standing spots; collision bodies perform the short approach.
			var target := center + Vector2((order - (indices.size() - 1) / 2.0) * 105.0, 0)
			if actor.global_position.distance_to(target) <= 220.0:
				actor.social_destination = target
		elif phase in ["greet", "acknowledge", "encourage", "celebrate"]:
			actor.face_toward(center + Vector2(0, -30))
			var lift := -3.0 if style == "cautious" else -7.0 if style == "cheerful" else -12.0
			var tween := create_tween()
			tween.tween_property(actor, "social_lift", lift, 0.18 if style == "energetic" else 0.3)
			tween.tween_property(actor, "social_lift", 0.0, 0.25)
			social_tweens[index] = tween
		else:
			actor.social_destination = Vector2.INF


func _focus_social_moment(phase: String) -> void:
	# Explicit tour ownership takes priority over social camera emphasis.
	if auto_camera_tour:
		return
	if phase not in ["greet", "encourage"]:
		return
	var seen: Array = social_scene.get("camera_phases", [])
	if seen.has(phase):
		return
	seen.append(phase)
	social_scene["camera_phases"] = seen
	if group_camera_run_id.is_empty() or social_scene.run_id != group_camera_run_id or social_scene.mock_success or orca_connection != "connected":
		return
	var indices: Array = social_scene.indices
	if indices.size() != 2:
		return
	var assigned := _group_camera_indices()
	for index in indices:
		if not assigned.has(index) or not _social_available(index):
			return
	# Only the existing scene phase starts this timer; snapshots cannot extend it.
	social_focus_indices.assign(indices)
	social_focus_remaining = 1.5
	social_focus_returning = true


func _end_social() -> void:
	social_focus_remaining = 0.0
	social_focus_indices.clear()
	if social_scene.is_empty():
		return
	for index in social_scene.indices:
		agents[index].social_destination = Vector2.INF
		if social_tweens.has(index):
			social_tweens[index].kill()
			social_tweens.erase(index)
		agents[index].social_lift = 0.0
		if agents[index].reaction_kind.begins_with("social_"):
			agents[index].clear_reaction()
		social_effects[index].text = ""
	social_scene.clear()
	social_cooldown = 8.0
	if live_mode == 1 and not live_sessions.values().has(0) and not orca_slots.values().has(0):
		agents[0].controlled = true


func _on_orca_history(history: Dictionary) -> void:
	monitor_panel.set_orca_history(history)


func _on_orca_snapshot(runs: Array, connection: String, live_input: bool = false) -> void:
	if connection != "connected":
		restoration.observed.clear()
		riverside.cancel()
		district_rest.cancel()
	orca_connection = connection
	if connection != "connected":
		_end_momonga_encounter()
		_end_resident_greeting()
		_end_social()
		for key in orca_workers:
			registry.mark_disconnected(key)
		for key in orca_slots:
			var index: int = orca_slots[key]
			controllers[index].clear_assignment()
			agent_labels[index].text = String(agents[index].behavior_profile.display_name)
		for key in orca_residents:
			if not orca_workers.has(key):
				continue
			house_interior.exit(key)
			orca_residents[key].passage_paused = true
			orca_residents[key].set_foraging(false)
			orca_residents[key].set_strolling(false)
			orca_residents[key].route = PackedVector2Array()
			orca_residents[key].status_label.text = "임시 주민 · 연결 끊김"
		monitor_panel.set_orca_runs(orca_runs, connection)
		_refresh_monitor()
		return
	orca_runs = runs
	if live_input != restoration_fixture_mode:
		restoration.retain_present(runs)
	for run in runs:
		if typeof(run) != TYPE_DICTIONARY:
			continue
		var task_titles := {}
		for task in run.get("tasks", []):
			if typeof(task) == TYPE_DICTIONARY:
				task_titles[String(task.get("id", ""))] = String(task.get("title", ""))
		var run_workers: Array = run.get("workers", [])
		var run_worker_ids := {}
		for item in run_workers:
			if typeof(item) == TYPE_DICTIONARY:
				run_worker_ids[String(item.get("dispatchId", ""))] = true
		for worker in run_workers:
			if typeof(worker) != TYPE_DICTIONARY:
				continue
			var dispatch_id := String(worker.get("dispatchId", ""))
			if dispatch_id.is_empty():
				continue
			var key := "orca:" + dispatch_id
			var previous: Dictionary = registry.records.get(key, {})
			var worker_state := String(worker.get("workerState", "unknown"))
			var outcome := String(worker.get("outcome", "unknown"))
			var requires_action: bool = bool(worker.get("requiresAction", false))
			var attention_categories: Array = worker.get("attentionCategories", [])
			var worker_waiting := worker_state == "blocked" or (requires_action and (attention_categories.has("question") or attention_categories.has("approval") or attention_categories.has("input_required")))
			var lifecycle := "completed" if outcome == "succeeded" else "failed" if outcome == "failed" or worker_state == "failed" else "interrupted" if outcome in ["stopped", "abandoned", "cancelled"] or worker_state in ["stopped", "abandoned", "cancelled"] else "waiting" if worker_waiting else "running"
			if previous.get("lifecycle", "") in ["completed", "failed", "interrupted"] and lifecycle != previous.get("lifecycle"):
				continue
			var activity := String(worker.get("activity", "unknown"))
			if not STATE_ZONES.has(activity) or activity == "completed":
				activity = "unknown"
			var signature := "%s|%s|%s|%s|%s|%s" % [worker_state, worker.get("dispatchStatus", ""), outcome, activity, requires_action, worker.get("attentionCategories", [])]
			var changed: bool = previous.is_empty() or previous.get("orcaSignature", "") != signature or previous.get("connectionStatus") == "disconnected"
			var sequence := int(previous.get("eventSequence", 0)) + (1 if changed else 0)
			var last_event_at := float(worker.get("lastEventAt", 0.0)) if typeof(worker.get("lastEventAt")) in [TYPE_INT, TYPE_FLOAT] else 0.0
			var event := "worker_completed" if lifecycle == "completed" else "worker_failed" if lifecycle == "failed" else "worker_interrupted" if lifecycle == "interrupted" else "worker_blocked" if lifecycle == "waiting" else "worker_started" if previous.is_empty() else "worker_activity"
			var task_id := String(worker.get("taskId", ""))
			var parent_id := String(worker.get("parentDispatchId")) if typeof(worker.get("parentDispatchId")) == TYPE_STRING else ""
			var run_id := String(run.get("id", ""))
			var confirmed_child: bool = not run_id.is_empty() and not parent_id.is_empty() and parent_id != dispatch_id and (run_worker_ids.has(parent_id) or (previous.get("worldRole") == "resident" and previous.get("runId") == run_id and previous.get("parentAgentId") == parent_id))
			var session := {"key": key, "provider": "orca", "sessionId": dispatch_id,
				"agentId": dispatch_id, "parentAgentId": parent_id if confirmed_child else "",
				"worldRole": "resident" if confirmed_child else "worker",
				"projectName": "Orca", "taskTitle": task_titles.get(task_id, ""),
				"runId": String(run.get("id", "")), "orcaTaskId": task_id, "dispatchId": dispatch_id,
				"providerSessionId": String(worker.get("sessionId", "")), "orcaSignature": signature,
				"orcaOutcome": outcome, "orcaWorkerState": worker_state,
				"orcaRequiresAction": requires_action, "orcaAttentionCategories": worker.get("attentionCategories", []),
				"state": activity, "currentActivity": activity, "lifecycle": lifecycle,
				"connected": true, "connectionStatus": "connected", "lastEvent": event,
				"lastEventAt": last_event_at, "eventSequence": sequence}
			registry.upsert_live(session)
			if changed and live_mode == 0 and live_input != restoration_fixture_mode:
				restoration.observe(worker)
				district_rest.rest_point.visible = restoration.is_open()
				district_rest.queue_redraw()
			if riverside.owns(key) and not riverside.eligible(key):
				riverside.cancel_key(key)
			if district_rest.owns(key) and not district_rest.eligible(key):
				district_rest.cancel_key(key)
			if key in [resident_greeting.get("child", ""), resident_greeting.get("parent", "")] and not _resident_greeting_neutral(key):
				_end_resident_greeting()
			if worker_waiting:
				registry.records[key]["taskProgress"]["blockedReason"] = "Orca 조치 필요: " + str(worker.get("attentionCategories", []))
			orca_workers[key] = worker
			if live_mode == 1:
				continue
			if confirmed_child:
				if orca_slots.has(key):
					if social_scene.get("indices", []).has(orca_slots[key]):
						_end_social()
					_release_orca_slot(key)
				_update_orca_resident(key, lifecycle, activity)
				continue
			if orca_slots.has(key):
				var index: int = orca_slots[key]
				agent_labels[index].text = String(agents[index].behavior_profile.display_name)
				if lifecycle == "completed" and previous.get("lifecycle") != "completed":
					social_success_pending[String(run.get("id", ""))] = true
					if social_scene.get("run_id", "") == String(run.get("id", "")):
						social_scene.success = true
				if lifecycle == "completed" and previous.get("lifecycle") != "completed":
					orca_completion_elapsed[key] = 0.0
					assign_agent_state(index, "completed")
				elif lifecycle in ["failed", "interrupted"]:
					if previous.get("lifecycle") != lifecycle:
						orca_completion_elapsed[key] = 0.0
						controllers[index].clear_assignment()
				elif lifecycle == "waiting":
					if controllers[index].zone_name != "rest":
						controllers[index].clear_assignment()
					assign_agent_state(index, "idle")
				elif lifecycle == "running" and controllers[index].agent_activity != (activity if activity != "unknown" else "idle"):
					assign_agent_state(index, activity if activity != "unknown" else "idle")
				elif lifecycle == "running" and activity in ["unknown", "idle", "waiting_approval"] and controllers[index].zone_name != "rest":
					controllers[index].clear_assignment()
					assign_agent_state(index, "idle" if activity == "unknown" else activity)
				continue
			if lifecycle != "running":
				continue
			var has_provider_actor := false
			for live_key in live_sessions:
				if live_records.get(live_key, {}).get("provider", "") == worker.get("agent", ""):
					has_provider_actor = true
					break
			if has_provider_actor:
				continue
			var index := 0
			while index < mini(CHARACTER_CAST.size(), agents.size()) and (live_sessions.values().has(index) or orca_slots.values().has(index)):
				index += 1
			if index >= mini(CHARACTER_CAST.size(), agents.size()):
				continue
			if monitor_panel.selected_key == actor_keys[index]:
				monitor_panel.selected_key = key
			riverside.cancel_key(actor_keys[index])
			district_rest.cancel_key(actor_keys[index])
			registry.records.erase(actor_keys[index])
			orca_slots[key] = index
			actor_keys[index] = key
			controllers[index].clear_assignment()
			agents[index].controlled = false
			registry.records[key]["characterName"] = String(agents[index].behavior_profile.display_name)
			agent_labels[index].text = String(agents[index].behavior_profile.display_name)
			assign_agent_state(index, activity if activity != "unknown" else "idle")
	# Run membership proves only the social group, never a Provider session or activity.
	if social_scene.is_empty() and social_cooldown <= 0.0:
		for run in runs:
			var run_id := String(run.get("id", ""))
			if run_id.is_empty() or social_seen_runs.has(run_id):
				continue
			var idle_indices := []
			for key in orca_slots:
				var index: int = orca_slots[key]
				if registry.records.get(key, {}).get("runId", "") == run_id and _social_available(index):
					idle_indices.append(index)
			if idle_indices.size() >= 2:
				social_seen_runs[run_id] = true
				_start_social(idle_indices.slice(0, 3), run_id)
				break
	_tick_resident_greeting(0.0, false)
	monitor_panel.set_orca_runs(orca_runs, connection)
	_refresh_live_list()
	_refresh_monitor()
	_update_companion_indicators()


func _resident_greeting_neutral(key: String) -> bool:
	var record: Dictionary = registry.records.get(key, {})
	return record.get("connectionStatus") == "connected" and record.get("lifecycle") == "running" and record.get("currentActivity") in ["unknown", "idle"] and not record.get("orcaRequiresAction", false)


func _resident_greeting_available(child_key: String, parent_key: String) -> bool:
	if riverside.owns(child_key) or riverside.owns(parent_key) or district_rest.owns(child_key) or district_rest.owns(parent_key):
		return false
	if live_mode == 1 or orca_connection != "connected" or not social_scene.is_empty() or not orca_residents.has(child_key) or not orca_slots.has(parent_key):
		return false
	if house_interior.owns(child_key):
		return false
	var child: Dictionary = registry.records.get(child_key, {})
	var parent: Dictionary = registry.records.get(parent_key, {})
	if child.get("worldRole") != "resident" or child.get("parentAgentId", "") != parent.get("dispatchId") or child.get("runId", "").is_empty() or child.get("runId") != parent.get("runId"):
		return false
	if not _resident_greeting_neutral(child_key) or not _resident_greeting_neutral(parent_key):
		return false
	# Retained registry history alone does not establish current Run presence.
	var present := {}
	for run in orca_runs:
		if run.get("id") == child.get("runId"):
			for worker in run.get("workers", []):
				present[String(worker.get("dispatchId", ""))] = true
	if not present.has(child.get("dispatchId")) or not present.has(parent.get("dispatchId")):
		return false
	var index: int = orca_slots[parent_key]
	var own_reply: bool = resident_greeting.get("parent") == parent_key and resident_greeting.get("phase") == "greet" and agents[index].reaction_kind == "social_acknowledge"
	if not agents[index].reaction_kind.is_empty() and not own_reply:
		return false
	return _social_available(index) and controllers[index].behavior_state == "Resting" and agents[index].social_destination == Vector2.INF


func _tick_resident_greeting(delta: float, allow_start: bool = true) -> void:
	if not resident_greeting.is_empty():
		var child_key: String = resident_greeting.child
		var parent_key: String = resident_greeting.parent
		if not _resident_greeting_available(child_key, parent_key):
			_end_resident_greeting()
			return
		var resident = orca_residents[child_key]
		resident_greeting.remaining -= delta
		if resident_greeting.remaining <= 0.0:
			_end_resident_greeting()
		elif resident_greeting.phase == "approach" and resident.greeting_route.is_empty():
			var index: int = orca_slots[parent_key]
			if resident.position.distance_to(agents[index].position) > 110.0 or not agents[index].reaction_kind.is_empty():
				_end_resident_greeting()
				return
			resident_greeting.phase = "greet"
			resident_greeting.remaining = 1.5
			resident.status_label.hide()
			resident.greeting_label.text = "안녕하세요! (게임 연출)"
			agents[index].face_toward(resident.global_position)
			agents[index].show_reaction("social_acknowledge")
			social_effects[index].text = "화답 (게임 연출)"
		return
	if not allow_start or social_cooldown > 0.0:
		return
	for child_key in orca_residents:
		var child: Dictionary = registry.records.get(child_key, {})
		var parent_key := "orca:" + String(child.get("parentAgentId", ""))
		var seen_key := String(child.get("runId", "")) + ":" + String(child_key)
		if resident_greeting_seen.has(seen_key) or not _resident_greeting_available(child_key, parent_key):
			continue
		var resident = orca_residents[child_key]
		var index: int = orca_slots[parent_key]
		if not resident.strolling or not resident.route.is_empty() or not agents[index].reaction_kind.is_empty():
			continue
		var destination: Vector2 = agents[index].position + Vector2(72, 0)
		resident.greeting_route = path_graph.get_point_path(path_graph.get_closest_point(resident.position), path_graph.get_closest_point(destination))
		resident.greeting_route.append(destination)
		resident.greeting_active = true
		resident_greeting_seen[seen_key] = true
		resident_greeting = {"child": child_key, "parent": parent_key, "index": index, "phase": "approach", "remaining": 60.0}
		break


func _end_resident_greeting() -> void:
	if resident_greeting.is_empty():
		return
	var index: int = resident_greeting.index
	if resident_greeting.phase == "greet":
		if agents[index].reaction_kind == "social_acknowledge":
			agents[index].clear_reaction()
		if social_effects[index].text == "화답 (게임 연출)":
			social_effects[index].text = ""
	var child_key: String = resident_greeting.child
	if orca_residents.has(child_key):
		var resident = orca_residents[child_key]
		resident.greeting_active = false
		resident.greeting_route.clear()
		resident.greeting_label.text = ""
		resident.status_label.show()
		resident.set_strolling(false)
		resident.zone_name = "hamlet"
		var home_id: int = zone_ids["hamlet"] if resident.home_index < 0 else path_graph.get_closest_point(resident.stroll_anchor)
		resident.route = path_graph.get_point_path(path_graph.get_closest_point(resident.position), home_id)
		resident.route.append(resident.stroll_anchor)
		resident.stroll_when_arrived = true
	resident_greeting.clear()


# Reservations live on the existing actor, so removal/Mock reset cannot leave stale owners.
func _configure_resident_home(resident, expanded: bool) -> void:
	if orca_residents.get(house_interior.occupant_key) == resident:
		house_interior.exit(house_interior.occupant_key)
	resident.home_interior = house_interior
	resident.home_index = -1
	resident.stroll_bounds = ZONE_INFO["hamlet"]["bounds"].grow(-24.0)
	resident.stroll_anchor = (ZONES["hamlet"] + resident.placement_offset).clamp(resident.stroll_bounds.position, resident.stroll_bounds.end)
	if not expanded:
		return
	var occupied := []
	for existing in orca_residents.values():
		if existing != resident and existing.home_index >= 0:
			occupied.append(existing.home_index)
	var homes: Array = DISTRICT_CANDIDATE.zone_info.outer_living.homeOffsets
	for index in range(homes.size()):
		if occupied.has(index):
			continue
		resident.home_index = index
		resident.stroll_anchor = ZONES.outer_living + homes[index] + Vector2(0, 60)
		resident.stroll_bounds = Rect2(resident.stroll_anchor - Vector2(65, 10), Vector2(130, 80))
		return


func _relocate_resident_homes(expanded: bool) -> void:
	for key in orca_residents:
		var resident = orca_residents[key]
		var record: Dictionary = registry.records.get(key, {})
		if record.get("connectionStatus") != "connected" or record.get("worldRole") != "resident" or record.get("lifecycle") in ["completed", "failed", "interrupted"] or resident.passage_phase == "departing":
			continue
		if (expanded and resident.home_index >= 0) or (not expanded and resident.home_index < 0):
			continue
		_configure_resident_home(resident, expanded)
		if expanded and resident.home_index < 0:
			continue
		riverside.cancel_key(key)
		district_rest.cancel_key(key)
		if resident_greeting.get("child", "") == key:
			_end_resident_greeting()
		resident.set_foraging(false)
		resident.set_strolling(false)
		resident.stroll_when_arrived = false
		resident.route.clear()
		resident.passage_route = path_graph.get_point_path(path_graph.get_closest_point(resident.position), path_graph.get_closest_point(resident.stroll_anchor))
		resident.passage_route.append(resident.stroll_anchor)
		resident.passage_phase = "relocating"
		resident.passage_paused = false
		resident.status_label.text = "임시 주민 · 이사 (게임)"


# Existing hamlet entry points and resident AStar graph are the only route source.
# Validate each segment against the same baked-navigation obstacle clearance.
func _resident_passage(position: Vector2, arriving: bool) -> PackedVector2Array:
	if path_graph.get_point_count() == 0:
		return PackedVector2Array()
	for entry: Vector2 in ZONE_INFO["hamlet"].get("entryPoints", []):
		var start := entry if arriving else position
		var destination := position if arriving else entry
		var passage := path_graph.get_point_path(path_graph.get_closest_point(start), path_graph.get_closest_point(destination))
		if passage.is_empty():
			continue
		passage.insert(0, start)
		passage.append(destination)
		var safe := true
		for index in range(passage.size()):
			if not Rect2(Vector2(8, 8), Vector2(world_size) - Vector2(16, 16)).has_point(passage[index]):
				safe = false
				break
			var previous := passage[maxi(0, index - 1)]
			var segment := passage[index] - previous
			for obstacle in blocking_props:
				var t := clampf((obstacle - previous).dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
				if obstacle.distance_to(previous + segment * t) < 63.0:
					safe = false
					break
		if safe:
			return passage
	return PackedVector2Array()


func _remove_resident(key: String) -> void:
	house_interior.exit(key)
	riverside.cancel_key(key)
	district_rest.cancel_key(key)
	if resident_greeting.get("child", "") == key:
		_end_resident_greeting()
	if monitor_panel.selected_key == key:
		follow_selected = false
		monitor_panel.follow_button.set_pressed_no_signal(false)
	orca_residents[key].set_foraging(false)
	orca_residents[key].queue_free()
	orca_residents.erase(key)


func _on_resident_passage_finished(phase: String, key: String) -> void:
	if not orca_residents.has(key):
		return
	if phase == "departing":
		_remove_resident(key)
	else:
		var record: Dictionary = registry.records[key]
		_update_orca_resident(key, String(record.get("lifecycle", "running")), String(record.get("currentActivity", "unknown")))


func _update_orca_resident(key: String, lifecycle: String, activity: String) -> void:
	if house_interior.owns(key):
		if house_interior.eligible(key):
			return
		house_interior.exit(key)
	if riverside.owns(key):
		if riverside.eligible(key):
			return
		riverside.cancel_key(key)
	if district_rest.owns(key):
		if district_rest.eligible(key):
			return
		district_rest.cancel_key(key)
	registry.records[key]["characterName"] = "임시 주민"
	if lifecycle in ["completed", "failed", "interrupted"] or (registry.records[key].get("provider") == "claude" and registry.records[key].get("lastEvent") == "session_end"):
		if orca_residents.has(key):
			var resident = orca_residents[key]
			if lifecycle not in ["failed", "interrupted"]:
				if resident.passage_phase == "departing":
					resident.passage_paused = false
					return
				if resident_greeting.get("child", "") == key:
					_end_resident_greeting()
				resident.set_foraging(false)
				resident.set_strolling(false)
				var departure := _resident_passage(resident.position, false)
				if not departure.is_empty():
					resident.passage_phase = "departing"
					resident.passage_paused = false
					resident.passage_route = departure
					resident.status_label.text = "임시 주민 · 퇴장 (게임)"
					return
			_remove_resident(key)
		return
	if not orca_residents.has(key):
		var resident := TEMPORARY_RESIDENT.new()
		var occupied := []
		for existing in orca_residents.values():
			occupied.append(existing.placement_index)
		while occupied.has(resident.placement_index):
			resident.placement_index += 1
		resident.placement_offset = Vector2((resident.placement_index % 5 - 2) * 36, int(resident.placement_index / 5.0) * 32)
		_configure_resident_home(resident, expanded_map and not pending_existing_map)
		var arrival := _resident_passage(resident.stroll_anchor, true)
		if arrival.is_empty():
			resident.free()
			return
		resident.position = arrival[0]
		resident.zone_name = "hamlet"
		resident.passage_phase = "arriving"
		resident.passage_route = arrival
		resident.passage_finished.connect(_on_resident_passage_finished.bind(key))
		add_child(resident)
		resident.ground_motion.connect(movement_dust.record_motion)
		orca_residents[key] = resident
	var resident = orca_residents[key]
	if resident.passage_phase == "departing":
		return
	if resident.passage_phase in ["arriving", "relocating"]:
		resident.passage_paused = false
		resident.status_label.text = "임시 주민 · 입장 (게임)"
		return
	var confirmed_resource: bool = lifecycle == "running" and (activity == "researching" or (activity in ["coding", "testing", "debugging", "planning"] and registry.records[key].get("provider") == "orca")) and registry.records[key].get("worldRole") == "resident" and registry.records[key].get("connectionStatus") == "connected" and not registry.records[key].get("orcaRequiresAction", false)
	var resource_zone := "meadow" if activity == "coding" else "exam" if activity == "testing" else "battle" if activity == "debugging" else "study" if activity == "planning" else "forest"
	resident.set_foraging(confirmed_resource, interactions[resource_zone], path_graph, zone_ids[resource_zone], activity)
	if confirmed_resource:
		resident.zone_name = resource_zone
		resident.status_label.text = "주민 · 잡초 뽑기 (게임)" if activity == "coding" else "주민 · 시험 필기 (게임)" if activity == "testing" else "주민 · 토벌 (게임)" if activity == "debugging" else "주민 · 독서 (게임)" if activity == "planning" else "주민 · 채집 (게임)"
		return
	var zone_name: String = "hamlet" if lifecycle == "waiting" or activity in ["unknown", "idle", "waiting_approval"] else STATE_ZONES[activity]
	resident.status_label.text = "임시 주민 · " + ("조치 필요" if lifecycle == "waiting" else "상태 미확인" if activity == "unknown" else STATE_LABELS[STATES.find(activity)])
	var neutral: bool = lifecycle == "running" and activity in ["unknown", "idle"]
	if resident.greeting_active and neutral:
		return
	# Returning from a work zone uses the existing route before local strolling resumes.
	if not neutral:
		resident.set_strolling(false)
	var indoor_return: bool = neutral and activity == "idle" and resident.home_index == 0 and expanded_map and not pending_existing_map and not registry.records[key].get("orcaRequiresAction", false)
	if indoor_return:
		resident.set_strolling(false)
	resident.stroll_when_arrived = neutral and not indoor_return
	if neutral and not indoor_return and resident.zone_name == "hamlet" and resident.route.is_empty() and resident.position.distance_to(resident.stroll_anchor) <= 70.0:
		resident.set_strolling(true)
	if resident.strolling:
		return
	var destination: Vector2 = resident.stroll_anchor if zone_name == "hamlet" else ZONES[zone_name] + resident.placement_offset
	if resident.zone_name == zone_name and (not resident.route.is_empty() or resident.position.distance_to(destination) < 1.0):
		return
	resident.zone_name = zone_name
	var destination_id: int = zone_ids[zone_name]
	if zone_name == "hamlet" and resident.home_index >= 0:
		destination_id = path_graph.get_closest_point(destination)
	resident.route = path_graph.get_point_path(path_graph.get_closest_point(resident.position), destination_id)
	resident.route.append(destination)


func _release_orca_slot(key: String) -> void:
	riverside.cancel_key(key)
	district_rest.cancel_key(key)
	if not orca_slots.has(key):
		return
	if resident_greeting.get("parent", "") == key:
		_end_resident_greeting()
	var index: int = orca_slots[key]
	if momonga_encounter.get("index", -1) == index:
		_end_momonga_encounter()
	if monitor_panel.selected_key == key:
		if not camera_before_group.is_empty():
			camera_before_group.follow = false
		if focus_tween != null:
			focus_tween.kill()
		follow_selected = false
		monitor_panel.follow_button.set_pressed_no_signal(false)
	if companion_indicators.has(key):
		companion_indicators[key].free()
		companion_indicators.erase(key)
	orca_slots.erase(key)
	orca_completion_elapsed.erase(key)
	controllers[index].clear_assignment()
	actor_keys[index] = registry.upsert_mock(index)
	agent_labels[index].text = String(agents[index].behavior_profile.display_name)
	agents[index].controlled = index == 0
	assign_agent_state(index, "idle")


func _on_live_session(session: Dictionary) -> void:
	var key := String(session.get("key", ""))
	if key.is_empty():
		return
	if live_records.has(key):
		var sequence := int(session.get("eventSequence", 0))
		var previous_sequence := int(live_records[key].get("eventSequence", 0))
		if sequence < previous_sequence or (sequence == previous_sequence and registry.status(key) != "disconnected"):
			return
	# Claude hooks provide the child identity; never join it to an Orca dispatch.
	var is_child: bool = session.get("provider") == "claude" and not String(session.get("agentId", "")).strip_edges().is_empty() and not String(session.get("parentAgentId", "")).strip_edges().is_empty()
	if is_child:
		session = session.duplicate(true)
		session["worldRole"] = "resident"
	registry.upsert_live(session)
	if riverside.owns(key):
		if riverside.eligible(key):
			live_records[key] = session
			return
		riverside.cancel_key(key)
	if district_rest.owns(key):
		if district_rest.eligible(key):
			live_records[key] = session
			return
		district_rest.cancel_key(key)
	if momonga_encounter.get("key", "") == key and not _confirmed_live_npc_idle(int(momonga_encounter.index)):
		_end_momonga_encounter()
	if is_child:
		live_records[key] = session
		if live_sessions.has(key):
			_release_live_session(key)
		if live_mode != 1:
			var lifecycle := String(session.get("lifecycle", "running"))
			var activity := String(session.get("currentActivity", session.get("state", "unknown")))
			if not STATE_ZONES.has(activity) or activity == "completed":
				activity = "unknown"
			if session.get("lastEvent") == "session_end" or lifecycle in ["completed", "failed", "interrupted"] or bool(session.get("connected", false)):
				_update_orca_resident(key, lifecycle, activity)
			else:
				_disconnect_live_resident(key)
		_refresh_live_list()
		_refresh_monitor()
		return
	if not bool(session.get("connected", false)):
		live_records[key] = session
		if live_sessions.has(key):
			var ended_index: int = live_sessions[key]
			controllers[ended_index].clear_assignment()
			agent_labels[ended_index].text = "Agent %d [Live 연결 끊김]" % (ended_index + 1)
		_refresh_live_list()
		_refresh_monitor()
		return
	live_records[key] = session
	_refresh_live_list()
	if live_mode == 1:
		return
	if not live_sessions.has(key):
		for orca_key in orca_slots:
			if orca_workers.get(orca_key, {}).get("agent", "") == session.get("provider", ""):
				# Orca does not expose a proven provider session ID here; keep both records, one character.
				_refresh_monitor()
				return
	var index: int
	if live_sessions.has(key):
		index = live_sessions[key]
	else:
		index = 0
		while live_sessions.values().has(index) or orca_slots.values().has(index):
			index += 1
		if index >= CHARACTER_CAST.size():
			_refresh_monitor()
			return
		if monitor_panel != null and monitor_panel.selected_key == actor_keys[index]:
			monitor_panel.selected_key = key
		riverside.cancel_key(actor_keys[index])
		district_rest.cancel_key(actor_keys[index])
		registry.records.erase(actor_keys[index])
		live_sessions[key] = index
		actor_keys[index] = key
		controllers[index].clear_assignment()
		agents[index].controlled = false
		registry.records[key]["characterName"] = "%s Agent %d" % [agents[index].behavior_profile.display_name, index + 1]
	var state := String(session.get("state", "idle"))
	if not STATE_ZONES.has(state) or state == "unknown":
		_refresh_monitor()
		return
	agent_labels[index].text = "%s Live %s" % [agents[index].behavior_profile.display_name, state]
	controllers[index].request_activity(state, agents[index].task_state == "idle" and controllers[index].action_point == null)
	if String(session.get("testResult", "")) in ["passed", "failed"]:
		controllers[index].apply_verified_test_result(String(session.testResult), int(session.get("eventSequence", 0)))
	_refresh_monitor()


func _disconnect_live_resident(key: String) -> void:
	house_interior.exit(key)
	riverside.cancel_key(key)
	district_rest.cancel_key(key)
	if not orca_residents.has(key):
		return
	orca_residents[key].passage_paused = true
	orca_residents[key].set_foraging(false)
	orca_residents[key].set_strolling(false)
	orca_residents[key].route = PackedVector2Array()
	orca_residents[key].status_label.text = "임시 주민 · 연결 끊김"


func _on_bridge_connection(connected: bool) -> void:
	if not connected:
		restoration.observed.clear()
		riverside.cancel()
		district_rest.cancel()
	bridge_status_label.text = "브리지 연결됨" if connected else "연결 실패: 로컬 브리지 %s" % LIVE_BRIDGE.bridge_endpoint()
	if connected and status_label.text == BRIDGE_DISCONNECTED_STATUS:
		status_label.text = status_before_bridge_disconnect
		status_before_bridge_disconnect = ""
	if not connected:
		_end_momonga_encounter()
		_end_resident_greeting()
		if status_label.text != BRIDGE_DISCONNECTED_STATUS:
			status_before_bridge_disconnect = status_label.text
		orca_connection = "disconnected"
		for key in orca_workers:
			registry.mark_disconnected(key)
		for key in orca_slots:
			var orca_index: int = orca_slots[key]
			controllers[orca_index].clear_assignment()
			agent_labels[orca_index].text = String(agents[orca_index].behavior_profile.display_name)
		for key in orca_residents:
			house_interior.exit(key)
			orca_residents[key].passage_paused = true
			orca_residents[key].set_foraging(false)
			orca_residents[key].set_strolling(false)
			orca_residents[key].route = PackedVector2Array()
			orca_residents[key].status_label.text = "임시 주민 · 연결 끊김"
		monitor_panel.set_orca_runs(orca_runs, orca_connection)
		for key in live_records:
			registry.mark_disconnected(key)
		for key in live_sessions:
			var index: int = live_sessions[key]
			registry.mark_disconnected(key)
			controllers[index].clear_assignment()
			agent_labels[index].text = "Agent %d [Live 연결 끊김]" % (index + 1)
		status_label.text = BRIDGE_DISCONNECTED_STATUS
	_refresh_live_list()
	_refresh_monitor()


func _on_live_snapshot(active_keys: Array) -> void:
	for key in live_records.keys():
		if not active_keys.has(key):
			registry.mark_disconnected(key)
			_disconnect_live_resident(key)
	for key in live_sessions.keys():
		if not active_keys.has(key):
			var index: int = live_sessions[key]
			controllers[index].clear_assignment()
			agent_labels[index].text = "Agent %d [Live 연결 끊김]" % (index + 1)
	_refresh_live_list()
	_refresh_monitor()


func _refresh_live_list() -> void:
	if live_list_label == null:
		return
	if live_records.is_empty():
		live_list_label.text = "실제 세션 없음"
		return
	var lines := PackedStringArray()
	for key in live_records:
		var session: Dictionary = live_records[key]
		lines.append("%s · %s · %s\n마지막: %s" % [String(session.get("provider", "")), String(session.get("currentActivity", session.get("state", "unknown"))), registry.status(key), String(session.get("lastEvent", ""))])
	live_list_label.text = "\n".join(lines)


func _release_live_session(key: String) -> void:
	riverside.cancel_key(key)
	district_rest.cancel_key(key)
	if not live_sessions.has(key):
		return
	var index: int = live_sessions[key]
	if momonga_encounter.get("index", -1) == index:
		_end_momonga_encounter()
	live_sessions.erase(key)
	controllers[index].clear_assignment()
	if monitor_panel != null and monitor_panel.selected_key == key:
		monitor_panel.selected_key = "mock:%d" % index
	actor_keys[index] = registry.upsert_mock(index)
	agent_labels[index].text = "Agent %d [Mock]" % (index + 1)
	agents[index].controlled = index == 0


func _actors_inside_existing() -> bool:
	var bounds := Rect2(Vector2(16, 16), Vector2(WORLD_SIZE) - Vector2(32, 32))
	for resident in orca_residents.values():
		if resident.home_index >= 0 or resident.passage_phase == "relocating":
			return false
	for actor in agents + orca_residents.values():
		if not bounds.has_point(actor.position):
			return false
	return true


func set_map_comparison(expanded: bool, persist_choice: bool = false) -> void:
	if not OS.is_debug_build():
		return
	if persist_choice:
		var settings := ConfigFile.new()
		settings.set_value("village", "map", "expanded_candidate" if expanded else "base")
		if settings.save(map_settings_path) != OK:
			push_warning("개발 지도 선택을 로컬 설정에 저장하지 못했습니다.")
	pending_existing_map = false
	if expanded == expanded_map:
		if expanded:
			_relocate_resident_homes(true)
		return
	if not expanded and (not district_rest.visit.is_empty() or not _actors_inside_existing()):
		pending_existing_map = true
		_relocate_resident_homes(false)
		if not district_rest.visit.is_empty():
			if not Rect2(Vector2(16, 16), Vector2(WORLD_SIZE) - Vector2(32, 32)).has_point(district_rest.visit.origin):
				district_rest.visit.origin = ZONES.east_trail
			district_rest.return_home()
		_return_outside_actors()
		status_label.text = "개발 비교: 기존 경계로 걸어 돌아온 뒤 전환합니다."
		return
	_apply_map_comparison(expanded)


func _return_outside_actors() -> void:
	var bounds := Rect2(Vector2(16, 16), Vector2(WORLD_SIZE) - Vector2(32, 32))
	for actor in agents + orca_residents.values():
		if actor == district_rest.visit.get("actor") or bounds.has_point(actor.position):
			continue
		if actor in orca_residents.values() and registry.records.get(orca_residents.find_key(actor), {}).get("connectionStatus") != "connected":
			continue # Disconnected residents stay frozen; shrink waits for reconnection.
		# Preserve an ongoing walk home, including real resident departures.
		if not actor.route.is_empty() and bounds.has_point(actor.route[-1]):
			continue
		if actor in orca_residents.values() and not actor.passage_phase.is_empty():
			continue
		var route := path_graph.get_point_path(path_graph.get_closest_point(actor.position), zone_ids.east_trail)
		if actor is CharacterBody2D:
			actor.assign_task(actor.task_state, route)
		else:
			actor.set_strolling(false)
			actor.route = route


func _apply_map_comparison(expanded: bool) -> void:
	pending_existing_map = false
	expanded_map = expanded
	world_size = EXPANDED_SIZE if expanded else WORLD_SIZE
	ZONES = LAYOUT.zones.duplicate(true)
	ZONE_INFO = LAYOUT.zone_info.duplicate(true)
	LINKS = LAYOUT.links.duplicate(true)
	if expanded:
		ZONES.merge(DISTRICT_CANDIDATE.zones)
		ZONE_INFO.merge(DISTRICT_CANDIDATE.zone_info)
		LINKS.append_array(DISTRICT_CANDIDATE.links)
		district_rest.rest_point.action_position = ZONES.outer_living
		district_rest.rest_point.position = ZONES.outer_living + Vector2(0, -42)
	else:
		district_rest.cancel()
	_setup_ground()
	_setup_paths()
	_setup_navigation()
	if expanded:
		_relocate_resident_homes(true)
	get_node("VillageArt").configure(ZONES, paths, world_size)
	district_rest.visible = expanded
	camera.limit_right = world_size.x
	camera.limit_bottom = world_size.y
	follow_selected = false
	_stop_auto_camera_tour(false)
	_exit_group_camera(false)
	camera.position = Vector2(world_size) / 2.0
	camera.zoom = Vector2.ONE * minf(get_viewport_rect().size.x / world_size.x, get_viewport_rect().size.y / world_size.y)
	camera.reset_smoothing()
	camera.force_update_scroll()
	minimap.queue_redraw()
	map_comparison.select(1 if expanded else 0)
	status_label.text = "개발 지도 비교 · %d×%d · 최종 크기 미확정" % [world_size.x, world_size.y]
