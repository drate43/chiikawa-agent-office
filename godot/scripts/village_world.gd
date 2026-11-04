extends Node2D

const CHARACTER_CAST := [
	{"manifest": preload("res://assets/candidates/chiikawa_grass_pull_v1/action_manifest.tres"), "profile": preload("res://assets/candidates/chiikawa_grass_pull_v1/behavior_profile.tres"), "walk": preload("res://assets/candidates/chiikawa_walk_s_round_v3/walk.res"), "speed": 110.0},
	# Size: each character's standing front body (ears excluded) is auto-fitted to FrameGeometry.TARGET_BODY_HEIGHT;
	# an optional "display_scale" overrides it. Feet stay on the pivot.
	{"manifest": preload("res://assets/candidates/hachiware_actions_v2/action_manifest.tres"), "profile": preload("res://assets/candidates/hachiware_actions_v2/behavior_profile.tres"), "walk": preload("res://assets/candidates/hachiware_actions_v2/walk_placeholder.res"), "speed": 125.0},
	{"manifest": preload("res://assets/candidates/usagi_actions_v3/action_manifest.tres"), "profile": preload("res://assets/candidates/usagi_actions_v3/behavior_profile.tres"), "walk": preload("res://assets/candidates/usagi_walk_runtime/walk.res"), "speed": 155.0},
	# Local-only v1 art candidates. Their diagonal walk frames repeat neighboring cardinal poses.
	{"manifest": preload("res://assets/candidates/momonga_v1_runtime/action_manifest.tres"), "profile": preload("res://assets/candidates/momonga_v1_runtime/behavior_profile.tres"), "walk": preload("res://assets/candidates/momonga_v1_walk_runtime/walk.res"), "speed": 135.0},
	{"manifest": preload("res://assets/candidates/kurimanju_v1_runtime/action_manifest.tres"), "profile": preload("res://assets/candidates/kurimanju_v1_runtime/behavior_profile.tres"), "walk": preload("res://assets/candidates/kurimanju_v1_walk_runtime/walk.res"), "speed": 95.0},
	{"manifest": preload("res://assets/candidates/rakko_v1_runtime/action_manifest.tres"), "profile": preload("res://assets/candidates/rakko_v1_runtime/behavior_profile.tres"), "walk": preload("res://assets/candidates/rakko_v1_walk_runtime/walk.res"), "speed": 140.0},
	{"manifest": preload("res://assets/candidates/shisa_v1_runtime/action_manifest.tres"), "profile": preload("res://assets/candidates/shisa_v1_runtime/behavior_profile.tres"), "walk": preload("res://assets/candidates/shisa_v1_walk_runtime/walk.res"), "speed": 110.0},
	{"manifest": preload("res://assets/candidates/kani_v1_runtime/action_manifest.tres"), "profile": preload("res://assets/candidates/kani_v1_runtime/behavior_profile.tres"), "walk": preload("res://assets/candidates/kani_v1_walk_runtime/walk.res"), "speed": 105.0},
]
const LIVE_BRIDGE := preload("res://scripts/live_agent_bridge.gd")
const INTERACTION_OBJECT := preload("res://scripts/interaction_object.gd")
const AGENT_REGISTRY := preload("res://scripts/agent_registry.gd")
const VILLAGE_MINIMAP := preload("res://scripts/village_minimap.gd")
const CAMERA_DIRECTOR := preload("res://scripts/camera_director.gd")
const MOCK_DEMO := preload("res://scripts/mock_demo.gd")
const SOCIAL_DIRECTOR := preload("res://scripts/social_director.gd")
const GUEST_VISITORS := preload("res://scripts/guest_visitors.gd")
const RESIDENT_MANAGER := preload("res://scripts/resident_manager.gd")
const AGENT_SLOTS := preload("res://scripts/agent_slots.gd")
const STAFF_NPCS := preload("res://scripts/staff_npcs.gd")
const ACTOR_VISIBILITY := preload("res://scripts/actor_visibility.gd")
const DEBUG_OVERLAY := preload("res://scripts/debug_overlay.gd")
const CONTROL_PANEL := preload("res://scripts/control_panel.gd")
const WORLD_BUILDER := preload("res://scripts/world_builder.gd")
const INPUT_ROUTER := preload("res://scripts/input_router.gd")
const CAST_DIRECTOR := preload("res://scripts/cast_director.gd")
const VILLAGE_EXPLORER := preload("res://scripts/village_explorer.gd")
const MAP_COMPARISON := preload("res://scripts/map_comparison.gd")
const OVERVIEW_PANEL := preload("res://scripts/overview_panel.gd")
const AMBIENT_VILLAGERS := preload("res://scripts/ambient_villagers.gd")
const WORLD_EVENTS := preload("res://scripts/village_world_events.gd")
const LAYOUT := preload("res://world/village_layout.tres")
const DISTRICT_CANDIDATE := preload("res://world/village_district_candidate.tres")
const BACKGROUND_MAX_FPS := 30
const FRAME_RATE_RULES := preload("res://scripts/rules/frame_rate_rules.gd")
const MAX_MOCK_AGENTS := 10
const ZONE_OBJECTS := {"meadow": "Weed", "forest": "GatheringBush", "forest_observe": "ObservationPlant", "study": "StudyBook", "exam": "ExamDesk", "review": "StickerDesk", "battle": "TrainingMonster", "rest": "RestSpot", "central": "RestSpot", "hamlet": "RestSpot"}
const WORLD_SIZE := Vector2i(2048, 1152)
const EXPANDED_SIZE := Vector2i(2304, 1280)
var world_size := WORLD_SIZE
var expanded_map := false
var pending_existing_map := false
var bubble_mode := 0 # 0: village behavior, 1: observed AI session work
var map_comparison: OptionButton
# user:// is shared by equal project names; scope this preference to this checkout.
# Headless runs (tests) get a per-process suffix so they never read or write the user's saved choices.
var _user_scope := ProjectSettings.globalize_path("res://").sha256_text() + ("_headless_%d" % OS.get_process_id() if DisplayServer.get_name() == "headless" else "")
# Keep the existing filename so saved map choices survive this GUI change.
var map_settings_path := "user://dev_map_%s.cfg" % _user_scope
var house_interior: Node2D
var venue_visits: Node
var ramen_visits: Node # alias of venue_visits for tests that still call it; remove in the next step
var district_rest: Node2D
var restoration_site: Node2D
var restoration = preload("res://scripts/community_restoration.gd").new()
var restoration_fixture_mode := false
var restoration_save_path := "user://community_restoration_%s" % _user_scope
const TILE_SIZE := 32
# Fraction of the usable screen the first window takes; the view scales with the window, so this only sets the starting size.
const WINDOW_FILL := 0.8
const STATES := ["coding", "researching", "planning", "testing", "debugging", "reviewing", "waiting_approval", "unknown", "idle", "completed"]
const STATE_LABELS := ["잡초 뽑기", "숲 조사", "공부", "검정시험 연출", "토벌", "검토", "승인 대기", "상태 미확인", "휴식", "보수 수령"]
var STATE_ZONES: Dictionary = LAYOUT.activity_zones.duplicate(true)
const ZONE_NAMES := {
	"central": "생활 광장",
	"meadow": "잡초 뽑기 풀밭",
	"forest": "채집 숲",
	"forest_observe": "식물 관찰 공터",
	"study": "공부 공간",
	"exam": "검정시험장",
	"review": "스티커 작업 공간",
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
var riverside: Node2D
var movement_dust: Node2D
var day_night: Node
var minimap: Control
var camera_director: Node
var guest_visitors: Node
var mock_demo: Node
var social_director: Node
var resident_manager: Node
var agent_slots: Node
var staff_npcs: Node
var actor_visibility: Node
var debug_overlay: Node
var control_panel: Node
var world_builder: Node
var map_switcher: Node
var input_router: Node
var cast: Node
var cast_greeting: Node
var explorer: Node
var overview: Node
var ambient_villagers: Node2D
var world_events: Node
var weather: Node2D
var path_graph := AStar2D.new()
var zone_ids := {}
var selected_agent := 0
var actor_keys: Array[String] = []
var registry = AGENT_REGISTRY.new()
var monitor_panel: PanelContainer
var overview_panel: PanelContainer
var overview_rows: VBoxContainer
var attention_panel: PanelContainer
var attention_rows: VBoxContainer
var foreground_max_fps := -1
var last_input_msec := 0
var monitor_refresh_remaining := 0.0
var live_sessions := {}
var orca_runs: Array = []
var orca_slots := {}
var orca_connection := "disconnected"
var live_mode := 0
var live_bridge: Node
var live_list_label: Label
var bridge_status_label: Label
var agent_labels: Array[Label] = []
var agent_badges: Array[Label] = []
var agent_select: OptionButton
var behavior_detail: Label
var transition_log: Label
var village_view_mode := false
var social_effects: Array[Label] = []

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
	# Dock/window icon (the .icns only covers Finder and Launchpad). Raw file: the build copies it next to the project.
	if DisplayServer.get_name() != "headless":
		var icon := Image.load_from_file(ProjectSettings.globalize_path("res://app_icon.png"))
		if icon != null:
			DisplayServer.set_icon(icon)
	# Open the normal app window at WINDOW_FILL of the primary screen (never below the old 1440x810 cap) and
	# scale the whole view with the window; preview scripts and --resolution runs differ from the project
	# default and are left alone.
	if DisplayServer.get_name() != "headless" and get_window().size == Vector2i(1440, 810):
		get_window().content_scale_size = Vector2i(1440, 810)
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		var usable := DisplayServer.screen_get_usable_rect(DisplayServer.SCREEN_PRIMARY)
		var window_size := Vector2i(maxi(int(usable.size.x * WINDOW_FILL), mini(1440, usable.size.x - 48)), maxi(int(usable.size.y * WINDOW_FILL), mini(810, usable.size.y - 48)))
		if window_size.x >= 640 and window_size.y >= 480:
			get_window().size = window_size
			get_window().position = usable.position + (usable.size - window_size) / 2
	restoration.configure(restoration_save_path, restoration_fixture_mode)
	input_router = INPUT_ROUTER.new()
	input_router.world = self
	input_router.name = "InputRouter"
	add_child(input_router)
	input_router.set_process(false)
	input_router.setup_input()
	world_builder = WORLD_BUILDER.new()
	world_builder.world = self
	world_builder.name = "WorldBuilder"
	add_child(world_builder)
	world_builder.set_process(false)
	map_switcher = MAP_COMPARISON.new()
	map_switcher.world = self
	map_switcher.name = "MapComparison"
	add_child(map_switcher)
	map_switcher.set_process(false)
	cast = CAST_DIRECTOR.new()
	cast.world = self
	cast.name = "CastDirector"
	add_child(cast)
	cast_greeting = preload("res://scripts/cast_reward_greeting.gd").new()
	cast_greeting.world = self
	cast_greeting.name = "CastRewardGreeting"
	add_child(cast_greeting)
	cast_greeting.set_process(false)
	world_builder.setup_ground()
	world_builder.setup_paths()
	world_builder.setup_props()
	world_builder.setup_navigation()
	world_builder.setup_art()
	world_builder.setup_interactions()
	movement_dust = preload("res://scripts/village_movement_dust.gd").new()
	movement_dust.name = "MovementDust"
	add_child(movement_dust)
	world_builder.setup_day_night()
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
	restoration_site = preload("res://scripts/restoration_site.gd").new()
	restoration_site.world = self
	restoration_site.name = "RestorationSite"
	add_child(restoration_site)
	house_interior = preload("res://scripts/village_house_interior.gd").new()
	house_interior.world = self
	house_interior.name = "HouseInterior"
	add_child(house_interior)
	venue_visits = preload("res://scripts/venue_visits.gd").new()
	venue_visits.world = self
	venue_visits.name = "VenueVisits"
	add_child(venue_visits)
	ramen_visits = venue_visits
	camera_director = CAMERA_DIRECTOR.new()
	camera_director.world = self
	camera_director.name = "CameraDirector"
	add_child(camera_director)
	camera_director.set_process(false)
	staff_npcs = STAFF_NPCS.new()
	staff_npcs.world = self
	staff_npcs.name = "StaffNpcs"
	add_child(staff_npcs)
	staff_npcs.set_process(false)
	cast.setup_agents()
	explorer = VILLAGE_EXPLORER.new()
	explorer.world = self
	explorer.name = "VillageExplorerController"
	add_child(explorer)
	guest_visitors = GUEST_VISITORS.new()
	guest_visitors.world = self
	guest_visitors.name = "GuestVisitors"
	add_child(guest_visitors)
	guest_visitors.set_process(false)
	guest_visitors.setup_rest_guest()
	mock_demo = MOCK_DEMO.new()
	mock_demo.world = self
	mock_demo.name = "MockDemo"
	add_child(mock_demo)
	mock_demo.set_process(false)
	social_director = SOCIAL_DIRECTOR.new()
	social_director.world = self
	social_director.name = "SocialDirector"
	add_child(social_director)
	social_director.set_process(false)
	resident_manager = RESIDENT_MANAGER.new()
	resident_manager.world = self
	resident_manager.name = "ResidentManager"
	add_child(resident_manager)
	resident_manager.set_process(false)
	agent_slots = AGENT_SLOTS.new()
	agent_slots.world = self
	agent_slots.name = "AgentSlots"
	add_child(agent_slots)
	agent_slots.set_process(false)
	actor_visibility = ACTOR_VISIBILITY.new()
	actor_visibility.world = self
	actor_visibility.name = "ActorVisibility"
	add_child(actor_visibility)
	debug_overlay = DEBUG_OVERLAY.new()
	debug_overlay.world = self
	debug_overlay.name = "DebugOverlay"
	add_child(debug_overlay)
	overview = OVERVIEW_PANEL.new()
	overview.world = self
	overview.name = "OverviewPanel"
	add_child(overview)
	overview.set_process(false)
	control_panel = CONTROL_PANEL.new()
	control_panel.world = self
	control_panel.name = "ControlPanel"
	add_child(control_panel)
	control_panel.setup_controls()
	control_panel.setup_monitor()
	control_panel.setup_controls_help()
	minimap = VILLAGE_MINIMAP.new()
	minimap.world = self
	$"../CanvasLayer".add_child(minimap)
	control_panel.setup_panel_handles()
	ambient_villagers = AMBIENT_VILLAGERS.new()
	ambient_villagers.name = "AmbientVillagers"
	add_child(ambient_villagers)
	ambient_villagers.configure(self)
	weather = preload("res://scripts/weather_layer.gd").new() # scenery only; world events read weather.raining
	weather.name = "Weather"
	add_child(weather)
	world_events = WORLD_EVENTS.new()
	world_events.name = "WorldEvents"
	add_child(world_events)
	world_events.configure(self)
	camera.limit_right = world_size.x
	camera.limit_bottom = world_size.y
	camera.position = world_size / 2.0
	# Open with the whole map visible (no crop on a wide or short window); the wheel can still zoom in.
	camera.zoom = Vector2.ONE * minf(get_viewport_rect().size.x / float(world_size.x), get_viewport_rect().size.y / float(world_size.y))
	get_viewport().size_changed.connect(control_panel.resize_ui)
	control_panel.resize_ui()
	live_bridge = LIVE_BRIDGE.new()
	live_bridge.session_update.connect(agent_slots.on_live_session)
	live_bridge.snapshot_received.connect(agent_slots.on_live_snapshot)
	live_bridge.orca_snapshot_received.connect(agent_slots.on_orca_snapshot.bind(true))
	live_bridge.orca_history_received.connect(agent_slots.on_orca_history)
	live_bridge.connection_changed.connect(agent_slots.on_bridge_connection)
	# After agent_slots so the registry already holds the update. Fixture runs feed restoration directly.
	live_bridge.session_update.connect(func(session: Dictionary) -> void:
		if live_mode == 0 and not restoration_fixture_mode:
			restoration.observe_session(registry.records.get(String(session.get("key", "")), {})))
	live_bridge.connection_changed.connect(func(connected: bool) -> void:
		if not connected:
			restoration.observed.clear())
	add_child(live_bridge)
	status_label.add_theme_color_override("font_color", Color("#304e35"))
	status_label.add_theme_color_override("font_shadow_color", Color("#f8f4dd"))
	status_label.add_theme_constant_override("shadow_offset_x", 1)
	status_label.add_theme_constant_override("shadow_offset_y", 1)
	var status_pill := StyleBoxFlat.new() # semi-transparent pill so the line stays readable over signs and art
	status_pill.bg_color = Color("#fff9eb", 0.78)
	status_pill.set_corner_radius_all(12)
	status_pill.set_content_margin_all(4)
	status_pill.content_margin_left = 10
	status_pill.content_margin_right = 10
	status_label.add_theme_stylebox_override("normal", status_pill)
	var settings := ConfigFile.new()
	if settings.load(map_settings_path) == OK and settings.get_value("village", "map", "base") == "expanded_candidate":
		map_switcher.apply_map_comparison(true, false)
	status_label.text = "F1: 조작 안내 · H: 마을 보기 · 0: 배율 초기화"
	last_input_msec = Time.get_ticks_msec() # opening the app counts as input, so the HUD shows for its first seconds
	queue_redraw()
	for frame in range(4):
		await get_tree().physics_frame
	monitor_panel.view_mode.item_selected.connect(func(_mode: int) -> void: camera_director.update_companion_indicators())
	if live_mode == 1 and not live_sessions.values().has(0) and not orca_slots.values().has(0):
		cast.assign_agent_state(0, "planning")
	if live_mode == 1 and not live_sessions.values().has(1) and not orca_slots.values().has(1):
		cast.assign_agent_state(1, "testing")
	if live_mode == 1 and not live_sessions.values().has(2) and not orca_slots.values().has(2):
		cast.assign_agent_state(2, "planning")


func _process(delta: float) -> void:
	# Focused window: 60 FPS while used, 30 after idle input; the background cap owns max_fps while unfocused. Headless tests keep their own limit.
	if foreground_max_fps < 0 and DisplayServer.get_name() != "headless":
		Engine.max_fps = FRAME_RATE_RULES.foreground_fps((Time.get_ticks_msec() - last_input_msec) / 1000.0)
	if world_events != null:
		world_events._process(delta)
	if expanded_map and not pending_existing_map:
		resident_manager.relocate_resident_homes(true)
	riverside._process(delta)
	if expanded_map:
		district_rest._process(delta)
	if pending_existing_map:
		map_switcher.tick_pending_shrink()
	guest_visitors._process(delta)
	social_director.tick_social(delta)
	resident_manager.tick_resident_greeting(delta)
	resident_manager.tick_resident_completion(delta)
	if ambient_villagers != null:
		ambient_villagers._process(delta)
	mock_demo._process(delta)
	agent_slots.tick_orca_completion(delta)
	agent_slots.tick_long_rest()
	camera_director._process(delta)
	for index in range(agents.size()):
		if live_mode == 1 and not live_sessions.values().has(index) and not orca_slots.values().has(index):
			registry.upsert_mock(index, controllers[index].agent_activity)
	mock_demo.tick_scenario(delta)
	guest_visitors.update_momonga_speech_labels()
	overview.refresh_behavior_detail()
	monitor_refresh_remaining -= delta
	if monitor_refresh_remaining <= 0.0 and monitor_panel != null:
		monitor_refresh_remaining = 0.2
		overview.refresh_monitor()


func _input(event: InputEvent) -> void:
	last_input_msec = Time.get_ticks_msec() # every mouse move, button, key and touchpad gesture reaches _input first
	if house_interior.room.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			house_interior.close()
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
		return
	# F1 must also work while a GUI control has focus or H hides the side panels.
	if event is InputEventKey and event.keycode == KEY_F1:
		if event.pressed and not event.echo:
			control_panel.toggle_controls_help()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	input_router.handle_unhandled_input(event)


# Only Codex currently emits an explicit idle event. Orca status and Claude Stop
# do not establish idle; retain their existing neutral visuals without visiting.
func _confirmed_live_npc_idle(index: int) -> bool:
	var key: String = actor_keys[index]
	var record: Dictionary = registry.records.get(key, {})
	return live_mode != 1 and live_sessions.get(key, -1) == index and not agent_slots.long_resting.has(key) and record.get("provider") == "codex" and record.get("currentActivity") == "idle" and record.get("lastEvent") == "session_idle" and record.get("lifecycle") == "waiting" and record.get("connected", false) and record.get("connectionStatus") == "connected"
