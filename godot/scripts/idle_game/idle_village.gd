extends Node2D
const RamenRoom := preload("res://scripts/idle_game/idle_ramen_room.gd")
const CharacterEngine := preload("res://scripts/idle_game/idle_character_engine.gd")
var character_engine := CharacterEngine.new()
var resident_habits := preload("res://scripts/idle_game/idle_resident_habits.gd").new()
const ActorDestinations := preload("res://scripts/idle_game/idle_actor_destinations.gd")
const IdleSettings := preload("res://scripts/idle_game/idle_settings.gd")
var settings: Dictionary = {}
var settings_panel := PanelContainer.new()
var settings_zoom := HSlider.new()
var settings_audio := CheckButton.new()
var settings_volume := HSlider.new()
var settings_connection := CheckButton.new()
var settings_weather := OptionButton.new()
const WEATHER_OPTIONS := ["auto", "clear", "rain"]
const CENTRAL_JUNCTION := 39
const RAMEN_NORTH_JUNCTION := 77
const RAMEN_NORTH_BYPASS := 94
const RAMEN_NORTH_TRAFFIC_AREA := Rect2(920, 270, 210, 168)
const CENTRAL_VIEW := Rect2(0, 0, 1520, 860)
const IdleFreeRoam := preload("res://scripts/rules/idle_free_roam.gd")
const ExplorationRules := preload("res://scripts/rules/idle_exploration_rules.gd")
const ExplorationChoice := preload("res://scripts/rules/idle_exploration_choice_rules.gd")
var exploration_navigation := preload("res://scripts/idle_game/idle_exploration_navigation.gd").new()
const PAIR_FOLLOW_DISTANCE := 68.0
const EXPLORE_RADIUS := 8.0
const MOB_PRESENTATION_WAIT_SECONDS := 4.0
const CENTRAL_PASSING_AREA := Rect2(545, 330, 600, 276)
const SOUTHWEST_PASSING_AREA := Rect2(245, 920, 215, 215)
const CENTRAL_PASSING_CLEARANCE := 40.0
const EXPLORE_ROAD_CLEARANCE := 30.0
const ExplorationAreas := preload("res://scripts/idle_game/idle_exploration_areas.gd")
var EXPLORATION_AREAS := ExplorationAreas.AREAS
const IdleV2Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
const IdleLifeIntentRules := preload("res://scripts/rules/idle_life_intent_rules.gd")
const IdleEventTrafficRoutes := preload("res://scripts/rules/idle_event_traffic_routes.gd")
const EXPLORE_ACTIVITY := {"goal": [755, 478], "approaches": [61], "duration": 0.35,
	"actor_action": "look", "cue": "주변을 둘러봐요"}
const EVENT_DISTRICT_ALIASES := {"east_walk": "riverside", "southeast_rest": "outer_living"}
const OUTING_RETURN_CUES := {
	"home": "집에 마저 가요", "eat": "먹으러 가던 길이에요", "rest": "쉬러 가던 길이에요",
	"explore_walk": "마을을 마저 둘러봐요", "east_walk": "동쪽 산책길로 돌아가요",
	"event_walk": "가던 곳을 마저 둘러봐요", "river_lookout": "강가로 다시 가요",
	"southeast_rest": "남동쪽 풀밭으로 다시 가요",
	"meadow_rest": "초원 쉼터로 다시 가요",
	"forest_observe": "숲 안쪽을 마저 살펴봐요",
	"bookshop_visit": "헌책방에 가던 길이에요", "exam_study": "책을 읽으러 가던 길이에요",
	"pochette_visit": "포셰트 가게를 마저 둘러봐요", "ramen_help": "가게 도움을 다시 시작해요",
}
const OUTER_ACTIVITIES := {
	"forest_observe": {"goal": [2150, 305], "approaches": [2060], "duration": 12.0,
		"actor_action": "explore_look", "cue": "숲에서 작은 흔적을 살펴요"},
	"meadow_rest": {"goal": [2100, 800], "approaches": [2014], "duration": 12.0,
		"actor_action": "rest", "cue": "초원에서 잠시 숨을 돌려요"},
	"river_lookout": {"goal": [2850, 770], "approaches": [2049], "duration": 14.0,
		"actor_action": "rest", "cue": "동쪽 산책터에서 강을 바라봐요"},
	"southeast_rest": {"goal": [2880, 1240], "approaches": [2050], "duration": 18.0,
		"actor_action": "rest", "cue": "남동쪽 쉼터에서 잠깐 쉬어요"},
}
const IdleEnvironment := preload("res://scripts/idle_game/idle_environment.gd")
var environment_tint := CanvasModulate.new()
var rain_layer := preload("res://scripts/weather_layer.gd").new()
var environment_label := Label.new()
const IdleVisitorState := preload("res://scripts/idle_game/idle_visitor_state.gd")
var visitor_state: RefCounted
var visitor_node: Node2D
var visitor_next_at := 90.0
var visitor_visual_phase := ""
var visitor_heading := Vector2.DOWN
const IdleVenueVisits := preload("res://scripts/idle_game/idle_venue_visits.gd")
var venue_visits: RefCounted
var venue_panel := preload("res://scripts/idle_game/idle_interior_view.gd").new()
var venue_selector := OptionButton.new()
var venue_image := TextureRect.new()
var elephant_dream := preload("res://scripts/idle_game/idle_elephant_dream.gd").new()
var black_clock_star := preload("res://scripts/idle_game/idle_black_clock_star.gd").new()
var shooting_star := preload("res://scripts/idle_game/idle_shooting_star.gd").new()
var venue_caption := Label.new()
var life_events: RefCounted
var life_event_view: RefCounted
const IdleTemporaryRoles := preload("res://scripts/idle_game/idle_temporary_roles.gd")
const IdleTemporaryRoleView := preload("res://scripts/idle_game/idle_temporary_role_view.gd")
var temporary_roles: RefCounted
var temporary_role_view: Node
const LABOR_RECEIPT_SECONDS := 1.5
const TICKET_ENCOUNTERS := ["X25", "X26", "X27", "X28", "X29", "X30"]
const IdleArmorRequests := preload("res://scripts/idle_game/idle_armor_requests.gd")
const IdleArmorHub := preload("res://scripts/idle_game/idle_armor_hub.gd")
var labor_queue: Array[String] = []
var armor_requests := IdleArmorRequests.new()
var armor_hub := IdleArmorHub.new()
var armor_content := {}
var armor_status := Label.new()
var labor_ticket_selector := OptionButton.new()
var armor_reactions := {}
const IdleCanonPlaces := preload("res://scripts/idle_game/idle_canon_places.gd")
const IdleWorldVisualScale := preload("res://scripts/idle_game/idle_world_visual_scale.gd")
const CANON_ACTIVITIES := ["bookshop_visit", "exam_study"]
var canon_places := IdleCanonPlaces.new()
var place_visit_requests := {}
const IdleTrainingGround := preload("res://scripts/idle_game/idle_training_ground.gd")
const FacilityExteriors := preload("res://scripts/idle_game/idle_facility_exteriors.gd")
var training_ground := IdleTrainingGround.new()
var training_observe_until := -1.0
var watched_training_event := "X12"
var training_wait_reason := ""
var pochette_visit_requests := {}
var pochette_request_row := HBoxContainer.new()
const IdleVenueStaff := preload("res://scripts/idle_game/idle_venue_staff.gd")
var venue_staff_sprites := {}
var venue_welcome_until := {}
var ramen_counter_clip := Control.new()
var ramen_counter_staff := IdleEventStaff.new()
var pochette_seated_actor := Sprite2D.new()
var pochette_seated_tween: Tween
var labor_counter_clip := Control.new()
var labor_counter_staff := IdleEventStaff.new()
var venue_actors: Array[Node2D] = []
var legacy_venues := {}
var legacy_houses := {}
const IdlePropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const IdleMapModes := preload("res://scripts/idle_game/idle_map_modes.gd")
const IdleRoster := preload("res://scripts/idle_game/idle_roster.gd")
var world_events: RefCounted
var world_event_adapter: RefCounted
var world_event_next_attempt := 45.0
var ambient_next_start := 0.0
var world_event_catalog := {}
const PochettePajamaVisitor := preload("res://scripts/idle_game/idle_pochette_pajama_visitor.gd")
var pajama_visitor: Sprite2D
const NeighborhoodActor := preload("res://scripts/idle_game/idle_v2_neighborhood_actor.gd")
var background_mobs: Array[Node2D] = []
var neighborhood_passers: Array[Node2D] = []
const IdleEventStaff := preload("res://scripts/idle_game/idle_event_staff.gd")
const IdleWorldEventContext := preload("res://scripts/idle_game/idle_world_event_context.gd")
const IdleWorldEventRules := preload("res://scripts/rules/idle_world_event_rules.gd")
const IdleWorldEventSelection := preload("res://scripts/rules/idle_world_event_selection.gd")
var world_event_weather_state := {}
var world_event_last_positions := {}
const IdleEventStages := preload("res://scripts/idle_game/idle_event_stages.gd")
var world_event_creatures: RefCounted
const IdleExpandedMapLabels := preload("res://scripts/idle_game/idle_expanded_map_labels.gd")
var expanded_map_labels: Node2D
const IdleEventMapExtension := preload("res://scripts/idle_game/idle_event_map_extension.gd")
var background_bush_visit_after := 240.0

signal game_changed(snapshot: Dictionary)

# This scene runs as a village game even when no coding agent is connected.
const IdleResident := preload("res://scripts/idle_game/idle_resident.gd")
const IdleResidentRules := preload("res://scripts/rules/idle_resident_rules.gd")
const IdleRouteGraph := preload("res://scripts/idle_game/idle_route_graph.gd")
const IdleRestorationRules := preload("res://scripts/rules/idle_restoration_rules.gd")
const IdleGardenRules := preload("res://scripts/rules/idle_garden_rules.gd")
const IdleGardenView := preload("res://scripts/idle_game/idle_garden_view.gd")
const IdleLiveSessions := preload("res://scripts/idle_game/idle_live_sessions.gd")
const IdleOrcaSessionAdapter := preload("res://scripts/idle_game/idle_orca_session_adapter.gd")
const IdleCameraController := preload("res://scripts/idle_game/idle_camera_controller.gd")
const IdleDebugOverlay := preload("res://scripts/idle_game/idle_debug_overlay.gd")
const IdleWindowLifecycle := preload("res://scripts/idle_game/idle_window_lifecycle.gd")
const IdleVisibilityPolicy := preload("res://scripts/idle_game/idle_visibility_policy.gd")
const IdleJournal := preload("res://scripts/idle_game/idle_journal.gd")
const IdleLiveSessionRules := preload("res://scripts/rules/idle_live_session_rules.gd")
const LiveAgentBridge := preload("res://scripts/live_agent_bridge.gd")
const CONTENT_PATH := "res://data/idle_game/village.json"
const SAVE_SCHEMA_VERSION := 2
const LIVE_VISIT_SECONDS := 6.0
const LIVE_MANAGER_SECONDS := 1.5
const LIVE_UNIQUE_02_START_SECONDS := 1.0
const LIVE_UNIQUE_02_END_SECONDS := 2.5
const LIVE_ENCOURAGE_DISTANCE := 115.0
const MANAGER_ACTIVITIES := ["coding", "researching", "planning", "reviewing", "testing", "debugging"]
const LIVE_PROVIDERS := ["", "claude", "codex", "orca"]
const LIVE_STATUSES := ["", "working", "approval", "input", "idle", "completed", "failed", "interrupted", "disconnected", "unknown"]

@export_enum("base", "east", "full") var initial_map_mode := "full"
@export var save_path := "user://idle_village.json"
@export var observing_enabled := true
@export var live_bridge_enabled := true
@export var settings_path := "user://idle_settings.cfg"

var materials := 0
var restoration_stage := 0
var lanterns_built := false
var garden_state := {"variant": "", "elapsed_game_seconds": 0.0, "observed_scene": false,
	"cycle": 0, "meal_prepared": false, "meal_served": false, "noticed_stage": 0}
var placed_props := {}
var recovered_props := {}
var prop_placements := {}
var prop_slots := {}
var prop_anchors := {}
var discovered_scenes := {}
var album_seen_count := 0
var resident_states: Array[Dictionary] = []
var restored_routines := {}
var environment_elapsed_offset := 0.0
const MAX_ROUTINE_AGE := 300.0
var activity_log: Array[Dictionary] = []
var game_seconds := 0.0
var save_clock := 0.0
var resident_nodes: Array[Node2D] = []
const DESKTOP_HUD_SIZE := Vector2(1440, 810)
const COMPACT_HUD_SIZE := Vector2(720, 850)
const HUD_EDGE_MARGIN := 12.0
var hud := Control.new()
var compact_hud := false
var lower_hud_controls := []
var hud_panel_origins := {}
var material_label := Label.new()
var album_label := Label.new()
var album_button := Button.new()
var album_panel := PanelContainer.new()
var album_scroll := ScrollContainer.new()
var album_contents := Label.new()
var journal: RefCounted
var journal_next_id := 0
var journal_button := Button.new()
var journal_panel := PanelContainer.new()
var journal_date_filter := OptionButton.new()
var journal_contents := Label.new()
var summary_label := Label.new()
var prop_buttons := {}
var decor_button := Button.new()
var decor_panel := PanelContainer.new()
var decor_actions := {}
var decor_move_actions := {}
var map_button := Button.new()
var roster_button := Button.new()
var settings_button := Button.new()
var roster_panel := PanelContainer.new()
var roster_actions := {}
var roster_summary := Label.new()
const IdleCameraOverlay := preload("res://scripts/idle_game/idle_camera_overlay.gd")
var camera_overlay: Control
var restoration_button := Button.new()
var restoration_label := Label.new()
var garden_label := Label.new()
var garden_buttons := {}
var shared_meal_button := Button.new()
var garden_view: Node2D
var last_visit_report := ""
var summary_expires_at := 0.0
var save_read_only := false
var pair_action := ""
var pair_finished := 0
var pair_session := {}
var narrow_passage_yield := {}
var pair_metrics := {"invited": 0, "started": 0, "completed": 0, "cancelled": 0,
	"max_departure_delta_seconds": 0.0, "max_arrival_wait_seconds": 0.0, "wait_over_20_seconds": 0}
var cushion_owner := -1
var last_friend_time := -INF
var pair_cooldowns := {}
var content: Dictionary = {}
var layout_base_content: Dictionary = {}
var map_base_content: Dictionary = {}
var roster_source_content: Dictionary = {}
var roster_catalog := {}
var roster: RefCounted
var map_mode := "base"
var map_bounds := Rect2(0, 0, 1440, 810)
var map_background := {}
var map_zones := {}
var map_zone_textures := {}
var ground_overrides := {}
var east_texture: Texture2D
var prop_definitions: Dictionary = {}
var prop_textures: Dictionary = {}
var visual_textures: Dictionary = {}
var work_trace_until := {}
var _embedded_grass_plot := -1
var path_graph: AStar2D
var shade_layers: Array[Texture2D] = []
var live_work_texture: Texture2D
var homes_at_night := false
var live_sessions: Node
var live_bridge: Node
var orca_adapter: RefCounted
var camera_controller: Node
var debug_overlay: Control
var window_lifecycle: Node
var live_requests := {}
var live_releases := {}
var live_queue_label := Label.new()
var live_sessions_button := Button.new()
var observation_button := Button.new()
var observation_mode := false
var live_detail_panel := PanelContainer.new()
var live_session_list := ItemList.new()
var live_session_search := LineEdit.new()
var live_provider_filter := OptionButton.new()
var live_view_filter := OptionButton.new()
var live_status_filter := OptionButton.new()
const IdleOrcaHistoryView := preload("res://scripts/idle_game/idle_orca_history_view.gd")
var orca_history_view: PanelContainer
var live_parent_button := Button.new()
var live_child_button := Button.new()
var live_copy_button := Button.new()
var camera_follow_button := Button.new()
var resident_visibility_button := Button.new()
var session_visibility_button := Button.new()
var work_only_button := CheckButton.new()
var hidden_residents := {}
var hidden_sessions := {}
var work_only_mode := false
var live_detail_contents := Label.new()
var live_history_more_button := Button.new()
var live_history_limit := 5
var live_detail_resident := -1
var last_selected_resident := -1
var selected_session_key := ""
var manager_seen := {}


func _load_content() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONTENT_PATH))
	assert(parsed is Dictionary and parsed.has("residents") and parsed.has("activities") and parsed.has("props") and parsed.has("scenes") and parsed.has("settings") and parsed.has("paths") and parsed.has("restoration") and parsed.has("garden") and parsed.has("live_workstation") and parsed.has("live_activity_stations") and parsed.has("live_manager") and parsed.has("visual_assets"), "Invalid idle village content")
	content = parsed
	armor_content = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/armor_hub_content.json"))
	content.activities.merge(armor_content.activities, true)
	var additions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/roster_additions.json"))
	for resident: Dictionary in content.residents:
		roster_catalog[String(resident.id)] = resident.duplicate(true)
	for resident: Dictionary in additions.get("residents", []):
		roster_catalog[String(resident.id)] = resident.duplicate(true)
	for asset_id in additions.get("visual_assets", {}):
		content.visual_assets[asset_id] = additions.visual_assets[asset_id]
	ground_overrides = preload("res://scripts/idle_game/idle_open_ground.gd").load_overrides(content.get("ground_overrides", {}))
	canon_places.configure(JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/canon_places.json")))
	var canon_obstacles: Array = [Rect2(325, 619, 170, 81), Rect2(928, 570, 144, 80), Rect2(780, 400, 80, 85)]
	for resident: Dictionary in roster_catalog.values():
		var visual: Dictionary = resident.get("home_visual", {})
		if not visual.is_empty():
			canon_obstacles.append(Rect2(_point(resident.home) - _point(visual.pivot), _point(visual.size)))
	assert(canon_places.install(content, IdleMapModes.BASE_BOUNDS, canon_obstacles), "Canon place connections must preserve existing paths and obstacles")
	IdlePropLayout.install_cushion_bays(content)
	roster_source_content = content.duplicate(true)
	var legacy_venue_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/venues.json"))
	for item: Dictionary in legacy_venue_data.get("venues", []):
		legacy_venues[String(item.id)] = item
	var legacy_house_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/house_interiors.json"))
	for item: Dictionary in legacy_house_data.get("houses", []):
		for owner in item.get("owners", []):
			legacy_houses[String(owner)] = item
		if item.get("owners", []).is_empty():
			legacy_houses["shared"] = item
	path_graph = IdleRouteGraph.build(content.paths)
	path_graph.set_point_disabled(RAMEN_NORTH_BYPASS, true)
	for asset_id in content.visual_assets:
		var texture: Texture2D = load(String(content.visual_assets[asset_id]))
		assert(texture != null, "Missing idle visual texture: %s" % asset_id)
		visual_textures[asset_id] = texture
	live_work_texture = load(String(content.live_workstation.asset))
	assert(live_work_texture != null, "Missing live workstation texture")
	for definition: Dictionary in content.props:
		var prop_id: String = definition.id
		prop_definitions[prop_id] = definition
		if definition.has("visual"):
			var texture: Texture2D = load(String(definition.visual.asset))
			assert(texture != null, "Missing idle prop texture")
			prop_textures[prop_id] = texture
	for layer_path in content.restoration.stage_layers:
		var layer: Texture2D = load(String(layer_path))
		assert(layer != null, "Missing shared shade layer")
		shade_layers.append(layer)


func _point(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))


func _rebuild_roster_content() -> void:
	map_base_content = roster_source_content.duplicate(true)
	map_base_content.residents = []
	for entry: Dictionary in roster.snapshot().residents:
		var id: String = String(entry.character_id)
		if roster_catalog.has(id):
			map_base_content.residents.append(roster_catalog[id].duplicate(true))


func _add_resident_actor(definition: Dictionary) -> void:
	var actor := IdleResident.new()
	actor.position = _point(definition.home)
	add_child(actor)
	var clip_ids: Array = content.action_clip_ids + definition.get("action_clip_ids", [])
	actor.configure(String(definition.id), String(definition.name), String(definition.walk),
		clip_ids, definition.get("side_walk", {}), visual_textures["work_sack"])
	resident_nodes.append(actor)
	# Residents finish their first home activity at different times.
	var morning_dwell := float(definition.dwell_seconds.get("rest", 2.5))
	var start_delay := 0.75 + morning_dwell * float(posmod(String(definition.id).hash(), 101)) / 50.0
	resident_states.append({"id": definition.id, "action": "home", "phase": "act", "remaining": start_delay,
		"position": actor.position, "goal": actor.position, "goal_id": int(definition.home_node), "visits": 0,
		"recent": [], "recent_goal_ids": [], "used_props": {}, "route": PackedVector2Array(), "route_index": 0,
		"pending_pair": "", "last_work_time": -INF, "work_visits": 0, "growth_notice_stage": 0,
		"night_mat_sleeping": false, "last_meal_at": game_seconds, "last_rest_at": game_seconds,
		"need_rhythm": 0.85 + float(posmod(String(definition.id).hash(), 7)) * 0.05})
	var routine: Dictionary = restored_routines.get(String(definition.id), {})
	if not routine.is_empty():
		var state: Dictionary = resident_states.back()
		state.last_meal_at = game_seconds - float(routine.meal_age)
		state.last_rest_at = game_seconds - float(routine.rest_age)
		if routine.has("companion"):
			state.last_companion = routine.companion
		restored_routines.erase(String(definition.id))
	actor.play_action("home", Vector2.DOWN)


func _temporary_clip_ids() -> Array:
	var selected: Array = content.action_clip_ids.duplicate()
	for candidate in roster_catalog.values():
		for clip_id in candidate.get("action_clip_ids", []):
			if clip_id not in selected:
				selected.append(clip_id)
	return selected


func _ready() -> void:
	add_child(exploration_navigation)
	add_child(shooting_star)
	_load_content()
	roster = IdleRoster.new()
	map_base_content = content.duplicate(true)
	layout_base_content = content.duplicate(true)
	_apply_map_mode(initial_map_mode)
	prop_slots = IdlePropLayout.default_slots(content)
	prop_slots["cushion_side"] = IdlePropLayout.CUSHION_SIDE
	prop_slots["snack_side"] = {"goal": [820, 755], "anchor": [800, 725], "approaches": [55, 56], "allowed": ["snack_basket"]}
	prop_slots["tidy_side"] = {"goal": [1155, 550], "anchor": [1155, 550], "approaches": [48, 58], "allowed": ["tidy_basket"]}
	venue_visits = IdleVenueVisits.new()
	settings = IdleSettings.load_settings(settings_path) if DisplayServer.get_name() != "headless" or settings_path != IdleSettings.DEFAULT_PATH else IdleSettings.defaults()
	hidden_residents = settings.hidden_residents.duplicate(true)
	var world_catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	life_events = preload("res://scripts/idle_game/idle_life_events.gd").new()
	var life_catalog: Dictionary = world_catalog.duplicate(true)
	life_catalog.events = life_catalog.events.filter(func(event: Dictionary) -> bool: return event.id != "C")
	life_events.configure(life_catalog)
	life_event_view = preload("res://scripts/idle_game/idle_life_event_view.gd").new()
	world_events = preload("res://scripts/idle_game/idle_world_events.gd").new()
	world_event_adapter = preload("res://scripts/idle_game/idle_world_event_adapter.gd").new()
	world_event_creatures = preload("res://scripts/idle_game/idle_event_creature_pool.gd").new()
	var expanded_catalog_path := "res://data/idle_game/expanded_world_events.json"
	if FileAccess.file_exists(expanded_catalog_path):
		var expansion: Variant = JSON.parse_string(FileAccess.get_file_as_string(expanded_catalog_path))
		if expansion is Dictionary and expansion.get("events") is Array:
			world_catalog.events.append_array(expansion.events)
	world_catalog.events.append_array(preload("res://data/idle_game/relationship_world_events.json").data.events)
	world_event_catalog = world_catalog.duplicate(true)
	world_event_catalog.events = world_event_catalog.events.filter(
		func(event: Dictionary) -> bool: return String(event.id) not in ["V22", "V23"])
	for event: Dictionary in world_event_catalog.events:
		if not event.has("stage"):
			continue
		_project_event_layout(event)
		for step: Dictionary in event.performance.steps:
			if step.get("do") == "walk_to" and step.get("who") != "creature" and not event.get("require_arrival_ack", false):
				step.timeout = maxf(float(step.get("timeout", 0)), 60.0)
	world_event_creatures.configure(world_event_catalog, self)
	world_events.configure(world_event_catalog)
	journal = IdleJournal.new()
	var journal_content := content.duplicate(true)
	journal_content.residents = roster_catalog.values()
	journal_content.residents.append_array([
		{"id": "mob", "name": "마을 주민"}, {"id": "mob2", "name": "마을 주민 친구"}])
	for event: Dictionary in world_catalog.events:
		journal_content.activities["ambient_" + String(event.id)] = {"cue": event.title, "paired": not event.get("witnesses", []).is_empty()}
	journal_content.activities.merge(OUTER_ACTIVITIES)
	journal_content.activities["explore_walk"] = EXPLORE_ACTIVITY
	journal_content.activities["rain_shelter"] = {"cue": "그늘막 아래서 비를 피했어요"}
	for request_id: String in armor_content.requests:
		journal_content.activities["armor_" + request_id] = {"cue": armor_content.requests[request_id].messages.completed}
	journal.configure(journal_content)
	_load_game()
	_rebuild_roster_content()
	_apply_map_mode(map_mode)
	_apply_prop_layout()
	armor_hub.configure(content.activities, path_graph, visual_textures["noodle_table"])
	for event: Dictionary in world_event_catalog.events:
		_project_shop_event_layout(event)
	_build_ui()
	garden_view = IdleGardenView.new()
	add_child(garden_view)
	garden_view.configure(content.garden)
	_refresh_garden_view()
	# Attach background actors first so a passing resident stays legible.
	for entry: Dictionary in NeighborhoodActor.ROAD_ROLES:
		var mob := NeighborhoodActor.new()
		add_child(mob)
		if mob.begin(path_graph, entry):
			background_mobs.append(mob)
		else:
			mob.queue_free()
	for walk: Dictionary in NeighborhoodActor.WALKS:
		var passer := NeighborhoodActor.new()
		add_child(passer)
		if passer.begin(path_graph, walk):
			neighborhood_passers.append(passer)
		else:
			passer.queue_free()
	for definition: Dictionary in content.residents:
		_add_resident_actor(definition)
	visitor_state = IdleVisitorState.new()
	visitor_state.configure(path_graph.get_point_path(1, 35), 95.0, 30.0)
	visitor_node = IdleResident.new()
	visitor_node.position = visitor_state.snapshot().position
	add_child(visitor_node)
	visitor_node.configure("kurimanju", "쿠리만쥬 · 방문", "res://assets/candidates/kurimanju_v1_walk_runtime/walk.res", _temporary_clip_ids())
	visitor_node.visible = false
	for staff_id in ["ramen", "pochette", "labor"]:
		var staff_actor := IdleEventStaff.new()
		var staff_position: Vector2 = armor_hub.anchors[staff_id].staff
		add_child(staff_actor)
		var display_height := IdleEventStaff.RAMEN_OUTDOOR_BODY_HEIGHT if staff_id == "ramen" else IdleEventStaff.BODY_HEIGHT
		if staff_actor.configure(staff_id + "_armor", staff_position, display_height):
			staff_actor.z_index = 2
			venue_staff_sprites[staff_id] = staff_actor
			staff_actor.modulate.a = 0.0
		else:
			staff_actor.queue_free()
	var stall: Rect2 = armor_hub._booth_rects.pochette
	pochette_seated_actor.texture = preload("res://assets/candidates/pochette_facade_tv_gemini_20261127/seated.png")
	pochette_seated_actor.position = Vector2(stall.get_center().x, stall.end.y - 34.0)
	pochette_seated_actor.scale = Vector2.ONE * (60.0 / pochette_seated_actor.texture.get_height())
	pochette_seated_actor.z_index = 2
	add_child(pochette_seated_actor)
	pajama_visitor = PochettePajamaVisitor.new()
	pajama_visitor.name = "PochettePajamaVisitor"
	pajama_visitor.configure(Vector2(stall.position.x - 31.0, stall.end.y - 26.0))
	add_child(pajama_visitor)
	var labor_position: Vector2 = armor_hub.anchors.labor.staff
	labor_counter_clip.position = labor_position + Vector2(-38, -83)
	labor_counter_clip.size = Vector2(76, 40)
	labor_counter_clip.clip_contents = true
	labor_counter_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labor_counter_clip.z_index = 2
	add_child(labor_counter_clip)
	labor_counter_clip.add_child(labor_counter_staff)
	labor_counter_staff.configure("labor_armor", Vector2(38, 92))
	labor_counter_staff.scale = Vector2.ONE * 0.70
	_configure_world_event_adapter()
	temporary_roles = IdleTemporaryRoles.new()
	temporary_role_view = IdleTemporaryRoleView.new()
	add_child(temporary_role_view)
	var temporary_area: Dictionary = content.temporary_role_area
	var temporary_destinations: Array[int] = []
	temporary_destinations.assign(temporary_area.approaches.map(func(id: Variant) -> int: return int(id)))
	temporary_role_view.configure(self, path_graph, int(temporary_area.entrance), temporary_destinations,
		_temporary_clip_ids(), float(temporary_area.spawn_clearance))
	var workstation := Sprite2D.new()
	var station_rect: Array = content.live_workstation.rect
	workstation.texture = live_work_texture
	var station_size := Vector2(float(station_rect[2]), float(station_rect[3]))
	var station_seats: Array = content.live_workstation.approaches
	var station_foot: Vector2 = path_graph.get_point_position(int(station_seats[0]))
	var table_surface := Vector2(float(station_rect[0]) + station_size.x / 2.0, station_foot.y - IdleWorldVisualScale.TABLETOP_RISE)
	var station_destination := IdleWorldVisualScale.tabletop_destination(station_size, table_surface, 0.34)
	workstation.position = station_destination.get_center()
	workstation.scale = Vector2(float(station_rect[2]) / live_work_texture.get_width(),
		float(station_rect[3]) / live_work_texture.get_height())
	workstation.z_index = 1
	add_child(workstation)
	_layout_resident_labels()
	camera_controller = IdleCameraController.new()
	add_child(camera_controller)
	camera_controller.configure($Camera2D, map_bounds, resident_nodes)
	camera_overlay = IdleCameraOverlay.new()
	$UI.add_child(camera_overlay)
	camera_overlay.configure(camera_controller)
	camera_overlay.zoom_changed.connect(_remember_camera_zoom)
	camera_overlay.minimap.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_apply_camera_zoom(float(settings.camera_zoom))
	if map_mode == "full":
		camera_controller.frame_area(CENTRAL_VIEW, FileAccess.file_exists(settings_path))
		settings.camera_zoom = camera_controller.camera.zoom.x / camera_controller.full_zoom
	_apply_audio_settings()
	expanded_map_labels = IdleExpandedMapLabels.new()
	add_child(expanded_map_labels)
	expanded_map_labels.configure(map_mode, map_zones, path_graph)
	queue_redraw()
	_refresh_ui()
	_setup_live_sessions()
	debug_overlay = IdleDebugOverlay.new()
	hud.add_child(debug_overlay)
	debug_overlay.configure(self)
	for panel in [album_panel, journal_panel, decor_panel, live_detail_panel, venue_panel,
			roster_panel, settings_panel, orca_history_view, debug_overlay.help_panel, debug_overlay.debug_panel]:
		hud_panel_origins[panel] = panel.position
		if panel != venue_panel:
			panel.resized.connect(_place_hud_panel.bind(panel))
	lower_hud_controls = [decor_button, restoration_button, restoration_label, garden_label,
		shared_meal_button, observation_button, live_sessions_button, camera_overlay.minimap]
	lower_hud_controls.append_array(prop_buttons.values())
	lower_hud_controls.append_array(garden_buttons.values())
	get_viewport().size_changed.connect(_layout_hud)
	_layout_hud()
	window_lifecycle = IdleWindowLifecycle.new()
	add_child(window_lifecycle)
	window_lifecycle.configure(self)


func _physics_process(delta: float) -> void:
	# Paused/manual simulations advance explicitly through tick_game().
	if is_processing():
		tick_game(delta)


func _process(delta: float) -> void:
	camera_controller.set_live_indices(live_sessions.snapshot().slots.keys())
	camera_controller.tick(delta)
	camera_overlay.refresh()
	preload("res://scripts/idle_game/idle_hud_resident_clearance.gd").refresh(get_viewport(), resident_nodes, lower_hud_controls)
	window_lifecycle.tick(delta)
	if debug_overlay.debug_panel.visible:
		debug_overlay.refresh()


func _input(event: InputEvent) -> void:
	if window_lifecycle != null:
		window_lifecycle.on_input(event)


var map_press_position := Vector2.INF
var map_dragging := false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if live_detail_panel.visible and event.keycode in [KEY_BRACKETLEFT, KEY_BRACKETRIGHT]:
			if not get_viewport().gui_get_focus_owner() is LineEdit:
				_step_live_selection(-1 if event.keycode == KEY_BRACKETLEFT else 1)
				get_viewport().set_input_as_handled()
				return
		if event.keycode == KEY_F1:
			debug_overlay.toggle_help()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F2:
			debug_overlay.toggle_debug()
			get_viewport().set_input_as_handled()
			return
		if event.keycode in [KEY_T, KEY_G]:
			camera_controller.set_live_indices(live_sessions.snapshot().slots.keys())
			if event.keycode == KEY_T:
				camera_controller.toggle_tour()
			else:
				camera_controller.toggle_group()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F:
			_toggle_camera_follow()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			map_press_position = Vector2.INF
			map_dragging = false
		elif map_press_position.is_finite():
			var displacement: Vector2 = event.relative if map_dragging else event.position - map_press_position
			if map_dragging or displacement.length() >= 6.0:
				map_dragging = true
				var camera: Camera2D = camera_controller.camera
				camera_controller.move_to(camera.global_position - displacement / camera.zoom)
				get_viewport().set_input_as_handled()
				return
	if camera_controller.handle_input(event):
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_remember_camera_zoom()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		_toggle_observation_mode()
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		map_press_position = event.position
		map_dragging = false
		get_viewport().set_input_as_handled()
		return
	var is_click := map_press_position.is_finite() and not map_dragging and map_press_position.distance_to(event.position) < 6.0
	map_press_position = Vector2.INF
	map_dragging = false
	if not is_click:
		return
	var world_click: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
	for index in range(resident_nodes.size() - 1, -1, -1):
		if not resident_nodes[index].visible:
			continue
		var world_point: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
		if resident_nodes[index].sprite_bounds().grow(12.0).has_point(world_point):
			live_detail_resident = index
			last_selected_resident = index
			selected_session_key = ""
			live_session_list.deselect_all()
			live_detail_panel.visible = true
			_refresh_live_session_list()
			_refresh_live_detail()
			get_viewport().set_input_as_handled()
			return
	for key in temporary_role_view.snapshot():
		var actor: Node2D = temporary_role_view.snapshot()[key].actor
		if actor.sprite_bounds().grow(12.0).has_point(world_click):
			selected_session_key = String(key)
			live_detail_resident = -1
			live_detail_panel.visible = true
			_refresh_live_session_list()
			_refresh_live_detail()
			get_viewport().set_input_as_handled()
			return
	for index in range(content.residents.size()):
		if world_click.distance_to(_point(content.residents[index].home)) <= 55.0:
			venue_selector.select(index + 1)
			_open_venue_panel()
			get_viewport().set_input_as_handled()
			return
	var training_role: String = training_ground.hit_test(world_click)
	if not training_role.is_empty():
		request_training_observation("V30" if training_role == "encounter" else "X12")
		get_viewport().set_input_as_handled()
		return
	var canon_activity: String = canon_places.hit_test(world_click)
	if not canon_activity.is_empty():
		venue_selector.select(content.residents.size() + 3 + CANON_ACTIVITIES.find(canon_activity))
		_open_venue_panel()
		get_viewport().set_input_as_handled()
		return
	var armor_place: String = armor_hub.hit_test(world_click)
	if not armor_place.is_empty():
		venue_selector.select(0 if armor_place == "ramen" else content.residents.size() + (1 if armor_place == "pochette" else 2))
		_open_venue_panel()
		get_viewport().set_input_as_handled()
		return
	if world_click.distance_to(_point(content.activities.eat.goal)) <= 90.0:
		venue_selector.select(0)
		_open_venue_panel()
		get_viewport().set_input_as_handled()
		return
	if world_click.distance_to(_point(content.activities.pochette_visit.goal)) <= 70.0:
		venue_selector.select(content.residents.size() + 1)
		_open_venue_panel()
		get_viewport().set_input_as_handled()
		return


func tick_game(delta: float) -> void:
	if save_read_only:
		return
	var remaining := maxf(0.0, delta)
	while remaining > 0.0:
		var step := minf(remaining, 0.25)
		remaining -= step
		game_seconds += step
		shooting_star.tick(step, _environment_state(), map_zones, game_seconds)
		for goal_id in work_trace_until.keys():
			if float(work_trace_until[goal_id]) <= game_seconds:
				work_trace_until.erase(goal_id)
				queue_redraw()
		for action in pair_cooldowns.keys():
			var remaining_cooldown: float = float(pair_cooldowns[action]) - step
			if remaining_cooldown <= 0.0:
				pair_cooldowns.erase(action)
			else:
				pair_cooldowns[action] = remaining_cooldown
		live_sessions.tick(step)
		_tick_temporary_roles(step)
		_tick_visitor(step)
		if is_instance_valid(pajama_visitor):
			pajama_visitor.tick(step)
		var patrol_walkers: Array = resident_nodes + background_mobs + neighborhood_passers + temporary_role_view.walking_actors()
		for mob in background_mobs:
			mob.tick(step, patrol_walkers, _allows_temporary_detour)
		for passer in neighborhood_passers:
			passer.tick_walk(step, patrol_walkers, _allows_temporary_detour)
		if not String(garden_state.variant).is_empty():
			garden_state = IdleGardenRules.advance_elapsed(garden_state, step)
			_refresh_garden_view()
		_tick_background_bush_visit()
		for mob in background_mobs:
			mob.tick_routine(step, path_graph, patrol_walkers, _allows_temporary_detour)
		_maybe_yield_narrow_passage()
		character_engine.tick(self, step)
		resident_habits.tick(self)
		_update_venue_staff()
		save_clock += step
		if save_clock >= 15.0:
			save_clock = 0.0
			_save_game()
	_layout_resident_labels()
	_update_environment()
	_refresh_embedded_grass()
	var room_selection := venue_selector.selected
	var chiikawa_room: bool = (venue_panel.visible and room_selection > 0
		and room_selection <= content.residents.size() and content.residents[room_selection - 1].id == "chiikawa")
	black_clock_star.position = _room_point(Vector2(963, 688), Vector2(1672, 941))
	if venue_panel.visible:
		for room_actor in venue_actors:
			venue_panel.refresh_message(room_actor)
			RamenRoom.place_diner_message(room_actor)
	var sky := _environment_state()
	var is_night: bool = sky.period == "night"
	black_clock_star.tick(maxf(delta, 0.0), is_night, chiikawa_room)
	var dreaming := false
	if chiikawa_room and is_night and float(sky.phase) >= 0.88:
		var visit: Dictionary = venue_visits.snapshot().get("chiikawa", {})
		dreaming = visit.get("venue_id") == "home" and visit.get("phase") == "staying"
	elephant_dream.position = _room_point(Vector2(661, 530), Vector2(1672, 941))
	elephant_dream.tick(maxf(delta, 0.0), is_night, dreaming and black_clock_star.remaining <= 0.0)
	_refresh_ui()


func _tick_background_bush_visit() -> void:
	if background_mobs.is_empty() or game_seconds < background_bush_visit_after \
			or String(garden_state.variant).is_empty() \
			or IdleGardenRules.next_stage(garden_state, content.garden) < 1:
		return
	var mob: Node2D = background_mobs[0]
	if mob.claimed or mob.interacting or not mob.visible:
		return
	var bush := _point(content.garden.point)
	if mob.position.distance_to(bush) > 100.0:
		if mob.route.is_empty():
			mob.walk_to(61)
		return
	if mob.route.is_empty() and mob.start_interaction("bush", 18.0, bush):
		background_bush_visit_after = game_seconds + 180.0


func _layout_resident_labels() -> void:
	var actors: Array = resident_nodes.filter(func(actor: Node2D) -> bool: return actor.visible)
	if temporary_role_view != null:
		for item: Dictionary in temporary_role_view.snapshot().values():
			if item.actor.visible:
				actors.append(item.actor)
	var obstacles: Array[Rect2] = []
	var urgent: Array = []
	var live: Array = []
	var routine: Array = []
	var selected := _selected_resident_index() if live_detail_panel.visible else -1
	var selected_actor: Node2D = resident_nodes[selected] if selected >= 0 else null
	for actor: Node2D in actors:
		obstacles.append(actor.sprite_bounds())
		var badge: String = actor.session_badge_label.text if actor.session_badge_label.visible else ""
		if badge.contains("승인 대기") or badge.contains("입력 대기"):
			urgent.append(actor)
		elif actor == selected_actor or not badge.is_empty():
			live.append(actor)
		else:
			routine.append(actor)
	if expanded_map_labels != null:
		expanded_map_labels.avoid_resident_bodies(obstacles)
	obstacles.append(armor_hub.facility_label_rect("labor").grow(4.0))
	for actor: Node2D in urgent + live + routine:
		var index := resident_nodes.find(actor)
		var resting_under_shade: bool = index >= 0 and pair_action == "shared_shade" \
			and resident_states[index].action == "shared_shade" and resident_states[index].phase == "act"
		_place_resident_labels(actor, obstacles, -40 if resting_under_shade else 0,
			actor == selected_actor, actor in urgent)


func _place_resident_labels(actor: Node2D, obstacles: Array[Rect2], base_rise: int,
		keep_name: bool, is_urgent: bool) -> void:
	var rises := [0, -34, -68, -102, 48, 88, 128] if is_urgent or keep_name else [0, -34, -68, -102, 48]
	for reduced: bool in [false, true]:
		actor.set_label_density(reduced, false, keep_name)
		for rise: int in rises:
			for shift: int in [0, -42, 42, -84, 84, -126, 126, -172, 172]:
				actor.place_safe_labels(shift, base_rise + rise)
				var rects: Array[Rect2] = actor.label_rects()
				if rects.all(func(rect: Rect2) -> bool:
					return map_bounds.encloses(rect) and not obstacles.any(func(other: Rect2) -> bool: return other.intersects(rect))):
					obstacles.append_array(rects)
					return
	# The session HUD and detail keep the Provider state even when a map label has no safe place.
	actor.set_label_density(true, true)


func _tick_visitor(delta: float) -> void:
	if visitor_state == null:
		return
	if roster != null and not roster.available().has("kurimanju"):
		visitor_node.visible = false
		return
	var before: Dictionary = visitor_state.snapshot()
	if before.phase in ["idle", "done"] and game_seconds >= visitor_next_at:
		if visitor_state.start():
			visitor_visual_phase = ""
	visitor_state.tick(delta)
	var current: Dictionary = visitor_state.snapshot()
	visitor_node.visible = bool(current.visible)
	visitor_node.position = current.position
	if current.phase == "done" and before.phase != "done":
		visitor_next_at = game_seconds + 180.0
	if not current.visible:
		return
	if current.phase != visitor_visual_phase or current.direction.distance_to(visitor_heading) > 0.5:
		visitor_heading = current.direction
		visitor_visual_phase = current.phase
		visitor_node.play_action("walk" if current.phase in ["arriving", "leaving"] else "eat", visitor_heading)
		if current.phase == "visiting":
			visitor_node.show_cue("라멘을 먹으러 왔어요", 3.0)


func _tick_temporary_roles(delta: float) -> void:
	if live_sessions == null or temporary_roles == null:
		return
	var snapshot: Dictionary = live_sessions.snapshot()
	var resident_keys: Array = []
	for lease in snapshot.slots.values():
		resident_keys.append(String(lease.key))
	var policy: Dictionary = temporary_roles.reconcile(snapshot)
	var occupied_cast: Array = []
	for resident: Dictionary in content.residents:
		occupied_cast.append(String(resident.id))
	if visitor_node != null and visitor_node.visible:
		occupied_cast.append("kurimanju")
	temporary_role_view.sync(policy, snapshot.records, resident_keys, occupied_cast,
		_labor_reservations(ActorDestinations.occupied(resident_states, []), -1), hidden_sessions, resident_nodes + neighborhood_passers)
	temporary_role_view.tick(delta, resident_nodes + neighborhood_passers, _allows_temporary_detour)


func _allows_temporary_detour(from: Vector2, to: Vector2) -> bool:
	return _field_segment_clear(from, to, _exploration_blockers())


func _update_venue_staff() -> void:
	if venue_visits == null:
		return
	for staff_id in armor_reactions.keys():
		if float(armor_reactions[staff_id].until) <= game_seconds:
			armor_reactions.erase(staff_id)
			queue_redraw()
	var manager_intake := resident_states.any(func(state: Dictionary) -> bool: return state.phase == "live_manager")
	var visits: Dictionary = venue_visits.snapshot()
	var current: Dictionary = IdleVenueStaff.states(visits, manager_intake, resident_states,
		armor_reactions, game_seconds, venue_welcome_until)
	var checking_grass: bool = current.labor.pose == "work"
	var active: Dictionary = world_events.snapshot() if world_events != null else {}
	var event_staff: String = active.get("bindings", {}).get("staff", {}).get("id", "")
	for staff_id in venue_staff_sprites:
		var actor: Node2D = venue_staff_sprites[staff_id]
		var asset: String = String(current[staff_id].asset)
		actor.modulate.a = 1.0 if event_staff == staff_id + "_armor" else 0.0
		if staff_id == "pochette":
			pochette_seated_actor.visible = event_staff != "pochette_armor"
			if pochette_seated_actor.visible and pochette_seated_actor.get_meta("asset", "") != asset:
				pochette_seated_actor.set_meta("asset", asset)
				if pochette_seated_tween != null:
					pochette_seated_tween.kill()
				var offset := 5.0 if asset == IdleVenueStaff.ASSETS.pochette.work else 0.0
				if asset == IdleVenueStaff.ASSETS.pochette.welcome:
					offset = -3.0
				pochette_seated_tween = create_tween()
				pochette_seated_tween.tween_property(pochette_seated_actor, "offset:x", offset / pochette_seated_actor.scale.x, 0.24)
		if staff_id == "labor":
			labor_counter_clip.visible = event_staff != "labor_armor"
			if labor_counter_clip.visible and labor_counter_staff.get_meta("asset", "") != asset:
				if labor_counter_staff.set_job_pose(asset, 5.0 if checking_grass else 0.0):
					labor_counter_staff.set_meta("asset", asset)
		if actor.get_meta("asset", "") != asset and active.is_empty():
			var changed: bool = actor.set_job_pose(asset, 8.0 if asset == IdleVenueStaff.ASSETS.pochette.work else 0.0) \
				if staff_id == "pochette" else actor.set_pose(asset)
			if changed:
				actor.set_meta("asset", asset)
	_update_ramen_counter(String(current.ramen.asset), event_staff == "ramen_armor")


func _update_ramen_counter(asset: String, outdoor: bool) -> void:
	ramen_counter_clip.visible = venue_panel.visible and venue_selector.selected == 0
	ramen_counter_staff.visible = not outdoor
	if not ramen_counter_clip.visible:
		return
	ramen_counter_clip.size = Vector2(venue_image.size.x, RamenRoom.COUNTER_EDGE_Y)
	ramen_counter_staff.position = RamenRoom.OWNER_FEET
	if ramen_counter_staff.get_meta("asset", "") != asset:
		if ramen_counter_staff.set_job_pose(asset, 15.0 if asset == IdleVenueStaff.ASSETS.ramen.work else 0.0):
			ramen_counter_staff.set_meta("asset", asset)


func _event_observations() -> Array:
	var observations: Array = []
	for index in range(resident_states.size()):
		var state: Dictionary = resident_states[index]
		var id: String = String(state.id)
		var at_rest: bool = state.action == "rest"
		var at_home: bool = state.action == "home"
		var available: bool = (at_rest or at_home) and state.phase in ["act", "dwell"] \
			and character_engine.permits_event(self, index)
		observations.append({"id": id, "position": resident_nodes[index].position,
			"zone": "rest" if at_rest else "hamlet" if at_home else "other",
			"available": available, "stationary": available, "ai_busy": live_requests.has(index)})
	return observations


func _tick_life_events(delta: float) -> void:
	if life_events == null or (world_events != null and not world_events.snapshot().is_empty()):
		return
	var observations := _event_observations()
	var period: String = String(_environment_state().period)
	var observed: bool = observing_enabled and window_lifecycle.focused \
		and (DisplayServer.get_name() == "headless" or DisplayServer.window_can_draw())
	var active: Dictionary = life_events.snapshot()
	if active.is_empty():
		if game_seconds < ambient_next_start or resident_states.any(_waiting_for_ticket_encounter):
			return
		active = life_events.try_start(observations, game_seconds, period, observed)
		if not active.is_empty():
			life_event_view.apply(active, resident_nodes)
		return
	var result: Dictionary = life_events.advance(delta, observations, game_seconds, period, observed)
	if result.get("status", "") == "running":
		life_event_view.apply(result.event, resident_nodes)
		return
	life_event_view.clear()
	ambient_next_start = game_seconds + 12.0
	if result.get("status", "") != "completed" or not bool(result.event.get("observed", false)):
		return
	var event: Dictionary = result.event
	if journal.record({"event_id": String(event.event_id), "source": "virtual_life",
		"status": "completed", "observed": true, "action": "ambient_" + String(event.id),
		"resident_ids": event.resident_ids, "scene_id": "",
		"at": int(Time.get_unix_time_from_system())}):
		if journal_panel.visible:
			_refresh_journal_panel()
		_refresh_ui()


func _configure_world_event_adapter() -> void:
	if world_event_adapter == null:
		return
	if world_events != null and not world_events.snapshot().is_empty():
		world_events.cancel(game_seconds, "world_changed")
	for mob in background_mobs:
		if mob.claimed:
			mob.release()
	var actors := {}
	for actor in resident_nodes:
		actors[String(actor.character_id)] = actor
	for index in range(background_mobs.size()):
		actors["mob" if index == 0 else "mob2"] = background_mobs[index]
	for staff_id in venue_staff_sprites:
		actors[staff_id + "_armor"] = venue_staff_sprites[staff_id]
	world_event_adapter.configure(actors, path_graph, Callable(self, "_world_event_route_allowed"), self,
		Callable(self, "_world_event_step_allowed").bind(actors),
		Callable(self, "_world_event_plan_path").bind(actors))
	if world_event_creatures != null:
		world_event_creatures.release()
	if world_events != null:
		var saved_cooldowns: Dictionary = world_events.save_snapshot(game_seconds)
		world_events.configure(world_event_catalog, world_event_adapter.capabilities(), game_seconds)
		world_events.load_snapshot(saved_cooldowns, game_seconds)


func _world_event_route_allowed(actor_id: String, points: PackedVector2Array) -> bool:
	if save_read_only or points.is_empty():
		return false
	for index in range(resident_states.size()):
		if String(resident_states[index].id) == actor_id and (live_requests.has(index) or live_releases.has(index)
				or (not pair_session.is_empty() and pair_session.indices.has(index))):
			return false
	for point in points:
		if not point.is_finite() or not map_bounds.has_point(point):
			return false
	return true


func _world_event_step_allowed(actor_id: String, from: Vector2, to: Vector2, actors: Dictionary) -> bool:
	if not _world_event_route_allowed(actor_id, PackedVector2Array([to])):
		return false
	var actor: Node2D = actors.get(actor_id, world_event_adapter.spawned_actor(actor_id))
	if not is_instance_valid(actor):
		return false
	var participants := {}
	for binding: Dictionary in world_events.snapshot().get("bindings", {}).values():
		participants[String(binding.id)] = true
	var scene_partners: Array = []
	var passers: Array = neighborhood_passers.duplicate()
	for id: String in actors:
		if participants.has(id):
			scene_partners.append(actors[id])
		else:
			passers.append(actors[id])
	if temporary_role_view != null:
		passers.append_array(temporary_role_view.walking_actors())
	var lane: Vector2 = CharacterEngine.foot_position(actor) - actor.position
	var foot := from + lane
	var next_foot := to + lane
	var clearance := CENTRAL_PASSING_CLEARANCE if CENTRAL_PASSING_AREA.has_point(foot) \
		and CENTRAL_PASSING_AREA.has_point(next_foot) else 24.0
	var clear: bool = CharacterEngine.step_clear(foot, next_foot, passers, actor, clearance) \
		and CharacterEngine.step_clear(foot, next_foot, scene_partners, actor, EXPLORE_RADIUS * 2.0)

	return clear


func _world_event_plan_path(actor_id: String, from: Vector2, points: PackedVector2Array, actors: Dictionary) -> PackedVector2Array:
	var actor: Node2D = actors.get(actor_id, world_event_adapter.spawned_actor(actor_id))
	if not is_instance_valid(actor) or points.is_empty():
		return points
	var lane: Vector2 = CharacterEngine.foot_position(actor) - actor.position
	var foot := from + lane
	var participants := {}
	for binding: Dictionary in world_events.snapshot().get("bindings", {}).values():
		participants[String(binding.id)] = true
	var occupants: Array = []
	for id: String in actors:
		var other: Node2D = actors[id]
		if other == actor or not is_instance_valid(other) or not other.visible:
			continue
		var position := CharacterEngine.foot_position(other)
		var clearance := EXPLORE_RADIUS * 2.0 if participants.has(id) else \
			(CENTRAL_PASSING_CLEARANCE if CENTRAL_PASSING_AREA.has_point(position) else 24.0)
		occupants.append({"position": position, "radius": clearance})
	var passers: Array = neighborhood_passers.duplicate()
	if temporary_role_view != null:
		passers.append_array(temporary_role_view.walking_actors())
	for other: Node2D in passers:
		var position := CharacterEngine.foot_position(other)
		occupants.append({"position": position, "radius": CENTRAL_PASSING_CLEARANCE if CENTRAL_PASSING_AREA.has_point(position) else 24.0})
	var feet := PackedVector2Array()
	for point in points:
		feet.append(point + lane)
	var direct_clear := func(a: Vector2, b: Vector2) -> bool:
		return _world_event_step_allowed(actor_id, a - lane, b - lane, actors)
	var blockers := _exploration_blockers()
	# A booked district clearing is an authored scene floor, not a general
	# shortcut across its dedicated approach. Only detours wholly inside it pass.
	var stage: Dictionary = world_events.snapshot().get("bindings", {}).get("stage", {})
	var scene_floor := Rect2()
	var stage_id := String(stage.get("id", ""))
	var zone_id := stage_id.trim_prefix("zone:")
	if stage_id.begins_with("zone:") and map_zones.has(zone_id):
		scene_floor = map_zones[zone_id].bounds.grow(-EXPLORE_RADIUS)
	var detour_clear := func(a: Vector2, b: Vector2) -> bool:
		if IdlePropLayout.segment_intersects_rect(a, b, IdleRouteGraph.WalkableLand.PROTECTED_PASSAGE.grow(EXPLORE_RADIUS)):
			return false
		var inside_scene: bool = scene_floor.has_area() and scene_floor.has_point(a) and scene_floor.has_point(b)
		if not inside_scene and not IdleRouteGraph.WalkableLand.allows_segment(a, b, map_mode, EXPLORE_RADIUS):
			return false
		return not blockers.any(func(rect: Rect2) -> bool:
			return IdlePropLayout.segment_intersects_rect(a, b, rect.grow(EXPLORE_RADIUS)))
	var planned := IdleEventTrafficRoutes.plan(foot, feet, occupants, direct_clear, detour_clear)
	for index in planned.size():
		planned[index] -= lane
	return planned


func _world_zone(point: Vector2, action: String) -> String:
	for zone in map_zones:
		if map_zones[zone].bounds.has_point(point):
			# New destinations use the same event taxonomy as the neighboring districts.
			return String(EVENT_DISTRICT_ALIASES.get(zone, zone))
	if point.x >= 1440.0 and map_mode in ["east", "full"]:
		return "east_trail"
	if map_mode in ["east", "full"] and Rect2(1100, 650, 120, 100).has_point(point):
		return "east_trail"
	if map_mode == "full" and Rect2(1100, 430, 200, 180).has_point(point):
		return "central"
	return "rest" if action in ["rest", "cushion"] else "central" if action in ["work", "gather", "garden_tend", "eat"] else "hamlet"


func _world_event_projection(event_id: String = "", delta: float = 0.0) -> Dictionary:
	var selected_definition := {}
	for definition: Dictionary in world_event_catalog.events:
		if definition.id == event_id:
			selected_definition = definition
			break
	var relationship_event := selected_definition.has("relationship_activity")
	var facts: Array = []
	for index in range(resident_states.size()):
		var state: Dictionary = resident_states[index]
		var actor: Node2D = resident_nodes[index]
		var observed_nap: bool = event_id == "B" and state.id == "hachiware" \
			and state.action == "cushion" and state.phase == "act" and placed_props.get("cushion", false)
		var moving_event_actor: bool = state.phase == "travel" and ( \
			(event_id == "D" and state.id == "rakko") or (event_id == "F" and state.id == "usagi"))
		var ticket_scene := event_id in TICKET_ENCOUNTERS
		var eligible_life: bool = state.action in ["home", "rest", "east_walk", "event_walk", "river_lookout", "southeast_rest", "meadow_rest"] or observed_nap
		var available: bool = character_engine.permits_event(self, index) and actor.visible \
			and (_waiting_for_ticket_encounter(state) if ticket_scene else eligible_life \
				and (state.phase in ["act", "dwell"] or observed_nap or moving_event_actor))
		if relationship_event and (state.has("armor_request_id") or not armor_requests.current(state.id).is_empty()):
			available = false
		var zone := _world_zone(actor.position, String(state.action))
		var id := String(state.id)
		var sleeping_now: bool = state.phase == "act" and (state.action == "cushion" \
			or (state.action == "rest" and state.get("night_mat_sleeping", false)))
		var velocity := Vector2.ZERO
		if delta > 0.0 and world_event_last_positions.has(id):
			velocity = (actor.position - world_event_last_positions[id]) / delta
		var fact := {"id": id, "kind": "resident", "present": true, "position": actor.position,
			"velocity": velocity, "zone": zone, "available": available, "visible": actor.visible,
			"ai_busy": live_requests.has(index), "sleeping": sleeping_now,
			"life_action": String(state.action), "last_companion": String(state.get("last_companion", "")),
			"assigned": live_requests.has(index), "food_visible": state.action == "eat" and state.phase == "act"}
		if live_requests.has(index):
			var current: Dictionary = live_requests[index].state
			fact.activity = String(current.get("activity", ""))
			fact.activity_source = "provider"
			fact.activity_confirmed = String(current.get("status", "")) == "working" and fact.activity in MANAGER_ACTIVITIES
			fact.activity_current = state.phase in ["live_manager_travel", "live_manager", "live_travel", "live_act"]
		facts.append(fact)
	for index in range(background_mobs.size()):
		var mob: Node2D = background_mobs[index]
		var id := "mob" if index == 0 else "mob2"
		var owned_by_event: bool = mob.claimed and not world_events.snapshot().is_empty() \
			and String(world_events.snapshot().id) == event_id
		facts.append({"id": id, "kind": "mob", "present": true, "position": mob.position,
			"velocity": mob.velocity, "zone": "rest", "visible": mob.visible,
			"available": mob.visible and (not mob.claimed or owned_by_event) \
				and (not mob.interacting or event_id == "V16"), "interacting": bool(mob.interacting)})
	for staff_id in venue_staff_sprites:
		var staff: Node2D = venue_staff_sprites[staff_id]
		facts.append({"id": staff_id + "_armor", "kind": "staff", "present": true,
			"position": staff.position, "velocity": Vector2.ZERO, "zone": "hamlet" if staff_id == "pochette" else "central",
			"visible": staff.visible, "available": staff.available(), "anchor": staff_id + "_armor"})
	if world_event_creatures != null:
		facts.append_array(world_event_creatures.actor_facts())
	var role_ids := {"mob": "mob", "mob2": "mob2"}
	if selected_definition.has("staff_anchor"):
		role_ids.staff = String(selected_definition.staff_anchor)
	var scene_facts := {"environment": _environment_state(),
		"game_day": int((environment_elapsed_offset + game_seconds) / IdleEnvironment.CYCLE_SECONDS) + 1,
		"local_date": Time.get_date_string_from_system(), "role_ids": role_ids,
		"props": world_event_creatures.resource_facts() if world_event_creatures != null else [],
		"anchors": {}, "zones": {},
		"restoration_stages": ["lanterns"] if lanterns_built else []}
	if map_mode == "full":
		var active_event: Dictionary = world_events.snapshot() if world_events != null else {}
		for zone in map_zones:
			var reserved := false
			var work_active := false
			var pending_work := false
			for fact: Dictionary in facts:
				if String(fact.get("zone", "")) != zone:
					continue
				if fact.get("activity_confirmed", false) and fact.get("activity_current", false):
					work_active = true
				if not active_event.is_empty() and String(active_event.get("id", "")) != event_id:
					reserved = true
			for index in live_requests:
				var request: Dictionary = live_requests[index].get("state", {})
				if request.get("status") != "working":
					continue
				var target: Vector2 = resident_states[index].get("goal", Vector2.INF)
				if map_zones[zone].bounds.has_point(target) or (zone == "battle" and request.get("activity") == "debugging"):
					pending_work = true
			if zone == "battle" and event_id == "X12":
				for index in resident_states.size():
					if active_event.get("resident_ids", []).has(String(resident_states[index].id)):
						continue
					for node_id in [2005, 2006, 2030, 2031]:
						if int(resident_states[index].goal_id) == node_id or resident_nodes[index].position.distance_to(path_graph.get_point_position(node_id)) < EXPLORE_RADIUS * 2.0:
							reserved = true
			scene_facts.zones[zone] = {"present": true, "reserved": reserved,
				"work_active": work_active, "pending_work": pending_work}
		# The V1 catalog names the forest's quiet condition separately from its stage.
		scene_facts.zones["forest_marron"] = scene_facts.zones.forest.duplicate(true)
	if not selected_definition.is_empty() and selected_definition.has("stage"):
		if selected_definition.stage.has("zone") and map_mode == "full":
			var stage_zone := String(selected_definition.stage.zone)
			var stage: Dictionary = IdleEventMapExtension.stage(stage_zone, path_graph)
			if stage.status == "ready":
				scene_facts.anchors["zone:" + stage_zone] = {"present": true,
					"position": stage.position, "safe": true}
		elif selected_definition.stage.has("venue"):
			var blocked: Array = [Rect2(325, 619, 170, 81), Rect2(928, 570, 144, 80)]
			var stage: Dictionary = IdleEventStages.resolve(selected_definition, path_graph, map_bounds,
				_point(content.activities.eat.goal), [], blocked)
			if stage.status == "ready" and stage.stage is Vector2:
				scene_facts.anchors["venue:ramen"] = {"present": true, "position": stage.stage, "safe": true}
	var result: Dictionary = IdleWorldEventContext.build(facts, scene_facts, world_event_weather_state)
	result.context.recent_event_cast_counts = IdleWorldEventSelection.cast_counts(journal.snapshot().entries)
	result.context.event_selection_attempt = int(game_seconds / 15.0)
	if world_event_creatures != null:
		var creature: Dictionary = world_event_creatures.status("creature")
		if creature.get("event_id", "") == event_id:
			var binding: Dictionary = world_event_creatures.execution_binding("creature")
			if not binding.is_empty():
				result.context.roles.creature = binding
	return result


func request_training_observation(event_id := "X12") -> String:
	if event_id not in ["X12", "V30"] or save_read_only or map_mode != "full" or not training_ground.enabled:
		return "unavailable"
	var active: Dictionary = world_events.snapshot()
	if _is_training_observation(String(active.get("id", "")), event_id):
		_follow_training_lead(active)
		return "following"
	watched_training_event = event_id
	training_wait_reason = "another_event" if not active.is_empty() else ""
	training_observe_until = game_seconds + 120.0
	world_event_next_attempt = minf(world_event_next_attempt, game_seconds)
	_tick_world_events(0.0)
	var started := _matches_training_observation(String(world_events.snapshot().get("id", "")))
	if event_id == "V30":
		last_visit_report = "토벌 생물을 만난 주민을 따라가요." if started else _encounter_wait_message()
	else:
		last_visit_report = "라코의 준비부터 귀환까지 따라가요." if started else "라코와 동료가 가까이서 쉬면 발걸음 연습을 지켜봐요."
	summary_expires_at = game_seconds + 6.0
	_refresh_ui()
	return "started" if started else "waiting"


func _matches_training_observation(event_id: String) -> bool:
	return _is_training_observation(event_id, watched_training_event)


func _is_training_observation(event_id: String, requested_id: String) -> bool:
	return not event_id.is_empty() and (event_id == requested_id or (requested_id == "V30" \
		and (event_id in ["X13", "X14", "X22"] or event_id in TICKET_ENCOUNTERS)))


func _encounter_wait_message() -> String:
	if _environment_state().period != "day" and not resident_states.any(_waiting_for_ticket_encounter):
		return "토벌 생물은 낮에 나타나요. 관찰 요청을 잠시 유지해요."
	if training_wait_reason.begins_with("already_used:"):
		return "오늘은 이 생물이 이미 나타났어요."
	if training_wait_reason.begins_with("zone_not_quiet:"):
		return "토벌장에 먼저 처리할 일이 있어요. 조용해지면 살펴봐요."
	if training_wait_reason == "another_event":
		return "다른 마을 사건이 진행 중이에요. 끝나면 살펴봐요."
	return "토벌에 함께 나갈 주민을 기다려요."


func _follow_training_lead(event: Dictionary) -> void:
	var lead_id: String = event.get("bindings", {}).get("lead", {}).get("id", "")
	for index in resident_states.size():
		if resident_states[index].id == lead_id:
			camera_controller.follow_actor(index)
			return


func _world_event_observations() -> Array:
	return _world_event_projection().residents


func _world_event_context(event_id: String = "") -> Dictionary:
	return _world_event_projection(event_id).context


func _remember_world_event_positions(observations: Array) -> void:
	for observation in observations:
		world_event_last_positions[observation.id] = observation.position


# Assess actual roles before cast balancing; declared alternatives are not
# participants. This pass owns no actor/command leases and releases prepared props.
func _rank_world_event_candidates(candidates: Array, delta: float) -> Array:
	var plans := {}
	for definition: Dictionary in candidates:
		var needs_creature: bool = definition.has("creature")
		if needs_creature and world_event_creatures.prepare(String(definition.id), "creature", Vector2.ZERO).status != "planned":
			continue
		var projection: Dictionary = _world_event_projection(String(definition.id), delta)
		plans[String(definition.id)] = IdleWorldEventRules.assess(definition, projection.residents,
			projection.context, world_event_adapter.capabilities())
		if needs_creature:
			world_event_creatures.release("creature")
	return IdleWorldEventSelection.ordered_plans(candidates, plans, journal.snapshot().entries, int(game_seconds / 15.0))


func _present_world_event_preview(event: Dictionary) -> void:
	var bindings: Dictionary = event.get("bindings", {})
	for id: String in event.resident_ids:
		for actor in resident_nodes:
			if actor.character_id != id:
				continue
			actor.show_cue("생활 장면 · " + String(event.title), 1.0)
			# Sleeping and passing scenes keep their authored pose/motion. A
			# stationary pair can notice each other before its first real command.
			if not bool(event.definition.get("require_stationary", false)) or bool(event.definition.get("requires_sleep", false)):
				continue
			var own: Dictionary = bindings.get("lead", {})
			var other: Dictionary = bindings.get("witness", {})
			if own.get("id") != id:
				other = own
			if other.get("position") is Vector2 and other.get("id") != id:
				actor.play_action("explore_look", other.position - actor.position)


func _waiting_for_ticket_encounter(state: Dictionary) -> bool:
	return state.action == "labor_scout" and state.phase == "act" and state.has("armor_request_id")


func _tick_world_events(delta: float) -> void:
	if world_events == null or world_event_adapter == null:
		return
	var active: Dictionary = world_events.snapshot()
	if active.is_empty() and not life_events.snapshot().is_empty():
		world_event_last_positions.clear()
		return
	var waiting_for_ticket := active.is_empty() and resident_states.any(_waiting_for_ticket_encounter)
	if active.is_empty() and not waiting_for_ticket and not String(garden_state.variant).is_empty() \
			and IdleGardenRules.next_stage(garden_state, content.garden) == content.garden.stage_seconds.size() - 1 \
			and not bool(garden_state.observed_scene):
		world_event_last_positions.clear()
		return
	var projection: Dictionary = _world_event_projection(String(active.get("id", "")), delta)
	var observations: Array = projection.residents
	var context: Dictionary = projection.context
	world_event_weather_state = projection.weather_state
	var observed: bool = observing_enabled and window_lifecycle.focused \
		and (DisplayServer.get_name() == "headless" or DisplayServer.window_can_draw())
	if active.is_empty():
		if game_seconds < ambient_next_start and not waiting_for_ticket:
			_remember_world_event_positions(observations)
			return
		if game_seconds < world_event_next_attempt:
			_remember_world_event_positions(observations)
			return
		world_event_next_attempt = game_seconds + 15.0
		var candidates: Array = IdleWorldEventSelection.ordered(
			world_event_catalog.events, journal.snapshot().entries, int(game_seconds / 15.0))
		candidates = candidates.filter(func(candidate: Dictionary) -> bool:
			return (String(candidate.id) in TICKET_ENCOUNTERS) == waiting_for_ticket)
		candidates = _rank_world_event_candidates(candidates, delta)
		if training_observe_until >= game_seconds:
			var matching := candidates.filter(func(candidate: Dictionary) -> bool:
				return _matches_training_observation(String(candidate.id)))
			candidates = matching + candidates.filter(func(candidate: Dictionary) -> bool:
				return not _matches_training_observation(String(candidate.id)))
		for definition: Dictionary in candidates:
			var needs_creature: bool = definition.has("creature")
			if needs_creature and world_event_creatures.prepare(String(definition.id), "creature", Vector2.ZERO).status != "planned":
				continue
			var candidate_projection: Dictionary = _world_event_projection(String(definition.id), delta)
			var candidate_context: Dictionary = candidate_projection.context
			var plan: Dictionary = IdleWorldEventRules.assess(definition, candidate_projection.residents, candidate_context,
				world_event_adapter.capabilities())
			if needs_creature and plan.status == "eligible":
				var spawn_position := Vector2.INF
				for command in plan.steps:
					if command.do == "appear" and command.get("target_position") is Vector2:
						var offset: Array = command.get("offset", [0, 0])
						spawn_position = command.target_position + Vector2(float(offset[0]), float(offset[1]))
						break
				world_event_creatures.release("creature")
				if spawn_position.is_finite() and world_event_creatures.prepare(
						String(definition.id), "creature", spawn_position).status == "planned":
					candidate_projection = _world_event_projection(String(definition.id), delta)
					candidate_context = candidate_projection.context
					plan = IdleWorldEventRules.assess(definition, candidate_projection.residents, candidate_context,
						world_event_adapter.capabilities())
				else:
					plan.status = "unsupported"
			var variant_id := "base"
			if plan.status == "eligible" and definition.performance.has("variants"):
				var roll: float = float(absi(("%s:%d" % [definition.id, int(game_seconds)]).hash()) % 10000) / 10000.0
				var selected: Dictionary = world_events.choose_variant(
					definition, String(plan.bindings.lead.id), roll)
				if not selected.is_empty() and String(selected.id) != "base":
					var staged: Dictionary = world_events.staged_definition(definition, String(selected.id))
					var variant_plan: Dictionary = IdleWorldEventRules.assess(staged, candidate_projection.residents,
						candidate_context, world_event_adapter.capabilities())
					if variant_plan.status == "eligible":
						plan = variant_plan
						variant_id = String(selected.id)
			if plan.status != "eligible":
				if _matches_training_observation(String(definition.id)) and training_observe_until >= game_seconds:
					training_wait_reason = String(plan.get("reason", ""))
				if needs_creature:
					world_event_creatures.release("creature")
				continue
			var start: Dictionary = world_events.start(String(plan.id), candidate_projection.residents,
				candidate_context, game_seconds, observed, variant_id)
			if start.status != "started" and needs_creature:
				world_event_creatures.release("creature")
			if start.status == "started":
				if _matches_training_observation(String(start.event.id)) and training_observe_until >= game_seconds:
					_follow_training_lead(start.event)
					if watched_training_event == "V30":
						last_visit_report = "토벌 생물을 만난 주민을 따라가요."
						summary_expires_at = game_seconds + 6.0
					training_observe_until = -1.0
				var required_mobs := {}
				for command in plan.steps:
					for id in command.actor_ids:
						if id in ["mob", "mob2"]:
							required_mobs[id] = true
				var claimed := true
				for id in required_mobs:
					var mob_index := 0 if id == "mob" else 1
					if mob_index >= background_mobs.size() or not background_mobs[mob_index].claim():
						claimed = false
				if not claimed:
					world_events.cancel(game_seconds, "mob_unavailable")
					world_event_creatures.release()
					for mob in background_mobs:
						mob.release()
					return
				_present_world_event_preview(start.event)
				break
		_remember_world_event_positions(observations)
		return
	var acks: Dictionary = world_event_adapter.tick(delta)
	for index in range(resident_states.size()):
		if active.resident_ids.has(String(resident_states[index].id)):
			resident_states[index].position = resident_nodes[index].position
	var result: Dictionary = world_events.advance(delta, observations, context, game_seconds, acks, observed)
	_remember_world_event_positions(observations)

	if result.has("commands") and not result.commands.is_empty():
		var submitted: Array = world_event_adapter.submit(result.commands, result.event)
		world_events.accept_started_commands(submitted)
		for command in result.commands:
			if command.do != "appear" or command.get("who", "") != "creature":
				continue
			for submitted_command in submitted:
				if submitted_command.get("token") != command.token or submitted_command.status != "started":
					continue
				var spawned: Node2D = world_event_adapter.spawned_actor("creature")
				var sheet_path := String(result.event.definition.get("creature", {}).get("sheet", {}).get("path", ""))
				var adoption: Dictionary = world_event_creatures.adopt("creature", spawned, sheet_path)
				if adoption.status not in ["visible", "spawned_hidden"]:
					result = world_events.cancel(game_seconds, "creature_adoption_failed")
	_settle_world_event(result)


func _settle_world_event(result: Dictionary) -> void:
	if result.get("status", "") not in ["completed", "cancelled"]:
		return
	ambient_next_start = game_seconds + 12.0
	world_event_adapter.clear()
	world_event_creatures.release()
	for mob in background_mobs:
		if mob.claimed:
			mob.release()
	for index in range(resident_states.size()):
		if result.event.resident_ids.has(String(resident_states[index].id)):
			if String(resident_states[index].action) == "cushion":
				resident_states[index].used_props["cushion"] = true
				if cushion_owner == index:
					cushion_owner = -1
			if String(result.event.id) in TICKET_ENCOUNTERS:
				if result.status == "completed" and resident_states[index].has("armor_request_id") and _begin_labor_return(index):
					continue
				cancel_armor_request(index, "encounter_interrupted")
			_schedule_next_action(index)
	if result.status != "completed" or not bool(result.event.get("observed", false)):
		return
	var journal_residents: Array = result.event.resident_ids.duplicate()
	if journal_residents.has("mob") and result.event.bindings.has("mob2"):
		journal_residents.append(String(result.event.bindings.mob2.id))
	if journal.record({"event_id": String(result.event.event_id), "source": "virtual_life",
		"status": "completed", "observed": true, "action": "ambient_" + String(result.event.id),
		"resident_ids": journal_residents, "scene_id": "",
		"at": int(Time.get_unix_time_from_system())}):
		if journal_panel.visible:
			_refresh_journal_panel()
		_refresh_ui()


func _occupied_cast_ids() -> Array:
	var occupied: Array = []
	if visitor_node != null and visitor_node.visible:
		occupied.append("kurimanju")
	if temporary_role_view != null:
		for item in temporary_role_view.snapshot().values():
			occupied.append(String(item.actor.character_id))
	return occupied


func admit_resident(id: String) -> bool:
	if save_read_only or not roster_catalog.has(id) or not roster.admit(id, id, _occupied_cast_ids()):
		return false
	_rebuild_roster_content()
	_apply_map_mode(map_mode)
	_apply_prop_layout()
	_add_resident_actor(roster_catalog[id])
	live_sessions.configure(resident_nodes.size())
	camera_controller.actors = resident_nodes
	_configure_world_event_adapter()
	_rebuild_venue_selector()
	_refresh_ui()
	_save_game()
	return true


func remove_resident(id: String) -> bool:
	if save_read_only or id in ["chiikawa", "hachiware", "usagi"] \
			or not live_sessions.snapshot().slots.is_empty() or not pair_session.is_empty():
		return false
	var index := -1
	for candidate in range(resident_states.size()):
		if resident_states[candidate].id == id:
			index = candidate
			break
	if index < 0 or not roster.remove(id):
		return false
	resident_habits.cancel(id)
	place_visit_requests.erase(id)
	cancel_armor_request(index, "resident_removed")
	venue_visits.cancel(id)
	var remaining_requests := {}
	for request_index in pochette_visit_requests:
		if int(request_index) != index:
			remaining_requests[int(request_index) - 1 if int(request_index) > index else int(request_index)] = pochette_visit_requests[request_index]
	pochette_visit_requests = remaining_requests
	if not narrow_passage_yield.is_empty():
		var yielding := int(narrow_passage_yield.index)
		var passing := int(narrow_passage_yield.passing)
		if index == yielding or index == passing:
			if index != yielding:
				resident_states[yielding].phase = "travel"
			var resume_index := yielding if index == passing else passing
			if index == passing or bool(narrow_passage_yield.get("passing_paused", false)):
				var resume_state: Dictionary = resident_states[resume_index]
				var route: PackedVector2Array = resume_state.route
				var route_index := int(resume_state.route_index)
				if resume_state.phase == "travel" and route_index >= 0 and route_index < route.size():
					resident_nodes[resume_index].play_action("walk", route[route_index] - resident_nodes[resume_index].position)
			narrow_passage_yield.clear()
		else:
			if yielding > index:
				narrow_passage_yield.index = yielding - 1
			if passing > index:
				narrow_passage_yield.passing = passing - 1
	_end_exploration_greeting(index)
	var actor: Node2D = resident_nodes[index]
	actor.visible = false
	actor.queue_free()
	resident_nodes.remove_at(index)
	resident_states.remove_at(index)
	if cushion_owner == index:
		cushion_owner = -1
	elif cushion_owner > index:
		cushion_owner -= 1
	live_detail_panel.visible = false
	live_detail_resident = -1
	last_selected_resident = -1
	_rebuild_roster_content()
	_apply_map_mode(map_mode)
	_apply_prop_layout()
	live_sessions.configure(resident_nodes.size())
	camera_controller.actors = resident_nodes
	camera_controller.show_all()
	_configure_world_event_adapter()
	_rebuild_venue_selector()
	_refresh_ui()
	_save_game()
	return true


func _project_shop_event_layout(event: Dictionary) -> void:
	if event.get("staff_anchor") != "pochette_armor" or not path_graph.has_point(1805):
		return
	# The authored gesture was behind the old stall. Visitors now approach the
	# real display side, while staff-relative facing and dialogue stay unchanged.
	var offset: Vector2 = path_graph.get_point_position(1805) - armor_hub.anchors.pochette.staff
	var steps: Array = event.performance.steps.duplicate()
	for variant: Dictionary in event.performance.get("variants", []):
		steps.append_array(variant.get("steps", []))
	for step: Dictionary in steps:
		if step.get("do") == "walk_to" and step.get("target") == "staff" and step.has("offset"):
			step.offset = [offset.x, offset.y]


# Catalog coordinates describe the authored world. Keep its original data and
# actor-relative personal space intact; only full-map stage geometry is projected.
func _project_event_layout(event: Dictionary) -> void:
	var stage: Dictionary = event.get("stage", {})
	if not stage.has("zone") or not IdleEventMapExtension.ZONES.has(String(stage.zone)):
		return
	var zone: Dictionary = IdleEventMapExtension.ZONES[String(stage.zone)]
	var node_id: int = int(zone.stage_nodes[0])
	var origin := Vector2.ZERO
	for row: Dictionary in IdleEventMapExtension.NODE_ROWS:
		if int(row.id) == node_id:
			origin = _point(row.point)
			break
	if stage.has("required_anchor"):
		origin = _point(stage.required_anchor)
		var anchor: Vector2 = IdleV2Layout.point(origin)
		stage.required_anchor = [anchor.x, anchor.y]
	if stage.has("points"):
		var points: Array = []
		for item: Array in stage.points:
			var point: Vector2 = IdleV2Layout.point(_point(item))
			points.append([point.x, point.y])
		stage.points = points
	for step: Dictionary in event.performance.steps:
		if step.get("target") == "stage" and step.has("offset"):
			var offset: Vector2 = IdleV2Layout.point(origin + _point(step.offset)) - IdleV2Layout.point(origin)
			step.offset = [offset.x, offset.y]


func _apply_map_mode(next_mode: String) -> bool:
	var built: Dictionary = IdleEventMapExtension.build(map_base_content) if next_mode == "full" \
		else IdleMapModes.build(map_base_content, next_mode)
	if not bool(built.get("ok", false)):
		return false
	map_mode = "full" if next_mode == "full" else String(built.mode)
	map_bounds = built.bounds
	map_background = built.east_background if map_mode == "full" else built.background
	map_zones = built.zones if map_mode == "full" else {}
	layout_base_content = IdleEventStages.with_venue_nodes(built.content)
	layout_base_content.activities["explore_walk"] = EXPLORE_ACTIVITY.duplicate(true)
	var shade: Dictionary = layout_base_content.activities.shared_shade
	layout_base_content.activities["rain_shelter"] = {"goal": shade.goal, "approaches": shade.approaches,
		"duration": 8.0, "actor_action": "rest", "cue": "그늘막 아래서 비를 피해요"}
	if map_mode in ["east", "full"]:
		layout_base_content.activities.east_walk.approaches.append(1804)
	if map_mode == "full":
		var destinations: Array = IdleEventMapExtension.WALK_NODES.duplicate()
		var meadow: Vector2 = IdleV2Layout.point(Vector2(2100, 700))
		layout_base_content.activities["event_walk"] = {"goal": [meadow.x, meadow.y],
			"approaches": destinations, "duration": 8, "actor_action": "rest",
			"cue": "숲과 강변을 둘러봐요"}
		layout_base_content.activities.rest.approaches.append(47)
		for activity: String in OUTER_ACTIVITIES:
			var destination: int = OUTER_ACTIVITIES[activity].approaches[0]
			if layout_base_content.paths.nodes.any(func(node: Dictionary) -> bool: return int(node.id) == destination):
				layout_base_content.activities[activity] = OUTER_ACTIVITIES[activity].duplicate(true)
				var point: Vector2 = IdleV2Layout.point(_point(OUTER_ACTIVITIES[activity].goal))
				layout_base_content.activities[activity].goal = [point.x, point.y]
	path_graph = IdleRouteGraph.build(layout_base_content.paths)
	path_graph.set_point_disabled(RAMEN_NORTH_BYPASS, true)
	training_ground.configure(path_graph, map_mode)
	layout_base_content.activities.explore_walk.approaches = ExplorationAreas.available(path_graph).keys()
	if expanded_map_labels != null:
		expanded_map_labels.configure(map_mode, map_zones, path_graph)
	if map_mode in ["east", "full"] and east_texture == null:
		east_texture = load(IdleMapModes.EAST_BACKGROUND)
	if map_mode == "full":
		for zone in map_zones:
			if not map_zone_textures.has(zone):
				map_zone_textures[zone] = load(String(map_zones[zone].texture))
	return true


func set_map_mode(next_mode: String) -> bool:
	if save_read_only or next_mode not in ["base", "east", "full"]:
		return false
	if next_mode == map_mode:
		return true
	if map_mode == "full" and next_mode != "full" and armor_requests.snapshot().active.any(func(request: Dictionary) -> bool:
		return content.activities.get(String(request.action), {}).get("full_map_only", false)):
		last_visit_report = "채집이나 토벌 의뢰를 마친 뒤 지도를 바꿀 수 있어요."
		summary_expires_at = game_seconds + 5.0
		_refresh_ui()
		return false
	if map_mode == "full" and next_mode != "full" and world_events != null \
			and world_events.snapshot().get("definition", {}).get("stage", {}).has("zone"):
		last_visit_report = "동쪽 생활 장면이 끝난 뒤 지도를 바꿀 수 있어요."
		summary_expires_at = game_seconds + 5.0
		_refresh_ui()
		return false
	if map_mode == "full" and next_mode != "full" and resident_states.any(func(state: Dictionary) -> bool:
		return state.action == "event_walk" or OUTER_ACTIVITIES.has(state.action)):
		last_visit_report = "외곽에서 하던 활동을 마친 뒤 지도를 바꿀 수 있어요."
		summary_expires_at = game_seconds + 5.0
		_refresh_ui()
		return false
	# East/full use different coordinates outside the unchanged central village.
	if next_mode in ["base", "east"] and map_mode == "full" or map_mode == "east" and next_mode in ["base", "full"]:
		var positions: Array = []
		var routes: Array = []
		for actor in resident_nodes:
			positions.append(actor.position)
		for state: Dictionary in resident_states:
			for point in state.route.slice(int(state.route_index)):
				routes.append(point)
			if state.has("field_trail"):
				routes.append_array(state.field_trail)
				routes.append(state.field_target)
		if visitor_node != null and visitor_node.visible:
			positions.append(visitor_node.position)
		if temporary_role_view != null:
			for item in temporary_role_view.snapshot().values():
				positions.append(item.actor.position)
		var target_bounds := IdleMapModes.BASE_BOUNDS if next_mode == "base" else IdleMapModes.EAST_BOUNDS
		var safe_to_shrink: bool = IdleEventMapExtension.can_shrink(positions, routes, target_bounds) \
			if map_mode == "full" else IdleMapModes.can_return_to_base(positions, routes)
		if not safe_to_shrink:
			last_visit_report = "먼 길의 주민이 돌아온 뒤 지도를 바꿀 수 있어요."
			summary_expires_at = game_seconds + 5.0
			_refresh_ui()
			return false
	if not _apply_map_mode(next_mode):
		return false
	_apply_prop_layout()
	_configure_world_event_adapter()
	camera_controller.bounds = map_bounds
	camera_controller.show_all()
	_apply_camera_zoom(float(settings.camera_zoom))
	_refresh_ui()
	_save_game()
	return true


func _busy_props() -> Array:
	var busy: Array = []
	if not pair_action.is_empty():
		busy.append(pair_action)
	if not pair_session.is_empty():
		busy.append(String(pair_session.action))
	for state: Dictionary in resident_states:
		if prop_definitions.has(String(state.action)) and state.phase in ["travel", "act", "dwell", "pair_gather", "pair_travel", "pair_act"]:
			busy.append(String(state.action))
	return busy


func _apply_prop_layout() -> void:
	var layout: Dictionary = IdlePropLayout.apply_layout(layout_base_content, prop_slots, prop_placements)
	content = layout.content
	prop_anchors = layout.anchors
	queue_redraw()


func move_prop(prop_id: String) -> bool:
	if save_read_only or not placed_props.has(prop_id):
		return false
	var target: String = prop_id if prop_placements.has(prop_id) else String({
		"cushion": "cushion_side", "snack_basket": "snack_side", "tidy_basket": "tidy_side"}.get(prop_id, ""))
	var blocked: Array = [Rect2(325, 619, 170, 81), Rect2(928, 570, 144, 80),
		Rect2(780, 400, 80, 85)]
	blocked.append_array(preload("res://scripts/idle_game/idle_open_ground.gd").housing_blockers())
	blocked.append_array(preload("res://scripts/idle_game/idle_open_ground.gd").village_scenery_blockers())
	blocked.append_array(canon_places.blocking_rects())
	blocked.append_array(armor_hub.blocking_rects())
	for resident: Dictionary in content.residents:
		var home := _point(resident.home)
		var visual: Dictionary = resident.get("home_visual", {})
		if not visual.is_empty():
			blocked.append(Rect2(home - _point(visual.pivot), _point(visual.size)))
	var result: Dictionary = IdlePropLayout.plan_move(layout_base_content, path_graph, prop_slots,
		prop_placements, placed_props, _busy_props(), prop_id, target, blocked)
	if not bool(result.ok):
		return false
	prop_placements = result.placements
	for id in prop_placements.keys():
		if prop_placements[id] == id:
			prop_placements.erase(id)
	if String(result.reason) == "unchanged":
		return true
	_apply_prop_layout()
	activity_log.append({"resident": "player", "action": "move_prop", "prop_id": prop_id,
		"scene_id": "", "time": game_seconds})
	_refresh_ui()
	_save_game()
	game_changed.emit(game_snapshot())
	return true


func build_lanterns() -> bool:
	if save_read_only or lanterns_built or restoration_stage < content.restoration.stage_costs.size():
		return false
	var cost := int(content.restoration.lantern_cost)
	if materials < cost:
		return false
	materials -= cost
	lanterns_built = true
	activity_log.append({"resident": "player", "action": "restore", "prop_id": "lanterns",
		"scene_id": "", "time": game_seconds})
	queue_redraw()
	_refresh_ui()
	_save_game()
	game_changed.emit(game_snapshot())
	return true


func recover_prop(prop_id: String) -> bool:
	if save_read_only or not placed_props.has(prop_id) or pair_action == prop_id \
			or (not pair_session.is_empty() and pair_session.action == prop_id):
		return false
	for state: Dictionary in resident_states:
		if state.action == prop_id and state.phase in ["travel", "act", "dwell", "pair_gather", "pair_travel", "pair_act"]:
			return false
	placed_props.erase(prop_id)
	recovered_props[prop_id] = true
	activity_log.append({"resident": "player", "action": "recover", "prop_id": prop_id, "scene_id": "", "time": game_seconds})
	queue_redraw()
	_refresh_ui()
	_save_game()
	game_changed.emit(game_snapshot())
	return true


func place_prop(prop_id: String) -> bool:
	if save_read_only or not prop_definitions.has(prop_id) or placed_props.has(prop_id):
		return false
	var cost := 0 if recovered_props.has(prop_id) else int(prop_definitions[prop_id].cost)
	if materials < cost:
		return false
	materials -= cost
	recovered_props.erase(prop_id)
	placed_props[prop_id] = true
	activity_log.append({"resident": "player", "action": "place", "prop_id": prop_id, "scene_id": "", "time": game_seconds})
	queue_redraw()
	_refresh_ui()
	_save_game()
	game_changed.emit(game_snapshot())
	return true


func restore_shared_shade() -> bool:
	if save_read_only:
		return false
	var definition: Dictionary = content.restoration
	if not IdleRestorationRules.can_restore(restoration_stage, materials, placed_props,
			discovered_scenes, definition):
		return false
	materials -= IdleRestorationRules.next_cost(restoration_stage, definition)
	restoration_stage += 1
	activity_log.append({"resident": "player", "action": "restore", "prop_id": String(definition.id),
		"scene_id": "", "time": game_seconds, "stage": restoration_stage})
	queue_redraw()
	_refresh_ui()
	_save_game()
	game_changed.emit(game_snapshot())
	return true


func plant_garden(variant: String) -> bool:
	if save_read_only or not IdleGardenRules.can_plant(variant, materials, garden_state, _garden_unlocked(), content.garden):
		return false
	materials -= int(content.garden.cost)
	garden_state = {"variant": variant, "elapsed_game_seconds": 0.0, "observed_scene": false,
		"cycle": int(garden_state.get("cycle", 0)) + 1, "meal_prepared": false, "meal_served": false,
		"noticed_stage": 0}
	activity_log.append({"resident": "player", "action": "plant_garden", "prop_id": variant,
		"scene_id": "", "time": game_seconds})
	_refresh_garden_view()
	_refresh_ui()
	_save_game()
	game_changed.emit(game_snapshot())
	return true


func prepare_shared_meal() -> bool:
	if save_read_only or not IdleGardenRules.can_prepare_shared_meal(materials, garden_state, content.garden):
		return false
	materials -= int(content.garden.shared_meal_cost)
	garden_state.meal_prepared = true
	activity_log.append({"resident": "player", "action": "prepare_shared_meal", "prop_id": "",
		"scene_id": "", "time": game_seconds, "cycle": garden_state.cycle})
	queue_redraw()
	_refresh_ui()
	_save_game()
	game_changed.emit(game_snapshot())
	return true


func _garden_unlocked() -> bool:
	return IdleGardenRules.unlocked(restoration_stage, content.restoration.stage_costs.size(),
		discovered_scenes, content.garden)


func _refresh_garden_view() -> void:
	if garden_view != null:
		garden_view.show_state(String(garden_state.variant), IdleGardenRules.next_stage(garden_state, content.garden))


func game_snapshot() -> Dictionary:
	return {"materials": materials, "placed_props": placed_props.duplicate(true),
		"recovered_props": recovered_props.duplicate(true),
		"prop_placements": prop_placements.duplicate(true),
		"restoration_stage": restoration_stage,
		"lanterns_built": lanterns_built,
		"garden": garden_state.duplicate(true), "garden_unlocked": _garden_unlocked(),
		"restoration_unlocked": IdleRestorationRules.unlocked(placed_props, discovered_scenes, content.restoration),
		"discovered_scenes": discovered_scenes.duplicate(true), "resident_states": resident_states.duplicate(true),
		"activity_log": activity_log.duplicate(true), "pair_metrics": pair_metrics.duplicate(true)}


func _setup_live_sessions() -> void:
	live_sessions = IdleLiveSessions.new()
	live_sessions.configure(resident_nodes.size())
	live_sessions.control_requested.connect(_on_live_control)
	live_sessions.state_changed.connect(_on_live_state)
	live_sessions.release_requested.connect(_on_live_release)
	live_sessions.queue_changed.connect(_on_live_queue)
	live_sessions.records_changed.connect(_refresh_live_status)
	live_sessions.records_changed.connect(_refresh_live_session_list)
	live_sessions.records_changed.connect(_refresh_live_detail)
	live_sessions.records_changed.connect(_refresh_presentation_visibility)
	add_child(live_sessions)
	orca_adapter = IdleOrcaSessionAdapter.new()
	orca_adapter.configure(live_sessions)
	if live_bridge_enabled:
		live_bridge = LiveAgentBridge.new()
		live_bridge.connection_changed.connect(live_sessions.on_connection)
		live_bridge.connection_changed.connect(orca_adapter.on_connection)
		live_bridge.snapshot_received.connect(live_sessions.on_snapshot)
		live_bridge.session_update.connect(live_sessions.on_session)
		live_bridge.orca_snapshot_received.connect(orca_adapter.on_snapshot)
		live_bridge.orca_history_received.connect(orca_history_view.on_history)
		add_child(live_bridge)


func _on_live_control(slot: int, key: String, state: Dictionary) -> void:
	var interrupted_habit := resident_habits.cancel(String(resident_states[slot].id))
	var interrupted_armor_action: bool = resident_states[slot].phase in ["labor_wait", "labor_receipt", "labor_return_wait"] or (resident_states[slot].phase == "act" and (resident_states[slot].has("armor_request_id") or resident_states[slot].action in CANON_ACTIVITIES))
	place_visit_requests.erase(String(resident_states[slot].id))
	cancel_armor_request(slot, "actual_session")
	if venue_visits.cancel(String(content.residents[slot].id)):
		_refresh_presentation_visibility()
		_refresh_venue_panel()
	var manager_visit: bool = state.status == "working" and state.activity in MANAGER_ACTIVITIES \
		and manager_seen.get(key, "") != state.activity
	var resident: Dictionary = resident_states[slot]
	var unfinished := IdleLifeIntentRules.capture(String(resident.action), String(resident.phase))
	live_requests[slot] = {"key": key, "state": state, "manager_visit": manager_visit,
		"unfinished_outing": unfinished}
	_end_exploration_greeting(slot)
	_show_live_cue(slot, key, "실제 세션을 확인하러 가요", 3.0)
	_refresh_resident_session_badges(live_sessions.snapshot())
	var interrupted_event := character_engine.interrupt_for_session(self, slot)
	if interrupted_habit and resident.phase == "pair_act" and pair_session.get("action") == "snack_basket":
		_cancel_pair()
		_try_begin_live_transition(slot)
		return
	if not interrupted_event and ((interrupted_habit and resident.phase == "act") or interrupted_armor_action or (resident.phase == "act" and (resident.action == "home" or not unfinished.is_empty()))):
		_try_begin_live_transition(slot)


func _on_live_state(slot: int, key: String, state: Dictionary) -> void:
	if not live_requests.has(slot) or live_requests[slot].key != key:
		return
	var previous: Dictionary = live_requests[slot].state
	live_requests[slot].state = state
	_refresh_resident_session_badges(live_sessions.snapshot())
	if resident_states[slot].phase == "live_act":
		if not bool(resident_states[slot].get("live_pose_started", false)) \
				or previous.get("status", "") != state.get("status", "") \
				or previous.get("activity", "") != state.get("activity", "") \
				or previous.get("test_result", "") != state.get("test_result", ""):
			resident_states[slot].live_elapsed = 0.0
			resident_states[slot].unique_02_phase = 0
			resident_states[slot].live_pose_started = true
			resident_nodes[slot].play_live_state(state, _at_live_activity_station(slot, String(state.activity)))
		_show_live_cue(slot, key, String(state.text), 60.0)
	elif state.status in ["confirming", "approval", "input"]:
		_show_live_cue(slot, key, String(state.text), 15.0)


func _on_live_release(slot: int, key: String, state: Dictionary) -> void:
	if not live_requests.has(slot) or live_requests[slot].key != key:
		return
	live_releases[slot] = state
	_show_live_cue(slot, key, String(state.text), 2.0)
	if resident_states[slot].phase == "live_act" or state.get("status") == "disconnected":
		_start_live_reaction(slot)


func _on_live_queue(keys: Array[String]) -> void:
	_refresh_live_status()
	_refresh_presentation_visibility()


func _refresh_resident_session_badges(snapshot: Dictionary) -> void:
	for index in resident_nodes.size():
		var actor: Node2D = resident_nodes[index]
		var lease: Dictionary = snapshot.slots.get(index, {})
		var badge := "" if lease.get("phase") == "releasing" else character_engine.resident_session_badge(self, index, snapshot)
		if not badge.is_empty():
			badge = "AI · " + badge
		var label: Label = actor.session_badge_label
		if label.text == badge:
			continue
		actor.set_session_badge(badge)
		if badge.is_empty():
			continue
		var colors := [Color("#143c65"), Color("#81c7ff")]
		if "승인 대기" in badge:
			colors = [Color("#643600"), Color("#ffd283")]
		elif "입력 대기" in badge:
			colors = [Color("#55255e"), Color("#edb9ff")]
		elif not snapshot.connected or snapshot.awaiting_snapshot:
			colors = [Color("#394954"), Color("#c6d9e7")]
		var style := label.get_theme_stylebox("normal") as StyleBoxFlat
		style.bg_color = colors[0]
		style.border_color = colors[1]
		label.add_theme_color_override("font_color", Color.WHITE)
		label.z_index = 11


func _refresh_live_status() -> void:
	if live_sessions == null:
		return
	var current: Dictionary = live_sessions.snapshot()
	_refresh_resident_session_badges(current)
	venue_panel.update_work_badges(resident_nodes)
	live_sessions_button.visible = not current.records.is_empty() or not orca_history_view.entries.is_empty()
	var linked_count := 0
	if current.connected and not current.awaiting_snapshot:
		for record: Dictionary in current.records.values():
			if bool(record.get("connected", true)):
				linked_count += 1
	live_sessions_button.text = "●  AI 세션 %d개 연결됨" % linked_count if linked_count > 0 else "AI 세션 목록"
	if linked_count > 0:
		for color_key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			live_sessions_button.add_theme_color_override(color_key, Color("#a9f4be"))
	else:
		for color_key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			live_sessions_button.remove_theme_color_override(color_key)
	if not bool(current.connected):
		live_queue_label.text = "실제 세션 미연결" if current.records.is_empty() else "실제 세션 연결 끊김 · 재확인 중"
		live_queue_label.visible = bool(settings.get("connection_status_visible", true)) or not current.records.is_empty()
		return
	if bool(current.awaiting_snapshot):
		live_queue_label.text = "실제 세션 연결됨 · 목록 확인 중"
		live_queue_label.visible = bool(settings.get("connection_status_visible", true))
		return
	var active_count := 0
	var approval_count := 0
	var input_count := 0
	for record in current.records.values():
		var state: Dictionary = IdleLiveSessionRules.classify(record)
		if state.active:
			active_count += 1
		if state.status == "approval":
			approval_count += 1
		elif state.status == "input":
			input_count += 1
	var waiting_count: int = current.queue.size()
	var temporary_count: int = temporary_roles.slots.size() if temporary_roles != null else 0
	var status_line := "실제 세션 %d개 진행 · 하위 세션 %d건 · 화면 방문 대기 %d건" % [active_count, temporary_count, waiting_count]
	var attention: Array[String] = []
	if approval_count > 0:
		attention.append("승인 필요 %d건" % approval_count)
	if input_count > 0:
		attention.append("입력 필요 %d건" % input_count)
	live_queue_label.text = " · ".join(attention) + "\n" + status_line if not attention.is_empty() else status_line
	live_queue_label.visible = bool(settings.get("connection_status_visible", true)) or not attention.is_empty()


func _try_begin_live_transition(index: int) -> bool:
	if live_releases.has(index):
		_start_live_reaction(index)
		return true
	if not live_requests.has(index):
		return false
	var visit_manager: bool = bool(live_requests[index].get("manager_visit", false))
	var target_id := -1
	if visit_manager:
		target_id = ActorDestinations.first_free(path_graph, content.live_manager.approaches,
			_live_destination_reservations(index), index)
	visit_manager = visit_manager and target_id >= 0
	if not visit_manager:
		target_id = _live_target_id(index)
	if target_id < 0:
		return false
	_start_live_route(index, target_id, visit_manager)
	return true


func _live_destination_reservations(index: int) -> Dictionary:
	var temporary: Array = temporary_role_view.reserved_destination_ids() if temporary_role_view != null else []
	return _labor_reservations(ActorDestinations.occupied(resident_states, temporary, index), index)


func _labor_reservations(taken: Dictionary, excluded_index: int) -> Dictionary:
	for other in resident_states.size():
		if other == excluded_index:
			continue
		var counter := int(resident_states[other].get("labor_counter", -1))
		if counter >= 0:
			taken[counter] = true
		for id: int in content.live_manager.approaches:
			if path_graph.has_point(id) and resident_nodes[other].position.distance_to(path_graph.get_point_position(id)) < EXPLORE_RADIUS * 2.0:
				taken[id] = true
	return taken


func _claim_labor_counter(index: int) -> bool:
	var state: Dictionary = resident_states[index]
	if labor_queue.is_empty() or labor_queue.front() != state.id:
		return false
	var positions: Array = content.activities.work.ticket_approaches
	var counter := ActorDestinations.first_free(path_graph, positions,
		_live_destination_reservations(index), index)
	if counter < 0:
		return false
	labor_queue.pop_front()
	state.labor_counter = counter
	var actor: Node2D = resident_nodes[index]
	var start := path_graph.get_closest_point(actor.position)
	var route := path_graph.get_point_path(start, counter)
	if route.size() > 1 and actor.position.distance_to(route[0]) <= 1.0:
		route.remove_at(0)
	var shortcuts := []
	state.route = _walking_route(index, route, {}, shortcuts)
	state.land_shortcuts = shortcuts
	state.route_index = 0
	state.phase = "travel"
	actor.play_action("walk", state.route[0] - actor.position)
	return true


func _begin_labor_return(index: int) -> bool:
	if _try_begin_live_transition(index):
		return true
	var return_node := int(content.activities.work.get("return_node", -1))
	if not path_graph.has_point(return_node):
		return false
	var state: Dictionary = resident_states[index]
	for other: Dictionary in resident_states:
		if other.action == "labor_return" and other.phase in ["travel", "labor_handoff"] and other.goal_id == return_node:
			state.phase = "labor_return_wait"
			return true
	var road := path_graph.get_point_path(int(state.goal_id), return_node)
	if road.size() < 2:
		return false
	road.remove_at(0)
	var shortcuts := []
	state.labor_plot = int(state.goal_id)
	state.labor_action = state.action
	state.action = "labor_return"
	state.phase = "travel"
	state.goal_id = return_node
	state.goal = path_graph.get_point_position(return_node)
	state.route = _walking_route(index, road, {}, shortcuts)
	state.route_index = 0
	state.land_shortcuts = shortcuts
	state.field_stops = []
	var actor: Node2D = resident_nodes[index]
	actor.play_action("walk", state.route[0] - actor.position)
	actor.set_material_carry(state.labor_action == "work")
	actor.show_cue("풀 자루를 갑옷 씨에게 가져가요" if state.labor_action == "work"
		else "창구에 일을 마쳤다고 알리러 가요", 2.0)
	return true


func _live_target_id(index: int) -> int:
	var activity := _live_station_key(index)
	var station: Dictionary = content.live_activity_stations.get(activity, content.live_workstation)
	var taken := _live_destination_reservations(index)
	var goal := ActorDestinations.first_free(path_graph, station.approaches, taken, index)
	if goal >= 0:
		return goal
	return ActorDestinations.first_free(path_graph, content.live_workstation.approaches, taken, index)


func _live_station_key(index: int) -> String:
	if not live_requests.has(index):
		return ""
	var state: Dictionary = live_requests[index].state
	return "waiting" if String(state.get("status", "")) in ["approval", "input"] else String(state.get("activity", ""))


func _at_live_activity_station(index: int, activity: String) -> bool:
	var station: Dictionary = content.live_activity_stations.get(activity, {})
	var goal_id := int(resident_states[index].goal_id)
	var approaches: Array = station.get("approaches", [])
	return approaches.any(func(id: Variant) -> bool: return int(id) == goal_id) and path_graph.has_point(goal_id) \
		and resident_nodes[index].position.distance_to(path_graph.get_point_position(goal_id)) <= 1.0


func _start_live_route(index: int, target_id: int, visit_manager: bool) -> void:
	if target_id < 0:
		_start_live_act(index)
		return
	var state: Dictionary = resident_states[index]
	var actor: Node2D = resident_nodes[index]
	actor.set_material_carry(false)
	var start_id := path_graph.get_closest_point(actor.position)
	var route := path_graph.get_point_path(start_id, target_id)
	if not route.is_empty() and route[0].distance_to(actor.position) <= 1.0:
		route.remove_at(0)
	state.action = "live"
	state.phase = "live_manager_travel" if visit_manager else "live_travel"
	state.goal_id = target_id
	state.live_route_activity = "manager" if visit_manager else _live_station_key(index)
	state.goal = path_graph.get_point_position(target_id)
	var shortcuts := []
	route = _walking_route(index, route, {}, shortcuts)
	state.land_shortcuts = shortcuts
	state.route = route
	state.route_index = 0
	resident_states[index] = state
	if route.is_empty():
		_arrive_live_route(index)
	else:
		actor.play_action("walk", route[0] - actor.position)
		var observed: Dictionary = live_requests[index].state
		var cue := "노동 접수처에 들러요" if visit_manager else String(observed.get("text", "실제 세션을 확인하러 가요"))
		_show_live_cue(index, String(live_requests[index].key), cue, 3.0)


func _arrive_live_route(index: int) -> void:
	if resident_states[index].phase == "live_manager_travel":
		var observed: Dictionary = live_requests[index].state
		if observed.status != "working" or observed.activity not in MANAGER_ACTIVITIES:
			_start_live_route(index, _live_target_id(index), false)
			return
		var state: Dictionary = resident_states[index]
		state.phase = "live_manager"
		state.remaining = LIVE_MANAGER_SECONDS
		resident_states[index] = state
		var key: String = String(live_requests[index].key)
		manager_seen[key] = String(live_requests[index].state.activity)
		resident_nodes[index].play_action("look", Vector2(armor_hub.anchors.labor.staff) - resident_nodes[index].position)
		_show_live_cue(index, key, "노동 갑옷에게 인사해요", LIVE_MANAGER_SECONDS)
	else:
		if String(resident_states[index].get("live_route_activity", "")) != _live_station_key(index):
			_start_live_route(index, _live_target_id(index), false)
			return
		_start_live_act(index)


func _start_live_reaction(index: int) -> void:
	var state: Dictionary = resident_states[index]
	state.action = "live"
	state.phase = "live_react"
	state.remaining = 2.0
	resident_states[index] = state
	resident_nodes[index].set_material_carry(false)
	resident_nodes[index].play_live_state(live_releases[index])
	_show_live_cue(index, String(live_requests[index].key), String(live_releases[index].text), 2.0)


func _start_live_act(index: int) -> void:
	var state: Dictionary = resident_states[index]
	state.phase = "live_act"
	state.remaining = LIVE_VISIT_SECONDS
	state.live_elapsed = 0.0
	state.unique_02_phase = 0
	state.live_pose_started = false
	resident_states[index] = state
	live_sessions.actor_ready(index, String(live_requests[index].key))


func _tick_live_travel(index: int, delta: float) -> void:
	if live_releases.has(index):
		_start_live_reaction(index)
		return
	var state: Dictionary = resident_states[index]
	var actor: Node2D = resident_nodes[index]
	var route: PackedVector2Array = state.route
	var target: Vector2 = route[int(state.route_index)]
	var next := actor.position.move_toward(target, float(content.residents[index].speed) * delta)
	if _yield_to_land_traffic(index, target, next, actor.walking_lane_offset, delta):
		return
	if _explorer_blocks_step(index, actor.position, next):
		if _step_around_exploration_entry(index, actor.position.direction_to(target), float(content.residents[index].speed) * delta):
			return
		if actor.current_action != "look":
			actor.play_action("look", target - actor.position)
		return
	if actor.current_action != "walk":
		actor.play_action("walk", target - actor.position)
	actor.position = next
	state.position = actor.position
	if actor.position.distance_to(target) <= 1.0:
		state.route_index = int(state.route_index) + 1
		resident_states[index] = state
		if _live_station_key(index) == "waiting" and state.get("live_route_activity") != "waiting":
			_start_live_route(index, _live_target_id(index), false)
		elif int(state.route_index) >= route.size():
			_arrive_live_route(index)
		else:
			actor.play_action("walk", route[int(state.route_index)] - actor.position)
	else:
		resident_states[index] = state


func _tick_resident(index: int, delta: float) -> void:
	var state: Dictionary = resident_states[index]
	var actor: Node2D = resident_nodes[index]
	if state.has("exploration_footprint_entry"):
		var previous_entry: int = state.exploration_footprint_entry
		if not path_graph.has_point(previous_entry) or actor.position.distance_to(path_graph.get_point_position(previous_entry)) > EXPLORE_RADIUS * 4.0:
			state.erase("exploration_footprint_entry")
	if character_engine.owner(self, index) in [CharacterEngine.Owner.LIFE_EVENT, CharacterEngine.Owner.WORLD_EVENT, CharacterEngine.Owner.PAIR]:
		return
	if state.phase in ["field_walk", "field_look", "field_return"]:
		_tick_field_roam(index, delta)
		return
	if state.phase.begins_with("explore_"):
		_tick_exploration(index, delta)
		return
	if state.phase in ["live_manager_travel", "live_travel"]:
		_tick_live_travel(index, delta)
		return
	if state.phase == "live_manager":
		state.remaining = float(state.remaining) - delta
		resident_states[index] = state
		if float(state.remaining) <= 0.0:
			if live_releases.has(index):
				_start_live_reaction(index)
			else:
				_start_live_route(index, _live_target_id(index), false)
		return
	if state.phase == "live_act":
		state.remaining = float(state.remaining) - delta
		state.live_elapsed = float(state.get("live_elapsed", 0.0)) + delta
		var observed: Dictionary = live_requests[index].state
		if String(observed.get("status", "")) == "working" and String(observed.get("activity", "")) == "debugging" \
				and String(observed.get("test_result", "")) == "" and _at_live_activity_station(index, "debugging"):
			if int(state.get("unique_02_phase", 0)) == 0 and float(state.live_elapsed) >= LIVE_UNIQUE_02_START_SECONDS:
				var can_play_unique_02 := String(content.residents[index].id) != "hachiware"
				if not can_play_unique_02:
					for other_index in range(resident_nodes.size()):
						if other_index != index and actor.position.distance_to(resident_nodes[other_index].position) <= LIVE_ENCOURAGE_DISTANCE:
							can_play_unique_02 = true
							break
				if can_play_unique_02:
					actor.play_action("live_unique_02", Vector2.DOWN)
				state.unique_02_phase = 1 if can_play_unique_02 else 2
			elif int(state.get("unique_02_phase", 0)) == 1 and float(state.live_elapsed) >= LIVE_UNIQUE_02_END_SECONDS:
				actor.play_live_state(observed, true)
				state.unique_02_phase = 2
		resident_states[index] = state
		if float(state.remaining) <= 0.0:
			live_sessions.presentation_finished(index, String(live_requests[index].key))
		return
	if state.phase == "live_react":
		state.remaining = float(state.remaining) - delta
		resident_states[index] = state
		if state.remaining <= 0.0:
			var key: String = String(live_requests[index].key)
			var unfinished := String(live_requests[index].get("unfinished_outing", ""))
			live_requests.erase(index)
			live_releases.erase(index)
			live_sessions.actor_released(index, key)
			# A queued session may take the same slot synchronously on release.
			if live_requests.has(index):
				live_requests[index].unfinished_outing = unfinished
			if state.has("field_trail"):
				state.action = "field_roam"
				state.phase = "field_return"
			elif state.has("exploration_entry"):
				state.action = "explore_walk"
				_choose_exploration(index)
			else:
				var next := _urgent_destination(index)
				var environment: Dictionary = _environment_state()
				if next.is_empty() and IdleLifeIntentRules.may_resume(unfinished, String(environment.period), bool(environment.raining)) \
						and content.activities.has(unfinished) and _choose_goal_id(index, unfinished, true) >= 0:
					next = unfinished
				elif next.is_empty() and not unfinished.is_empty() and environment.period == "night":
					next = "home"
				_schedule_next_action(index, next)
				if next == unfinished and not next.is_empty() and state.phase == "travel" and state.action == next:
					actor.show_cue(OUTING_RETURN_CUES[next], 2.0)
		return
	if state.phase == "pair_wait":
		_try_begin_live_transition(index)
		return
	if state.phase in ["pair_gather", "pair_travel", "pair_arrived", "pair_act"]:
		return
	if state.phase == "narrow_yield":
		var waiting_point: Vector2 = narrow_passage_yield.point
		if actor.position.distance_to(waiting_point) > 1.0:
			actor.position = actor.position.move_toward(waiting_point, float(content.residents[index].speed) * delta)
			state.position = actor.position
			actor.play_action("walk", waiting_point - actor.position)
		elif _narrow_passage_cleared():
			state.phase = "travel"
			actor.play_action("walk", state.route[int(state.route_index)] - actor.position)
			narrow_passage_yield.clear()
		else:
			actor.play_action("home", Vector2.DOWN)
		resident_states[index] = state
		return
	if state.phase == "labor_return_wait":
		_begin_labor_return(index)
		return
	if state.phase == "labor_wait":
		if not _try_begin_live_transition(index):
			_claim_labor_counter(index)
		return
	if state.phase == "labor_receipt":
		if _try_begin_live_transition(index):
			return
		state.remaining -= delta
		if state.remaining <= 0.0:
			state.phase = "travel"
			var counter: int = state.labor_counter
			state.erase("labor_counter")
			queue_redraw()
			var route := path_graph.get_point_path(counter, int(state.goal_id))
			route.remove_at(0)
			var shortcuts := []
			state.route = _walking_route(index, route, {}, shortcuts)
			state.land_shortcuts = shortcuts
			state.route_index = 0
			actor.play_action("walk", state.route[0] - actor.position)
			actor.show_cue({"work": "풀 뽑으러 가요", "labor_collect": "숲으로 채집하러 가요",
				"labor_stickers": "스티커 작업대로 가요", "labor_scout": "토벌 의뢰를 받고 출발해요"}[state.action], 2.0)
		return
	if state.phase == "labor_handoff":
		if not _try_begin_live_transition(index):
			state.remaining -= delta
			if state.remaining <= 0.0:
				_schedule_next_action(index)
		return
	if state.phase == "travel":
		var route: PackedVector2Array = state.route
		var target: Vector2 = route[int(state.route_index)]
		if state.has("field_pause"):
			state.field_pause -= delta
			if state.field_pause > 0.0 and not live_requests.has(index) and not _environment_state().raining:
				return
			state.erase("field_pause")
		if not narrow_passage_yield.is_empty() and index == int(narrow_passage_yield.passing) \
				and narrow_passage_yield.side == "west":
			if resident_nodes[int(narrow_passage_yield.index)].position.distance_to(narrow_passage_yield.point) > 1.0:
				if not bool(narrow_passage_yield.get("passing_paused", false)):
					actor.play_action("home", Vector2.DOWN)
					narrow_passage_yield.passing_paused = true
				return
			if bool(narrow_passage_yield.get("passing_paused", false)):
				actor.play_action("walk", target - actor.position)
				narrow_passage_yield.passing_paused = false
		var speed := float(content.residents[index].speed)
		if _wait_outside_narrow_road(index, target, delta):
			return
		# Residents approaching from opposite directions use opposite sides of the same road.
		var lane := Vector2.ZERO
		if map_mode == "full":
			var right := actor.position.direction_to(target).orthogonal()
			if _southwest_passing_road(actor.position, target):
				lane = right * 28.0
			elif minf(actor.position.x, target.x) >= IdleV2Layout.point(Vector2(1800, 0)).x \
					or minf(actor.position.y, target.y) >= IdleV2Layout.VILLAGE_SIZE.y:
				lane = right * 18.0
		if lane.is_zero_approx() and not _on_land_travel(index) and not CENTRAL_PASSING_AREA.has_point(actor.position):
			var passing := character_engine.passing_lane(self, index, target)
			if not passing.is_zero_approx() and _passing_lane_clear(CharacterEngine.foot_position(actor), actor.position + passing):
				lane = passing.limit_length(actor.position.distance_to(route[-1]))
		var next := actor.position.move_toward(target, speed * delta)
		var next_lane: Vector2 = actor.walking_lane_offset.move_toward(lane, 90.0 * delta)
		var pace := speed * 0.84 if state.action in ["rest", "home", "river_lookout", "southeast_rest", "meadow_rest"] else speed
		var walking_step: Dictionary = actor.walking_step(target, route[-1], pace, delta)
		if _yield_to_land_traffic(index, target, walking_step.position, next_lane, delta):
			return
		if _explorer_blocks_step(index, actor.position, next):
			if _step_around_exploration_entry(index, actor.position.direction_to(target), speed * delta):
				return
			if actor.current_action != "look":
				actor.play_action("look", target - actor.position)
			return
		if actor.current_action != "walk":
			actor.play_action("walk", target - actor.position)
		actor.set_walking_lane(actor.walking_lane_offset.move_toward(lane, 90.0 * delta))
		actor.walk_toward_waypoint(target, route[-1], pace, speed, delta)
		state.position = actor.position
		if actor.position.distance_to(target) <= 1.0:
			resident_states[index] = state
			if int(state.route_index) in state.get("field_stops", []):
				# Rejoin the validated route before branching onto a work or shelter route.
				state.route_index += 1
				if not live_requests.has(index) and not _environment_state().raining:
					state.field_pause = 0.6 + 0.01 * posmod(hash([state.id, state.visits, state.route_index]), 120)
					actor.play_action("explore_look", route[state.route_index] - actor.position)
				else:
					actor.play_action("walk", route[state.route_index] - actor.position)
				return
			if pair_session.is_empty() and _try_begin_live_transition(index):
				return
			if state.action == "forest_observe" and _leave_forest_visit(index):
				return
			if state.action == "explore_walk" and _environment_state().raining:
				_schedule_next_action(index, _rain_destination(index))
				return
			state.route_index = int(state.route_index) + 1
			if int(state.route_index) >= route.size():
				if state.action == "labor_return":
					var counter: int = state.goal_id
					state.action = state.labor_action
					state.goal_id = state.labor_plot
					state.erase("labor_plot")
					state.erase("labor_action")
					_finish_action(index)
					state.goal_id = counter
					state.action = "labor_return"
					state.phase = "labor_handoff"
					state.remaining = LABOR_RECEIPT_SECONDS
					actor.set_material_carry(false)
					actor.play_action("look", Vector2(armor_hub.anchors.labor.staff) - actor.position)
					return
				if state.has("labor_counter"):
					state.phase = "labor_receipt"
					state.remaining = LABOR_RECEIPT_SECONDS
					actor.play_action("look", _point(content.activities.work.ticket_board) - actor.position)
					actor.show_cue("일감 표를 떼었어요", LABOR_RECEIPT_SECONDS)
					queue_redraw()
					return
				var action: String = state.action
				if action in ["eat", "home", "pochette_visit", "ramen_help"]:
					var resident_id: String = String(state.id)
					var venue_id := "ramen" if action in ["eat", "ramen_help"] else "pochette" if action == "pochette_visit" else "home"
					var place_id := "ramen_helper" if action == "ramen_help" else "ramen_main" if action == "eat" else "pochette_main" if action == "pochette_visit" else "home_" + resident_id
					if venue_visits.reserve(resident_id, venue_id, place_id, 1) < 0:
						_schedule_next_action(index)
						return
					venue_visits.arrive(resident_id)
					if action == "eat" or action == "pochette_visit":
						venue_welcome_until[venue_id] = game_seconds + 0.9
				state.phase = "act"
				state.erase("ramen_greeted_visit")
				state.erase("ramen_greet_until")
				state.remaining = _duration(action)
				if action == "labor_scout":
					world_event_next_attempt = minf(world_event_next_attempt, game_seconds)
				state.night_mat_sleeping = action == "rest" and _environment_state().period == "night"
				state.work_variant_started = false
				state.work_variant_finished = false
				state.work_variant_started = false
				state.work_variant_finished = false
				var facing := _action_facing(actor.position, action)
				actor.set_material_carry(false)
				var home_sleeping: bool = action == "home" and _environment_state().period == "night"
				actor.play_action("sleep" if home_sleeping or state.night_mat_sleeping else _actor_action(action), facing)
				var noticed_stage: int = int(state.growth_notice_stage)
				if action == "garden_tend" and noticed_stage == IdleGardenRules.next_stage(garden_state, content.garden):
					garden_state.noticed_stage = noticed_stage
					actor.show_cue(String(content.garden.growth_cues[noticed_stage]), _duration(action))
					_save_game()
				else:
					actor.show_cue("매트에서 잠들어요" if state.night_mat_sleeping else _arrival_cue(action), 1.8)
				if action in ["eat", "home", "pochette_visit", "ramen_help"]:
					_refresh_presentation_visibility()
					_refresh_venue_panel()
			else:
				actor.play_action("walk", route[int(state.route_index)] - actor.position)
	elif state.phase == "act":
		if state.action == "forest_observe":
			if _try_begin_live_transition(index) or _leave_forest_visit(index):
				return
		state.remaining = float(state.remaining) - delta
		if state.action == "work":
			if not bool(state.get("work_variant_started", false)) and float(state.remaining) <= _duration("work") - 2.0:
				actor.play_action("work_unique" if int(state.get("work_visits", 0)) % 2 == 0 else "work_hard", Vector2.DOWN)
				state.work_variant_started = true
			elif bool(state.get("work_variant_started", false)) and not bool(state.get("work_variant_finished", false)) \
					and float(state.remaining) <= _duration("work") - 4.0:
				actor.play_action("work", Vector2.DOWN)
				state.work_variant_finished = true
		if state.remaining <= 0.0:
			if state.action == "labor_scout":
				cancel_armor_request(index, "encounter_unavailable")
				_schedule_next_action(index)
				return
			if _is_labor_action(String(state.action)) and state.has("armor_request_id") and _begin_labor_return(index):
				return
			_finish_action(index)
			_mark_pair_ready(index)
			if state.action == "cushion" or state.get("night_mat_sleeping", false):
				if _try_begin_live_transition(index):
					return
				state = resident_states[index]
				state.phase = "wake"
				state.remaining = 2.0
				resident_states[index] = state
				actor.play_action("wake", Vector2.DOWN)
				return
			if _start_post_action_dwell(index):
				return
			_schedule_next_action(index)
			return
	elif state.phase == "wake":
		if _try_begin_live_transition(index):
			return
		state.remaining = float(state.remaining) - delta
		if state.remaining <= 0.0:
			_schedule_next_action(index)
			return
	elif state.phase == "dwell":
		if _try_begin_live_transition(index):
			return
		if not pair_session.is_empty() and pair_session.indices.has(index):
			return
		state.remaining = float(state.remaining) - delta
		if state.remaining <= 0.0:
			activity_log.append({"resident": state.id, "action": "dwell", "after_action": state.action,
				"duration": float(content.residents[index].dwell_seconds[state.action]),
				"prop_id": "", "scene_id": "", "time": game_seconds})
			_schedule_next_action(index)
			return
	elif state.phase == "recover":
		state.remaining = float(state.remaining) - delta
		if state.remaining <= 0.0:
			_schedule_next_action(index)
			return
	resident_states[index] = state


func _maybe_yield_narrow_passage() -> void:
	if not narrow_passage_yield.is_empty() or not pair_session.is_empty():
		return
	var passage: Dictionary = content.paths.narrow_passage
	var west_mid := _point(passage.west_mid)
	var east_mid := _point(passage.east_mid)
	for eastbound in range(resident_states.size()):
		if not _route_has_narrow_segment(resident_states[eastbound], west_mid, east_mid):
			continue
		for westbound in range(resident_states.size()):
			if westbound == eastbound or not _route_has_narrow_segment(resident_states[westbound], east_mid, west_mid):
				continue
			var east_actor: Node2D = resident_nodes[eastbound]
			var west_actor: Node2D = resident_nodes[westbound]
			if east_actor.position.distance_to(_point(passage.west_entry)) > 100.0 \
					or west_actor.position.distance_to(_point(passage.east_entry)) > 100.0:
				continue
			# Once a westbound resident has entered the neck, let that resident finish first.
			var west_inside: bool = west_actor.position.x < _point(passage.east_entry).x - 1.0 \
					and west_actor.position.y > _point(passage.east_entry).y + 1.0
			var passing_route: PackedVector2Array = resident_states[westbound if west_inside else eastbound].route
			var clear_index := passing_route.find(_point(passage.west_clear if west_inside else passage.east_clear))
			if clear_index < int(resident_states[westbound if west_inside else eastbound].route_index):
				continue
			if west_inside:
				for occupant: Dictionary in resident_states:
					if occupant.phase in ["act", "dwell"] and occupant.action == "rest" and int(occupant.goal_id) == int(content.activities.rest.approaches[1]):
						return
			var yielding: int = eastbound if west_inside else westbound
			var passing: int = westbound if west_inside else eastbound
			narrow_passage_yield = {"index": yielding, "passing": passing,
				"point": _point(passage.west_yield if west_inside else passage.east_yield),
				"clear": _point(passage.west_clear if west_inside else passage.east_clear),
				"side": "west" if west_inside else "east", "started_at": game_seconds}
			var state: Dictionary = resident_states[yielding]
			state.phase = "narrow_yield"
			resident_states[yielding] = state
			return


func _route_has_narrow_segment(state: Dictionary, first: Vector2, second: Vector2) -> bool:
	if state.phase != "travel":
		return false
	var route: PackedVector2Array = state.route
	var first_index := route.find(first)
	var second_index := route.find(second)
	var starts_at_first: bool = first_index < 0 and (state.position as Vector2).distance_to(first) <= 1.0
	if starts_at_first:
		first_index = int(state.route_index) - 1
	return (first_index >= 0 or starts_at_first) and second_index > first_index and int(state.route_index) <= second_index


func _narrow_passage_cleared() -> bool:
	var passing: Node2D = resident_nodes[int(narrow_passage_yield.passing)]
	var clear_point: Vector2 = narrow_passage_yield["clear"]
	if narrow_passage_yield.side == "east":
		return passing.position.x >= clear_point.x and passing.position.y <= clear_point.y
	return passing.position.x <= clear_point.x and passing.position.y >= clear_point.y


func _start_post_action_dwell(index: int) -> bool:
	var state: Dictionary = resident_states[index]
	var dwell: Dictionary = content.residents[index].get("dwell_seconds", {})
	if not dwell.has(state.action) or (not pair_session.is_empty() and pair_session.indices.has(index)) \
			or live_requests.has(index) or live_releases.has(index):
		return false
	state.phase = "dwell"
	state.remaining = float(dwell[state.action])
	resident_states[index] = state
	resident_nodes[index].play_action("look" if state.action == "rest" else "home",
		_action_facing(resident_nodes[index].position, String(state.action)))
	return true


func _wait_for_pair(index: int) -> bool:
	if pair_session.get("phase") != "invited" or not pair_session.ready.get(index, false):
		return false
	resident_states[index].phase = "pair_wait"
	resident_nodes[index].play_action("look", Vector2.DOWN)
	return true


func _schedule_next_action(index: int, preferred_action: String = "") -> void:
	venue_visits.cancel(String(resident_states[index].id))
	if _try_begin_live_transition(index):
		return
	if pair_session.get("phase") == "invited" and pair_session.indices.has(index):
		_mark_pair_ready(index)
		_wait_for_pair(index)
		return
	var actor: Node2D = resident_nodes[index]
	var state: Dictionary = resident_states[index]
	var previous_action: String = state.action
	var previous_goal_id: int = int(state.goal_id)
	if preferred_action.is_empty() and previous_action == "explore_walk" and EXPLORATION_AREAS.has(previous_goal_id) 			and actor.position.distance_to(path_graph.get_point_position(previous_goal_id)) <= 1.0:
		actor.set_walking_lane(Vector2.ZERO)
		state.exploration_entry = previous_goal_id
		state.exploration_choices = 0
		_choose_exploration(index)
		return
	var next_action := _choose_next_action(index) if preferred_action.is_empty() else preferred_action
	if _wait_for_pair(index):
		return
	var goal_id := -1 if next_action == "field_roam" else _choose_goal_id(index, next_action, true)
	if goal_id < 0 and next_action != "field_roam" and not preferred_action.is_empty():
		next_action = _choose_next_action(index)
		if _wait_for_pair(index):
			return
		goal_id = -1 if next_action == "field_roam" else _choose_goal_id(index, next_action, true)
	if goal_id < 0 and next_action != "field_roam":
		next_action = "home"
		goal_id = _choose_goal_id(index, next_action, true)
	var request: Dictionary = armor_requests.current(String(state.id))
	var activity_request: String = {"work": "labor", "pochette_visit": "pochette", "eat": "ramen", "ramen_help": "ramen_help",
		"labor_collect": "labor_collect", "labor_stickers": "labor_stickers", "labor_scout": "labor_scout"}.get(next_action, "")
	if request.is_empty() and not activity_request.is_empty():
		request_armor_visit(index, activity_request, false)
		request = armor_requests.current(String(state.id))
	if not request.is_empty() and request.action == next_action:
		state.armor_request_id = request.request_id
	elif state.has("armor_request_id"):
		cancel_armor_request(index, "action_changed")
	if next_action == "field_roam":
		if _begin_field_roam(index):
			return
		next_action = "home"
		goal_id = _choose_goal_id(index, next_action, true)
	state.action = next_action
	state.night_mat_sleeping = false
	state.growth_notice_stage = IdleGardenRules.next_stage(garden_state, content.garden) if next_action == "garden_tend" else 0
	state.phase = "travel"
	state.goal_id = goal_id
	state.goal = path_graph.get_point_position(int(state.goal_id))
	var travel_goal_id := goal_id
	if _is_labor_action(next_action) and state.has("armor_request_id"):
		if not labor_queue.has(String(state.id)):
			labor_queue.append(String(state.id))
		state.route = PackedVector2Array()
		state.route_index = 0
		state.field_stops = []
		state.erase("field_pause")
		state.phase = "labor_wait"
		if not _claim_labor_counter(index):
			actor.play_action("look", Vector2(armor_hub.anchors.labor.staff) - actor.position)
			actor.show_cue("일감 표를 고를 차례를 기다려요", 2.0)
		return
	if (previous_action == "work" or next_action == "work") and path_graph.has_point(previous_goal_id) and actor.position.distance_to(path_graph.get_point_position(previous_goal_id)) <= 1.0:
		var exit_route: PackedVector2Array = path_graph.get_point_path(previous_goal_id, travel_goal_id)
		if exit_route.size() > 1:
			exit_route.remove_at(0)
		state.route = exit_route
	else:
		state.route = IdleRouteGraph.route(path_graph, actor.position, travel_goal_id, -1)
	var shortcuts := []
	var walking_context := _walking_context(index)
	state.route = _walking_route(index, state.route, walking_context, shortcuts)
	var field_stops := []
	var leisurely := next_action in ["explore_walk", "event_walk", "east_walk", "river_lookout", "southeast_rest", "meadow_rest", "home", "rest"]
	if leisurely and _exploration_exit_reason(state, _environment_state().raining).is_empty():
		var outing_seed := hash([state.id, state.visits, state.goal_id])
		state.route = IdleRouteGraph.meadow_stroll(actor.position, state.route, map_mode, walking_context,
			outing_seed, EXPLORE_RADIUS + 18.0, shortcuts, field_stops)
	state.field_stops = field_stops
	state.erase("field_pause")
	state.land_shortcuts = shortcuts
	state.route_index = 0
	resident_states[index] = state
	actor.play_action("walk", state.route[0] - actor.position)
	if previous_action == "garden_tend":
		actor.show_cue("", 0.0)


# A resident about to enter the single-file road can wait on a checked
# shoulder while a resident inside finishes walking out along the graph.
func _wait_outside_narrow_road(index: int, target: Vector2, delta: float) -> bool:
	var actor: Node2D = resident_nodes[index]
	var previous: String = resident_states[index].get("narrow_shoulder_peer", "")
	resident_states[index].erase("narrow_shoulder_peer")
	var passage := IdleRouteGraph.WalkableLand.PROTECTED_PASSAGE.grow(EXPLORE_RADIUS)
	if passage.has_point(actor.position) or not passage.has_point(target) or actor.position.distance_to(target) > 140.0:
		return false
	var heading := actor.position.direction_to(target)
	for other in resident_nodes.size():
		var peer: Node2D = resident_nodes[other]
		var state: Dictionary = resident_states[other]
		if other == index or not peer.visible or state.phase != "travel":
			continue
		var holding: bool = previous == state.id and heading.dot(peer.position - actor.position) >= -CharacterEngine.FOLLOWING_CLEARANCE
		if not holding and not passage.has_point(peer.position):
			continue
		if peer.position.distance_to(actor.position) > 180.0 or absf(heading.cross(peer.position - actor.position)) > 55.0 \
				or heading.dot(CharacterEngine.road_heading(peer, state)) > -0.65:
			continue
		var foot := CharacterEngine.foot_position(actor)
		for side: Vector2 in [heading.orthogonal(), -heading.orthogonal()]:
			var shoulder := actor.position + side * maxf(actor.body_bounds.size.y, 96.0)
			if not _passing_lane_clear(foot, shoulder):
				continue
			var offset: Vector2 = actor.walking_lane_offset.move_toward(shoulder - actor.position, 90.0 * delta)
			var next_foot: Vector2 = actor.position + offset
			if _land_step_blocker(index, foot, next_foot, true) >= 0 or not _resident_mob_step_clear(foot, next_foot) \
					or not CharacterEngine.step_clear(foot, next_foot, temporary_role_view.walking_actors(), actor, 24.0):
				continue
			if not actor.walking_lane_offset.is_equal_approx(offset):
				if actor.current_action != "walk":
					actor.play_action("walk", side)
			elif actor.current_action != "explore_look":
				actor.play_action("explore_look", peer.position - actor.position)
			actor.set_walking_lane(offset)
			resident_states[index].narrow_shoulder_peer = state.id
			return true
	return false


# The two dry approach roads have shoulders outside the single-file midpoints.
# Only local avoidance can use these strips, never route shortcuts.
func _on_passage_shoulder(from: Vector2, to: Vector2) -> bool:
	for road: Array in [[35, 34, 33, 32], [30, 29, 28, 27, 26, 25, 24, 23], [24, 58]]:
		for i in range(1, road.size()):
			var start := path_graph.get_point_position(road[i - 1])
			var end := path_graph.get_point_position(road[i])
			if from.distance_to(Geometry2D.get_closest_point_to_segment(from, start, end)) <= 50.0 \
					and to.distance_to(Geometry2D.get_closest_point_to_segment(to, start, end)) <= 50.0:
				return true
	return false


# Some authored roads graze a scenery footprint. A resident on its edge can
# step out of it, while a resident already clear cannot cut back through it.
func _passing_lane_clear(origin: Vector2, target: Vector2) -> bool:
	return _egress_segment_clear(origin, target, _exploration_blockers())


func _egress_segment_clear(origin: Vector2, target: Vector2, blockers: Array) -> bool:
	if not IdleRouteGraph.WalkableLand.allows_segment(origin, target, map_mode, EXPLORE_RADIUS):
		return false
	for rect: Rect2 in blockers:
		var bounds := rect.grow(EXPLORE_RADIUS)
		if CharacterEngine.exits_footprint(origin, target, bounds):
			continue
		if IdlePropLayout.segment_intersects_rect(origin, target, bounds):
			return false
	return true


func _field_segment_clear(origin: Vector2, target: Vector2, blockers: Array) -> bool:
	if not IdleRouteGraph.WalkableLand.allows_segment(origin, target, map_mode, EXPLORE_RADIUS):
		return false
	for rect: Rect2 in blockers:
		if IdlePropLayout.segment_intersects_rect(origin, target, rect.grow(EXPLORE_RADIUS)):
			return false
	return true


func _field_reentry(origin: Vector2, blockers: Array, traffic_index: int = -1) -> int:
	var best := -1
	var distance := INF
	for node in path_graph.get_point_ids():
		var point := path_graph.get_point_position(node)
		var candidate := origin.distance_squared_to(point)
		if candidate < distance and _field_segment_clear(origin, point, blockers) \
				and (traffic_index < 0 or _land_step_blocker(traffic_index, origin, point, true) < 0):
			best = node
			distance = candidate
	return best


func _field_next_point(index: int, heading: Vector2, leg: int, blockers: Array) -> Vector2:
	var state: Dictionary = resident_states[index]
	var origin: Vector2 = resident_nodes[index].position
	var interest := Vector2.INF
	if leg == 0:
		for action: String in content.residents[index].get("preferred_outings", []):
			var activity: Dictionary = content.activities.get(action, {})
			if not activity.has("goal"):
				continue
			var point := _point(activity.goal)
			var distance := origin.distance_to(point)
			if distance >= 55.0 and distance < 330.0 and _outdoor_destination_pressure(index, point) < 1.4:
				interest = point
				break
	return IdleFreeRoam.choose(origin, heading, interest, map_mode, blockers,
		hash([state.id, state.visits, leg, "free_walk"]), EXPLORE_RADIUS)


func _can_field_roam(index: int) -> bool:
	var blockers: Array = _walking_context(index).blockers
	var origin: Vector2 = resident_nodes[index].position
	return _field_next_point(index, Vector2.ZERO, 0, blockers).is_finite() and _field_reentry(origin, blockers) >= 0


func _begin_field_roam(index: int) -> bool:
	var state: Dictionary = resident_states[index]
	var actor: Node2D = resident_nodes[index]
	var blockers: Array = _walking_context(index).blockers
	var target := _field_next_point(index, Vector2.ZERO, 0, blockers)
	if not target.is_finite():
		return false
	var entry := _field_reentry(actor.position, blockers)
	if entry < 0:
		return false
	state.action = "field_roam"
	state.phase = "field_walk"
	state.goal_id = -1
	state.field_target = target
	state.field_heading = actor.position.direction_to(target)
	state.field_leg = 0
	state.field_next_observation = game_seconds + ExplorationChoice.WALK_OBSERVATION_SECONDS
	state.field_next_action = ""
	state.field_trail = PackedVector2Array([path_graph.get_point_position(entry), actor.position])
	state.route = PackedVector2Array()
	state.route_index = 0
	actor.set_walking_lane(Vector2.ZERO)
	actor.play_action("walk", state.field_heading)
	return true


func _tick_field_roam(index: int, delta: float) -> void:
	var actor: Node2D = resident_nodes[index]
	var state: Dictionary = resident_states[index]
	if live_releases.has(index):
		state.erase("field_completed")
		_start_live_reaction(index)
		return
	if live_requests.has(index) and (not live_sessions.connected or live_sessions.awaiting_snapshot):
		if actor.current_action != "look":
			actor.play_action("look", state.field_heading)
		return
	var urgent := _urgent_destination(index)
	if live_requests.has(index) or not urgent.is_empty():
		state.erase("field_completed")
		state.field_next_action = urgent
		state.phase = "field_return"
	elif state.phase != "field_return" and game_seconds >= float(state.field_next_observation):
		state.field_next_observation = game_seconds + ExplorationChoice.WALK_OBSERVATION_SECONDS
		var opportunity := _observe_field_opportunity(index)
		if not opportunity.is_empty():
			actor.show_cue({"work": "풀을 좀 뽑아 갈까?", "eat": "여기서 먹고 갈까?", "rest": "저기서 쉬고 가자"}.get(opportunity, "잠깐 들렀다 가자"), 2.0)
			state.field_next_action = opportunity
			state.phase = "field_return"

	var blockers: Array = _walking_context(index).blockers
	var circle_clearance := false
	if state.phase == "field_return":
		var trail: PackedVector2Array = state.field_trail
		# Join a visible graph point directly. Behind an obstacle, retrace checked ground.
		var trail_clear := _field_segment_clear(actor.position, trail[-1], blockers)
		if not state.get("field_rejoining", false) or not trail_clear:
			var entry := _field_reentry(actor.position, blockers)
			if entry < 0 and not trail_clear:
				# A neighbor's padded square may cover the starting foot even when
				# the real 16px clearance disk leaves a safe route back to the road.
				var static_blockers: Array = _walking_context(index, false).blockers
				entry = _field_reentry(actor.position, static_blockers, index)
				if entry >= 0:
					blockers = static_blockers
					circle_clearance = true
			if entry >= 0:
				trail = PackedVector2Array([path_graph.get_point_position(entry)])
				state.field_rejoining = true
		while not trail.is_empty() and actor.position.distance_to(trail[-1]) <= 0.05:
			trail.resize(trail.size() - 1)
		state.field_trail = trail
		if trail.is_empty():
			state.goal_id = path_graph.get_closest_point(actor.position)
			var next := String(state.field_next_action)
			for key in ["field_trail", "field_heading", "field_target", "field_leg", "field_next_observation",
					"field_next_action", "field_rejoining", "field_walking_to"]:
				state.erase(key)
			if state.get("field_completed", false):
				state.recent.append("field_roam")
				if state.recent.size() > 2:
					state.recent.pop_front()
				state.erase("field_completed")
			if not next.is_empty() and _choose_goal_id(index, next, true) < 0:
				next = ""
			_schedule_next_action(index, next)
			return
		state.field_target = trail[-1]
	elif state.phase == "field_look":
		state.remaining -= delta
		if state.remaining > 0.0:
			return
		state.field_leg += 1
		var legs := 3 + posmod(hash([state.id, state.visits, "outing_length"]), 3)
		if state.field_leg >= legs:
			state.field_completed = true
			state.phase = "field_return"
			return
		var target := _field_next_point(index, state.field_heading, state.field_leg, blockers)
		if not target.is_finite():
			state.phase = "field_return"
			return
		state.field_target = target
		state.field_heading = actor.position.direction_to(target)
		state.phase = "field_walk"
	var target: Vector2 = state.field_target
	if not _field_segment_clear(actor.position, target, blockers):
		if state.phase == "field_walk":
			state.phase = "field_return"
		if actor.current_action != "look":
			actor.play_action("look", state.field_heading)
		return
	if actor.current_action != "walk" or state.get("field_walking_to") != target:
		state.field_walking_to = target
		actor.play_action("walk", target - actor.position)
	var speed := float(content.residents[index].speed)
	var next: Vector2 = actor.walking_step(target, target, speed * 0.84, delta).position
	if CENTRAL_PASSING_AREA.has_point(actor.position) or (temporary_role_view != null and not temporary_role_view.actors.is_empty()) \
			or not _resident_mob_step_clear(actor.position, next):
		if _yield_to_land_traffic(index, target, next, Vector2.ZERO, delta):
			return
	elif circle_clearance:
		if _land_step_blocker(index, actor.position, next, true) >= 0:
			actor.play_action("look", state.field_heading)
			return
	actor.walk_toward_waypoint(target, target, speed * 0.84, speed, delta)
	state.position = actor.position
	if state.phase == "field_walk" and actor.position.distance_to(target) <= 0.05:
		state.field_trail.append(actor.position)
		state.phase = "field_look"
		state.remaining = 1.0 + 0.3 * posmod(hash([state.id, state.visits, state.field_leg]), 5)
		actor.play_action("explore_look", state.field_heading)


func _walking_context(index: int, include_residents: bool = true) -> Dictionary:
	var blockers := _exploration_blockers()
	# Keep the graph approaches around work areas even while the slots are empty.
	# The 40 px footprint plus the shortcut's 26 px clearance preserves a 65 px walking gap.
	var work_footprint_half_size := Vector2(40.0, 40.0)
	for slot: int in content.activities.work.approaches:
		var center := path_graph.get_point_position(slot)
		blockers.append(Rect2(center - work_footprint_half_size, work_footprint_half_size * 2.0))
	# Visiting bays remain places to stop, not shortcuts through a future visitor.
	var visit_slots: Array = content.activities.friend.approaches.duplicate()
	for activity: String in ["reviewing", "testing"]:
		visit_slots.append_array(content.live_activity_stations[activity].approaches)
	var protected_visits := {}
	for slot: int in visit_slots:
		if protected_visits.has(slot):
			continue
		protected_visits[slot] = true
		var center := path_graph.get_point_position(slot)
		blockers.append(Rect2(center - Vector2(18, 18), Vector2(36, 36)))
	if include_residents:
		for occupant: Dictionary in _exploration_occupants(index):
			var radius := Vector2.ONE * float(occupant.radius)
			blockers.append(Rect2(occupant.position - radius, radius * 2.0))
	# Keep furniture slots clear even if the player moves furniture mid-trip.
	for slot: Dictionary in prop_slots.values():
		for prop_id: String in slot.get("allowed", IdlePropLayout.PROP_IDS):
			blockers.append(IdlePropLayout.prop_rect(content, prop_id, slot))
	var protected := PackedVector2Array()
	for point: Array in content.paths.narrow_passage.values():
		protected.append(_point(point))
	# Includes the visual lane offset used by residents on the outer roads.
	return {"blockers": blockers, "protected": protected}


func _walking_route(index: int, road: PackedVector2Array, context: Dictionary = {}, shortcut_indices: Array = []) -> PackedVector2Array:
	shortcut_indices.clear()
	if road.size() < 2:
		return road
	if context.is_empty():
		context = _walking_context(index)
	return IdleRouteGraph.across_land(resident_nodes[index].position, road, map_mode,
		context.blockers, context.protected, EXPLORE_RADIUS + 18.0, shortcut_indices)


func _exploration_blockers() -> Array:
	var blocked: Array = [Rect2(325, 619, 170, 81), Rect2(928, 570, 144, 80), Rect2(780, 400, 80, 85)]
	blocked.append_array(preload("res://scripts/idle_game/idle_open_ground.gd").village_scenery_blockers())
	blocked.append_array(canon_places.blocking_rects())
	blocked.append_array(armor_hub.blocking_rects())
	for resident: Dictionary in content.residents:
		var visual: Dictionary = resident.get("home_visual", {})
		if not visual.is_empty():
			blocked.append(Rect2(_point(resident.home) - _point(visual.pivot), _point(visual.size)))
	for prop_id in placed_props:
		var visual: Dictionary = prop_definitions.get(prop_id, {}).get("visual", {})
		if not visual.is_empty():
			var anchor := _point(prop_anchors.get(prop_id, content.activities[prop_id].goal))
			blocked.append(Rect2(anchor - _point(visual.pivot), _point(visual.size)))
	return blocked


func _exploration_occupants(index: int) -> Array:
	var occupants := []
	for other in range(resident_nodes.size()):
		if other == index or not resident_nodes[other].visible:
			continue
		occupants.append({"position": CharacterEngine.foot_position(resident_nodes[other]), "radius": EXPLORE_RADIUS})
		if resident_states[other].phase == "explore_move":
			occupants.append({"position": resident_states[other].exploration_target, "radius": EXPLORE_RADIUS})
	if temporary_role_view != null:
		for actor: Node2D in temporary_role_view.walking_actors():
			if actor.visible:
				occupants.append({"position": actor.position, "radius": EXPLORE_RADIUS})
	for passer: Node2D in neighborhood_passers:
		if passer.visible:
			occupants.append({"position": passer.position, "radius": EXPLORE_RADIUS})
	return occupants


func _on_land_travel(index: int) -> bool:
	var state: Dictionary = resident_states[index]
	return state.has("field_trail") or (state.phase in ["travel", "live_travel", "live_manager_travel", "pair_gather", "pair_travel"] \
		and int(state.route_index) in state.get("land_shortcuts", []))


func _southwest_passing_road(from: Vector2, to: Vector2) -> bool:
	return SOUTHWEST_PASSING_AREA.has_point(from) and SOUTHWEST_PASSING_AREA.has_point(to)


func _land_step_blocker(index: int, from: Vector2, to: Vector2, all_residents: bool = false, anchor_to := Vector2.INF) -> int:
	var is_shortcut := _on_land_travel(index)
	var phase: String = resident_states[index].phase
	var from_plaza := CENTRAL_PASSING_AREA.has_point(from)
	var to_plaza := CENTRAL_PASSING_AREA.has_point(to)
	var in_plaza := from_plaza and to_plaza and phase not in ["pair_gather", "pair_travel"]
	if phase in ["live_travel", "live_manager_travel"]:
		in_plaza = from_plaza or to_plaza
	var in_southwest := map_mode == "full" and _southwest_passing_road(from, to)
	var event_cast: Array = world_events.participant_ids() if world_events != null else []
	for other in range(resident_nodes.size()):
		var in_event: bool = String(resident_states[other].id) in event_cast
		var at_work: bool = phase in ["travel", "live_travel", "live_manager_travel"] \
			and resident_states[other].phase == "act" and resident_states[other].action == "work"
		var road_encounter := CharacterEngine.is_road_traveller(phase) \
			and CharacterEngine.is_road_traveller(resident_states[other].phase)
		var pair_mate: bool = phase in ["pair_gather", "pair_travel"] and not pair_session.is_empty() \
			and other in pair_session.indices
		if other == index or not resident_nodes[other].visible \
				or (not road_encounter and not pair_mate and not at_work and not in_event and not all_residents and not in_plaza \
					and not in_southwest and not is_shortcut and not _on_land_travel(other)):
			continue
		var waiting: float = float(resident_states[index].get("traffic_wait_seconds", 0.0))
		var keep_plaza_gap := waiting < 2.0 or RAMEN_NORTH_TRAFFIC_AREA.has_point(from)
		var plaza_clearance := CENTRAL_PASSING_CLEARANCE if keep_plaza_gap else EXPLORE_RADIUS * 2.0
		var clearance := maxf(plaza_clearance, 24.0) if in_plaza and in_event else plaza_clearance if in_plaza else 24.0 if in_event else EXPLORE_RADIUS * 2.0
		var peer_foot := CharacterEngine.foot_position(resident_nodes[other])
		if not in_plaza and phase == "travel" and resident_states[other].phase == "travel" \
				and from.distance_to(peer_foot) <= CharacterEngine.FOLLOWING_CLEARANCE + from.distance_to(to):
			var heading := CharacterEngine.road_heading(resident_nodes[index], resident_states[index])
			# The open work district also shares intermediate junctions between
			# ticket, plot and through traffic approaching at different angles.
			if IdleRouteGraph.WalkableLand.SOUTH_WORK_LAND.has_point(from) \
					or heading.dot(CharacterEngine.road_heading(resident_nodes[other], resident_states[other])) > 0.7:
				clearance = maxf(clearance, CharacterEngine.FOLLOWING_CLEARANCE)
		if at_work:
			clearance = maxf(clearance, 65.0)
			if anchor_to.is_finite() and not CharacterEngine.clears_foot(resident_nodes[index].position,
					anchor_to, peer_foot, clearance):
				return other
		if not CharacterEngine.clears_foot(from, to, peer_foot, clearance):
			return other
	return -1


func _crowd_escape_route(index: int, origin: Vector2, step: Vector2, goal_id: int) -> PackedVector2Array:
	var neighbors := PackedVector2Array()
	var crowded := false
	var center := Vector2.ZERO
	for other in resident_nodes.size():
		if other == index or not resident_nodes[other].visible:
			continue
		var foot := CharacterEngine.foot_position(resident_nodes[other])
		if origin.distance_to(foot) > 54.0:
			continue
		neighbors.append(foot)
		center += foot
		crowded = crowded or not CharacterEngine.clears_foot(origin, step, foot, 30.0)
	if neighbors.size() < 2 or not crowded:
		return PackedVector2Array()
	var away := (origin - center / float(neighbors.size())).normalized()
	if away.is_zero_approx():
		away = Vector2.RIGHT
	var blockers: Array = _walking_context(index, false).blockers
	var walkers: Array = resident_nodes + neighborhood_passers + temporary_role_view.walking_actors()
	var actor: Node2D = resident_nodes[index]
	for angle: float in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0, 0.75 * PI, -0.75 * PI, PI]:
		var candidate := origin + away.rotated(angle) * 64.0
		if not _egress_segment_clear(origin, candidate, blockers) \
				or not CharacterEngine.step_clear(origin, candidate, walkers, actor, 30.0):
			continue
		var best := PackedVector2Array()
		var best_cost := INF
		for id in path_graph.get_point_ids():
			if path_graph.is_point_disabled(id):
				continue
			var entry := path_graph.get_point_position(id)
			var distance := candidate.distance_to(entry)
			if distance > 110.0 or distance >= best_cost or not _field_segment_clear(candidate, entry, blockers) \
					or not CharacterEngine.step_clear(candidate, entry, walkers, actor, 30.0):
				continue
			var route := path_graph.get_point_path(id, goal_id)
			if route.is_empty():
				continue
			var cost := _route_length(candidate, route)
			if cost < best_cost:
				best = route
				best_cost = cost
		if not best.is_empty():
			best.insert(0, candidate)
			return best
	return PackedVector2Array()


func _resident_mob_step_clear(from: Vector2, to: Vector2, foot_clearance_only := false) -> bool:
	for mob in background_mobs:
		if not mob.resident_step_clear(from, to, foot_clearance_only):
			return false
	for passer in neighborhood_passers:
		if not passer.resident_step_clear(from, to, foot_clearance_only):
			return false
	return true


func _yield_to_land_traffic(index: int, target: Vector2, next: Vector2, next_lane: Vector2, delta: float) -> bool:
	var state: Dictionary = resident_states[index]
	var in_plaza := CENTRAL_PASSING_AREA.has_point(resident_nodes[index].position)
	if state.get("traffic_wait_target", Vector2.INF) != target or not in_plaza:
		state.erase("traffic_wait_seconds")
		state.traffic_wait_target = target
	var actor: Node2D = resident_nodes[index]
	var foot: Vector2 = actor.position + actor.walking_lane_offset
	# A partner can settle on a temporary detour before its walker arrives.
	# Rejoin the assigned bay directly only across clear ground and clear feet.
	if state.phase == "pair_travel" and not pair_session.get("arrived_at", {}).is_empty() and _on_land_travel(index) \
			and int(state.route_index) < state.route.size() - 1:
		var bay: Vector2 = state.route[-1] + actor.walking_lane_offset
		var walkers: Array = resident_nodes + neighborhood_passers + temporary_role_view.walking_actors()
		if foot.distance_to(bay) <= 140.0 and _allows_temporary_detour(foot, bay) \
				and CharacterEngine.step_clear(foot, bay, walkers, actor, EXPLORE_RADIUS * 2.0) \
				and _resident_mob_step_clear(foot, bay):
			state.route_index = state.route.size() - 1
			return true
	# Only an actual crowd triggers this escape. Ordinary two-way traffic keeps its route.
	var junction_target := target == path_graph.get_point_position(CENTRAL_JUNCTION) \
		or RAMEN_NORTH_TRAFFIC_AREA.has_point(target)
	if state.phase == "travel" and not junction_target and not state.has("field_trail") and int(state.goal_id) >= 0 \
			and game_seconds >= float(state.get("next_crowd_escape_at", 0.0)):
		var destination := path_graph.get_closest_point(state.route[-1])
		var road := _crowd_escape_route(index, foot, next + next_lane, destination)
		if not road.is_empty():
			state.route = road
			state.route_index = 0
			state.land_shortcuts = [0, 1]
			state.field_stops = []
			state.next_crowd_escape_at = game_seconds + 3.0
			state.erase("traffic_wait_seconds")
			actor.play_action("walk", road[0] - actor.position)
			return true
	var other := _land_step_blocker(index, foot, next + next_lane, false, next)
	var guests: Array = temporary_role_view.walking_actors() if temporary_role_view != null else []
	guests.append_array(neighborhood_passers)
	var guest_clearance := CENTRAL_PASSING_CLEARANCE if CENTRAL_PASSING_AREA.has_point(foot) else 24.0
	var blocked_by_guest := not CharacterEngine.step_clear(foot, next + next_lane, guests, actor, guest_clearance)
	var blocked_by_mob := not _resident_mob_step_clear(foot, next + next_lane)
	var mob_wait: Dictionary = state.get("mob_traffic_wait", {})
	if not mob_wait.is_empty() and mob_wait.target != target:
		state.erase("mob_traffic_wait")
		mob_wait = {}
	if blocked_by_mob and mob_wait.is_empty():
		mob_wait = {"target": target, "since": game_seconds}
		state.mob_traffic_wait = mob_wait
	# A narrow road can run out of room for sprite clearance. Keep the
	# physical space at the feet so residents can reach the authored waypoint.
	var foot_clearance_only := not mob_wait.is_empty() \
		and game_seconds - float(mob_wait.since) >= MOB_PRESENTATION_WAIT_SECONDS
	if blocked_by_mob and foot_clearance_only:
		blocked_by_mob = not _resident_mob_step_clear(foot, next + next_lane, true)
	if other < 0 and not blocked_by_guest and not blocked_by_mob:
		return false
	# A passing lane can put the visible foot far from its graph anchor.
	# Settle onto the road before detouring around a stationary worker so
	# the work-plot clearance protects both positions.
	if other >= 0 and resident_states[other].phase == "act" and resident_states[other].action == "work" \
			and not actor.walking_lane_offset.is_zero_approx():
		var settled: Vector2 = actor.walking_lane_offset.move_toward(Vector2.ZERO, 90.0 * delta)
		var settled_foot: Vector2 = actor.position + settled
		if _land_step_blocker(index, foot, settled_foot, true) < 0 and _resident_mob_step_clear(foot, settled_foot) \
				and CharacterEngine.step_clear(foot, settled_foot, guests, actor, guest_clearance):
			actor.set_walking_lane(settled)
			return true
	if in_plaza:
		state.traffic_wait_seconds = float(state.get("traffic_wait_seconds", 0.0)) + delta
		if state.traffic_wait_seconds >= 1.25 and _bypass_crowded_junction(index, target):
			return true
		if state.traffic_wait_seconds >= 8.0 and state.phase == "travel":
			state.erase("traffic_wait_seconds")
			state.recent_goal_ids.append(int(state.goal_id))
			if state.recent_goal_ids.size() > 3:
				state.recent_goal_ids.pop_front()
			_schedule_next_action(index)
			return true
	var direction := actor.position.direction_to(target)
	var lane: Vector2 = actor.walking_lane_offset
	# Stable priority avoids two face-to-face walkers repeatedly swapping sides.
	# A stationary resident cannot yield, so the moving resident goes around them.
	var other_moving: bool = other >= 0 and resident_states[other].phase in ["travel", "live_travel", "live_manager_travel", "pair_gather", "pair_travel", "field_walk", "field_return", "explore_move", "explore_exit"]
	var yield_to_event := other >= 0 and character_engine.owner(self, other) == CharacterEngine.Owner.WORLD_EVENT
	if yield_to_event or not other_moving or String(resident_states[index].id) > String(resident_states[other].id) or resident_nodes[other].current_action == "explore_look":
		var distance := minf(float(content.residents[index].speed) * 0.55 * delta, 8.0)
		var blockers := _exploration_blockers()
		for slot: Dictionary in prop_slots.values():
			for prop_id: String in slot.get("allowed", IdlePropLayout.PROP_IDS):
				blockers.append(IdlePropLayout.prop_rect(content, prop_id, slot))
		var side_step := direction.orthogonal()
		if other >= 0 and resident_states[other].phase == "act" and resident_states[other].action == "work" \
				and side_step.dot(foot - CharacterEngine.foot_position(resident_nodes[other])) < 0.0:
			side_step = -side_step
		if blocked_by_mob:
			for mob in background_mobs + neighborhood_passers:
				if not mob.resident_step_clear(foot, next + next_lane, foot_clearance_only):
					if side_step.dot(foot - mob.position) < 0.0:
						side_step = -side_step
					break
		var directions: Array[Vector2] = [side_step, -side_step]
		if other_moving and state.phase == "travel":
			var away := CharacterEngine.foot_position(resident_nodes[other]).direction_to(foot)
			var tangent := away.orthogonal()
			if tangent.dot(direction) < 0.0:
				tangent = -tangent
			directions.append_array([tangent, -tangent, away])
			# Axis-aligned scenery can leave a horizontal or vertical strip
			# between two margins where an oblique step crosses one edge.
			var along_x := Vector2(signf(away.x), 0.0)
			var along_y := Vector2(0.0, signf(away.y))
			if not along_x.is_zero_approx():
				directions.append(along_x)
			if not along_y.is_zero_approx():
				directions.append(along_y)
		for side: Vector2 in directions:
			var candidate := foot + side * distance
			if (not IdleRouteGraph.WalkableLand.allows_segment(foot, candidate, map_mode, EXPLORE_RADIUS) \
					and not _on_passage_shoulder(foot, candidate)) \
					or _land_step_blocker(index, foot, candidate, true, actor.position + side * distance) >= 0 \
					or not CharacterEngine.step_clear(foot, candidate, guests, actor, guest_clearance) \
					or not _resident_mob_step_clear(foot, candidate, foot_clearance_only):
				continue
			if blockers.any(func(rect: Rect2):
				var margin := rect.grow(EXPLORE_RADIUS)
				return IdlePropLayout.segment_intersects_rect(foot, candidate, margin) \
					and (state.phase != "travel" or not CharacterEngine.exits_footprint(foot, candidate, margin))):
				continue
			actor.play_action("walk", side)
			actor.set_walking_lane(lane)
			actor.position += side * distance
			resident_states[index].position = actor.position
			return true
	if actor.current_action != "explore_look":
		actor.play_action("explore_look", direction)
		actor.set_walking_lane(lane)
	return true


func _bypass_crowded_junction(index: int, target: Vector2) -> bool:
	var state: Dictionary = resident_states[index]
	var goal_id := int(state.get("goal_id", -1))
	if state.phase not in ["travel", "live_travel", "live_manager_travel"] or not path_graph.has_point(goal_id) \
			or game_seconds < float(state.get("next_junction_replan_at", 0.0)):
		return false
	var actor: Node2D = resident_nodes[index]
	var junction_id := RAMEN_NORTH_JUNCTION if RAMEN_NORTH_TRAFFIC_AREA.has_point(target) else CENTRAL_JUNCTION
	if goal_id == junction_id or not path_graph.has_point(junction_id):
		return false
	var junction := path_graph.get_point_position(junction_id)
	if actor.position.distance_to(junction) > 95.0 or _outdoor_destination_pressure(index, junction) < 1.4:
		return false
	state.next_junction_replan_at = game_seconds + 2.0
	var walkers: Array = resident_nodes + neighborhood_passers + temporary_role_view.walking_actors()
	var static_blockers := _exploration_blockers()
	var clearance := EXPLORE_RADIUS * 2.0 if junction_id == CENTRAL_JUNCTION else CENTRAL_PASSING_CLEARANCE
	var origin := CharacterEngine.foot_position(actor)
	var alternative := PackedVector2Array()
	var best_cost := INF
	path_graph.set_point_disabled(junction_id, true)
	if junction_id == RAMEN_NORTH_JUNCTION:
		path_graph.set_point_disabled(RAMEN_NORTH_BYPASS, false)
	for id in path_graph.get_point_ids():
		if path_graph.is_point_disabled(id):
			continue
		var entry := path_graph.get_point_position(id)
		var distance := origin.distance_to(entry)
		if distance > 120.0 or distance >= best_cost or not _field_segment_clear(origin, entry, static_blockers) \
				or not CharacterEngine.step_clear(origin, entry, walkers, actor, clearance):
			continue
		var route := path_graph.get_point_path(id, goal_id)
		if route.is_empty():
			continue
		var length := _route_length(origin, route)
		if length < best_cost:
			best_cost = length
			alternative = route
	path_graph.set_point_disabled(junction_id, false)
	if junction_id == RAMEN_NORTH_JUNCTION:
		path_graph.set_point_disabled(RAMEN_NORTH_BYPASS, true)
	if alternative.is_empty():
		return false
	state.route = alternative
	state.route_index = 0
	state.land_shortcuts = [0]
	state.field_stops = []
	state.next_crowd_escape_at = game_seconds + 3.0
	state.erase("traffic_wait_seconds")
	actor.play_action("walk", alternative[0] - actor.position)
	return true


func _explorer_blocks_step(index: int, from: Vector2, to: Vector2) -> bool:
	var clearance := EXPLORE_RADIUS * 2.0
	for other in range(resident_states.size()):
		if other == index or (not resident_states[index].has("exploration_footprint_entry")
				and not resident_states[other].has("exploration_entry")
				and not resident_states[other].has("exploration_footprint_entry")):
			continue
		var center: Vector2 = resident_nodes[other].position
		if center.distance_to(from) <= clearance and center.distance_to(to) > center.distance_to(from) \
				and (from - center).dot(to - from) >= 0.0:
			continue
		if center.distance_to(Geometry2D.get_closest_point_to_segment(center, from, to)) <= clearance:
			return true
	return false


func _step_around_exploration_entry(index: int, direction: Vector2, distance: float) -> bool:
	var state: Dictionary = resident_states[index]
	if not state.has("exploration_footprint_entry"):
		return false
	var actor: Node2D = resident_nodes[index]
	var area: Rect2 = EXPLORATION_AREAS[int(state.exploration_footprint_entry)]
	var blockers := _exploration_blockers()
	var occupants := _exploration_occupants(index)
	var side := direction.orthogonal()
	for offset in [side, -side]:
		var target: Vector2 = actor.position + offset * distance
		if not ExplorationRules.local_path(actor.position, target, area, blockers, occupants, EXPLORE_RADIUS).ok:
			continue
		actor.set_walking_lane(Vector2.ZERO)
		actor.play_action("walk", offset)
		actor.position = target
		state.position = target
		return true
	return false


func _on_exploration_road(point: Vector2) -> bool:
	for id in path_graph.get_point_ids():
		var a := path_graph.get_point_position(id)
		for other in path_graph.get_point_connections(id):
			if other <= id:
				continue
			var b := path_graph.get_point_position(other)
			if point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b)) < EXPLORE_ROAD_CLEARANCE:
				return true
	return false


func _choose_exploration(index: int) -> void:
	var state: Dictionary = resident_states[index]
	var actor: Node2D = resident_nodes[index]
	var entry: int = state.exploration_entry
	var area: Rect2 = EXPLORATION_AREAS[entry]
	if live_requests.has(index) or not _exploration_exit_reason(state, _environment_state().raining).is_empty() or int(state.exploration_choices) >= 3:
		state.phase = "explore_exit"
		return
	state.exploration_choices += 1
	state.position = actor.position
	var nearby := _nearby_exploration_friends(index)
	var seed_value := hash([state.id, state.visits, state.exploration_choices])
	var roll := float(posmod(seed_value, 1000)) / 1000.0
	var decision := ExplorationChoice.choose(state, nearby, {"can_explore": true, "now": game_seconds}, roll)
	if decision.choice == "explore":
		var candidates := []
		var inset := ExplorationAreas.destination_bounds(entry, actor.position.distance_to(path_graph.get_point_position(entry)) <= 1.0)
		for offset in range(8):
			var variation := hash([seed_value, offset])
			var point := inset.position + inset.size * Vector2(
				float(posmod(variation, 997)) / 996.0, float(posmod(variation >> 10, 991)) / 990.0)
			if point.distance_to(actor.position) >= 22.0 and not _on_exploration_road(point):
				candidates.append(point)
		var blockers := _exploration_blockers()
		var occupants := _exploration_occupants(index)
		for candidate: Vector2 in candidates:
			var waypoint := exploration_navigation.waypoint(actor, candidate, area, blockers, EXPLORE_RADIUS)
			if not waypoint.is_finite() or not _resident_mob_step_clear(actor.position, waypoint) or not ExplorationRules.local_path(
					actor.position, waypoint, area, blockers, occupants, EXPLORE_RADIUS).ok:
				continue
			if occupants.any(func(occupant: Dictionary) -> bool:
				return candidate.distance_to(occupant.position) <= EXPLORE_RADIUS + float(occupant.radius)):
				continue
			state.phase = "explore_move"
			state.exploration_seen_friends = nearby.map(func(friend: Dictionary): return friend.id)
			state.exploration_observe_at = game_seconds + ExplorationChoice.WALK_OBSERVATION_SECONDS
			state.exploration_target = candidate
			actor.play_action("walk", waypoint - actor.position)
			return
	elif decision.choice == "nearby_resident":
		for other in range(resident_states.size()):
			if resident_states[other].id == decision.target_id:
				if _begin_exploration_approach(index, other):
					return
	_begin_exploration_pause(index)


func _nearby_exploration_friends(index: int) -> Array[Dictionary]:
	var nearby: Array[Dictionary] = []
	var state: Dictionary = resident_states[index]
	var origin: Vector2 = resident_nodes[index].position
	for other in range(resident_nodes.size()):
		var candidate: Dictionary = resident_states[other]
		if other == index or candidate.phase != "explore_pause" or candidate.get("exploration_entry", -1) != state.exploration_entry:
			continue
		if candidate.has("exploration_approach_owner") or not character_engine.permits_event(self, other) \
				or not resident_nodes[other].visible or not armor_requests.current(candidate.id).is_empty() \
				or not _exploration_exit_reason(candidate, _environment_state().raining).is_empty():
			continue
		if origin.distance_to(resident_nodes[other].position) <= ExplorationChoice.NEARBY_RADIUS:
			nearby.append(_exploration_observation(other, true))
	return nearby


func _observe_while_walking(index: int) -> void:
	var state: Dictionary = resident_states[index]
	if state.has("exploration_approach_peer") or game_seconds < float(state.get("exploration_observe_at", 0)):
		return
	state.exploration_observe_at = game_seconds + ExplorationChoice.WALK_OBSERVATION_SECONDS
	var nearby := _nearby_exploration_friends(index)
	var previous: Array = state.get("exploration_seen_friends", [])
	state.exploration_seen_friends = nearby.map(func(friend: Dictionary): return friend.id)
	var arrivals: Array[Dictionary] = nearby.filter(func(friend: Dictionary): return friend.id not in previous)
	if arrivals.is_empty():
		return
	state.position = resident_nodes[index].position
	var decision := ExplorationChoice.choose_companion(state, arrivals, game_seconds)
	if decision.choice == "nearby_resident":
		for other in range(resident_states.size()):
			if resident_states[other].id == decision.target_id:
				_begin_exploration_approach(index, other)
				break


func _begin_exploration_pause(index: int) -> void:
	var state: Dictionary = resident_states[index]
	var actor: Node2D = resident_nodes[index]
	var resident: Dictionary = content.residents[index]
	var preference := String(resident.get("preference", "rest"))
	var seed_value := hash([state.id, state.visits, state.exploration_choices, "look"])
	var interests := []
	for other in range(resident_nodes.size()):
		if other != index and resident_nodes[other].visible \
				and actor.position.distance_to(resident_nodes[other].position) <= ExplorationChoice.NEARBY_RADIUS:
			interests.append({"id": "resident:" + String(resident_states[other].id),
				"position": resident_nodes[other].position, "bias": 32.0})
	for action: String in content.activities:
		var activity: Dictionary = content.activities[action]
		if action in ["home", "explore_walk"] or not activity.has("goal"):
			continue
		var point := Vector2(float(activity.goal[0]), float(activity.goal[1]))
		if actor.position.distance_to(point) <= 240.0:
			interests.append({"id": "place:" + action, "position": point,
				"bias": 64.0 if action == preference else 0.0})
	if map_mode == "full":
		for zone: String in IdleEventMapExtension.ZONES:
			var point: Vector2 = IdleEventMapExtension.ZONES[zone].bounds.get_center()
			if actor.position.distance_to(point) <= 240.0:
				interests.append({"id": "view:" + zone, "position": point, "bias": 20.0})
	# Keep the incoming heading when no actual nearby subject is available.
	var direction: Vector2 = {"N": Vector2.UP, "E": Vector2.RIGHT, "W": Vector2.LEFT,
		"S": Vector2.DOWN}.get(String(actor.sprite.animation).get_slice("_", 1), Vector2.DOWN)
	var best_cost := INF
	state.exploration_interest = "heading"
	for interest: Dictionary in interests:
		var offset: Vector2 = interest.position - actor.position
		if offset.length() < 4.0:
			continue
		var variation := float(posmod(hash([seed_value, interest.id]), 1000)) / 1000.0
		var cost: float = offset.length() - float(interest.bias) + variation * 80.0
		if cost < best_cost:
			best_cost = cost
			direction = offset.normalized()
			state.exploration_interest = interest.id
	var dwell: Dictionary = resident.get("dwell_seconds", {})
	var base := float(dwell.get(preference, 1.5))
	var variation := float(posmod(seed_value, 1000)) / 1000.0
	state.phase = "explore_pause"
	state.remaining = clampf(base * (0.65 + variation * 0.5), 1.0, 4.5)
	actor.play_action("explore_look", direction)


func _begin_exploration_approach(index: int, other: int) -> bool:
	var state: Dictionary = resident_states[index]
	var peer: Dictionary = resident_states[other]
	if index == other or state.has("exploration_approach_owner") or peer.has("exploration_approach_owner") \
			or state.has("exploration_approach_peer") or peer.has("exploration_approach_peer"):
		return false
	if peer.phase != "explore_pause" or peer.get("exploration_entry", -1) != state.exploration_entry \
			or live_requests.has(index) or live_requests.has(other) \
			or not _exploration_exit_reason(peer, _environment_state().raining).is_empty():
		return false
	var actor: Node2D = resident_nodes[index]
	var friend: Node2D = resident_nodes[other]
	var direction := (actor.position - friend.position).normalized()
	if direction.is_zero_approx():
		return false
	var candidates := []
	for offset in range(8):
		var point: Vector2 = friend.position + direction.rotated(float(offset) * TAU / 8.0) * 24.0
		if not _on_exploration_road(point):
			candidates.append(point)
	var area: Rect2 = EXPLORATION_AREAS[int(state.exploration_entry)]
	var blockers := _exploration_blockers()
	var occupants := _exploration_occupants(index)
	var destination := Vector2.INF
	for point: Vector2 in candidates:
		if not ExplorationRules.local_path(point, point, area, blockers, occupants, EXPLORE_RADIUS).ok:
			continue
		var waypoint := exploration_navigation.waypoint(actor, point, area, blockers, EXPLORE_RADIUS)
		if waypoint.is_finite() and ExplorationRules.local_path(actor.position, waypoint, area,
				blockers, occupants, EXPLORE_RADIUS).ok:
			destination = point
			break
	if not destination.is_finite():
		return false
	state.exploration_approach_peer = String(peer.id)
	state.exploration_approach_until = game_seconds + 12.0
	state.exploration_target = destination
	state.phase = "explore_move"
	peer.exploration_approach_owner = String(state.id)
	actor.play_action("walk", destination - actor.position)
	friend.play_action("explore_look", actor.position - friend.position)
	return true


func _cancel_exploration_approach(index: int) -> void:
	var state: Dictionary = resident_states[index]
	var owner_id := String(state.get("exploration_approach_owner", state.id))
	var peer_id := String(state.get("exploration_approach_peer", state.id))
	if not state.has("exploration_approach_owner") and not state.has("exploration_approach_peer"):
		return
	for participant in range(resident_states.size()):
		var candidate: Dictionary = resident_states[participant]
		if candidate.id != owner_id and candidate.id != peer_id:
			continue
		candidate.erase("exploration_approach_peer")
		candidate.erase("exploration_approach_owner")
		candidate.erase("exploration_approach_until")
		if candidate.phase in ["explore_move", "explore_pause"]:
			candidate.phase = "explore_pause"
			candidate.remaining = 0.25
		resident_nodes[participant].play_action("look", Vector2.DOWN)


# Returns true while waiting for a peer or after completing/cancelling approach.
# Movement itself remains the ordinary safe explore_move path and target reservation.
func _tick_exploration_approach(index: int) -> bool:
	var state: Dictionary = resident_states[index]
	if not state.has("exploration_approach_peer") and not state.has("exploration_approach_owner"):
		return false
	var owner := index
	if state.has("exploration_approach_owner"):
		owner = -1
		for candidate in range(resident_states.size()):
			if resident_states[candidate].id == state.exploration_approach_owner:
				owner = candidate
				break
	var peer := -1
	if owner >= 0:
		for candidate in range(resident_states.size()):
			if resident_states[candidate].id == resident_states[owner].get("exploration_approach_peer", ""):
				peer = candidate
				break
	if owner < 0 or peer < 0:
		_cancel_exploration_approach(index)
		return true
	var source: Dictionary = resident_states[owner]
	var friend: Dictionary = resident_states[peer]
	var raining: bool = _environment_state().raining
	var valid: bool = source.phase == "explore_move" and friend.phase == "explore_pause" \
		and friend.get("exploration_approach_owner", "") == source.id \
		and source.get("exploration_entry", -1) == friend.get("exploration_entry", -2) \
		and game_seconds < float(source.exploration_approach_until) \
		and _exploration_exit_reason(source, raining).is_empty() \
		and _exploration_exit_reason(friend, raining).is_empty() \
		and ExplorationChoice.encounter_can_continue(_exploration_observation(owner, true), _exploration_observation(peer, true))
	if not valid:
		_cancel_exploration_approach(index)
		return true
	if index != owner:
		return true
	var actor: Node2D = resident_nodes[owner]
	if actor.position.distance_to(source.exploration_target) <= 1.0:
		var separation := actor.position.distance_to(resident_nodes[peer].position)
		_cancel_exploration_approach(owner)
		if separation > EXPLORE_RADIUS * 2.0 and separation <= 26.0:
			_start_exploration_greeting(owner, peer)
		return true
	return false


func _exploration_observation(index: int, available: bool) -> Dictionary:
	var actor: Node2D = resident_nodes[index]
	return {"id": String(resident_states[index].id), "position": actor.position,
		"visible": actor.visible, "available": available, "ai_busy": live_requests.has(index)}


func _start_exploration_greeting(index: int, other: int) -> void:
	for participant in [index, other]:
		var peer: int = other if participant == index else index
		var state: Dictionary = resident_states[participant]
		var peer_id := String(resident_states[peer].id)
		var recent: Dictionary = state.get("encounter_times", {})
		recent[peer_id] = game_seconds
		state.encounter_times = recent
		state.exploration_peer = peer_id
		state.phase = "explore_greeting"
		state.remaining = ExplorationChoice.ENCOUNTER_SECONDS
		var actor: Node2D = resident_nodes[participant]
		actor.play_action("explore_look", resident_nodes[peer].position - actor.position)
		actor.show_cue("서로 인사해요", ExplorationChoice.ENCOUNTER_SECONDS)


func _end_exploration_greeting(index: int) -> void:
	_cancel_exploration_approach(index)
	var state: Dictionary = resident_states[index]
	if not state.has("exploration_peer"):
		return
	var peer_id := String(state.exploration_peer)
	for participant in range(resident_states.size()):
		var other: Dictionary = resident_states[participant]
		if participant != index and (other.id != peer_id or other.get("exploration_peer") != state.id):
			continue
		other.erase("exploration_peer")
		other.phase = "explore_pause"
		other.remaining = 0.25
		resident_nodes[participant].show_cue("", 0.0)


func _rain_destination(index: int) -> String:
	if restoration_stage < content.restoration.stage_costs.size() or pair_session.get("action") == "shared_shade":
		return "home"
	var shelter_id := _choose_goal_id(index, "rain_shelter", true)
	if shelter_id < 0:
		return "home"
	var origin: Vector2 = resident_nodes[index].position
	var start := path_graph.get_closest_point(origin)
	var shelter_route := path_graph.get_point_path(start, shelter_id)
	var home_route := path_graph.get_point_path(start, int(content.residents[index].home_node))
	if shelter_route.is_empty():
		return "home"
	if home_route.is_empty() or _route_length(origin, shelter_route) <= _route_length(origin, home_route):
		return "rain_shelter"
	return "home"


func _leave_forest_visit(index: int) -> bool:
	var environment: Dictionary = _environment_state()
	var reason := _exploration_exit_reason(resident_states[index], environment.raining)
	if reason.is_empty() and environment.period != "night":
		return false
	# Finish no observation when rain, urgent needs or night interrupt the visit.
	_schedule_next_action(index, "home" if reason.is_empty() else _urgent_destination(index))
	return true


func _exploration_exit_reason(state: Dictionary, raining: bool) -> String:
	if IdleResidentRules.need_bonus("eat", state, game_seconds) >= 2.0:
		return "meal"
	if raining:
		return "rain"
	if IdleResidentRules.need_bonus("rest", state, game_seconds) >= 2.0:
		return "rest"
	return ""


# A resident notices only places within sight. The ordinary activity owns its
# reservation, duration and outcome, so noticing weeds never credits materials.
func _observe_field_opportunity(index: int) -> String:
	var origin: Vector2 = resident_nodes[index].position
	var state: Dictionary = resident_states[index]
	var stock_target := int(content.garden.shared_meal_cost)
	if restoration_stage < content.restoration.stage_costs.size():
		stock_target = maxi(stock_target, int(content.restoration.stage_costs[restoration_stage]))
	var best := ""
	var best_score := 0.0
	for action: String in ["work", "eat", "rest"]:
		var motive := IdleResidentRules.need_bonus(action, state, game_seconds)
		if action == "work":
			motive = 1.0 if materials < stock_target else 0.0
		if motive < 0.35:
			continue
		var slot := _choose_goal_id(index, action, true)
		if slot < 0:
			continue
		var distance := origin.distance_to(path_graph.get_point_position(slot))
		var score := motive * (1.0 - distance / 160.0)
		if score > best_score:
			best_score = score
			best = action
	return best


func _urgent_destination(index: int) -> String:
	match _exploration_exit_reason(resident_states[index], _environment_state().raining):
		"meal":
			return "eat" if _choose_goal_id(index, "eat", true) >= 0 else "home"
		"rain":
			return _rain_destination(index)
		"rest":
			var origin: Vector2 = resident_nodes[index].position
			var best := "home"
			var shortest := INF
			var options: Array[String] = ["rest", "southeast_rest", "meadow_rest", "home"]
			if _environment_state().period != "night":
				options.append("river_lookout")
			for action: String in options:
				if not content.activities.has(action):
					continue
				var goal_id := _choose_goal_id(index, action, true)
				if goal_id < 0:
					continue
				var points := path_graph.get_point_path(path_graph.get_closest_point(origin), goal_id)
				if points.is_empty():
					continue
				var distance := _route_length(origin, points)
				if distance < shortest:
					best = action
					shortest = distance
			return best
	return ""


func _tick_exploration(index: int, delta: float) -> void:
	var state: Dictionary = resident_states[index]
	var actor: Node2D = resident_nodes[index]
	var entry: int = state.exploration_entry
	var area: Rect2 = EXPLORATION_AREAS[entry]
	var interrupt := ExplorationChoice.interruption(live_releases.has(index), live_requests.has(index),
		live_sessions.connected and not live_sessions.awaiting_snapshot,
		state.phase != "explore_exit" and not _exploration_exit_reason(state, _environment_state().raining).is_empty())
	if interrupt == ExplorationChoice.Interrupt.REACT:
		_end_exploration_greeting(index)
		_start_live_reaction(index)
		return
	if interrupt == ExplorationChoice.Interrupt.WAIT_FOR_SESSION:
		_end_exploration_greeting(index)
		if actor.current_action != "look":
			actor.play_action("look", Vector2.DOWN)
		return
	if interrupt == ExplorationChoice.Interrupt.EXIT:
		_end_exploration_greeting(index)
		state.phase = "explore_exit"
	if _tick_exploration_approach(index):
		return
	if state.phase == "explore_greeting":
		state.remaining -= delta
		var peer := {}
		for other in range(resident_states.size()):
			var candidate: Dictionary = resident_states[other]
			if candidate.id == state.exploration_peer:
				peer = _exploration_observation(other, candidate.phase == "explore_greeting"
					and candidate.get("exploration_peer") == state.id and candidate.exploration_entry == entry)
				break
		if state.remaining <= 0.0 or not ExplorationChoice.encounter_can_continue(_exploration_observation(index, true), peer):
			_end_exploration_greeting(index)
		return
	if state.phase == "explore_pause":
		state.remaining -= delta
		if state.remaining <= 0.0:
			_choose_exploration(index)
		return
	if state.phase == "explore_move":
		_observe_while_walking(index)
	var leaving: bool = state.phase == "explore_exit"
	var target: Vector2 = path_graph.get_point_position(entry) if leaving else state.exploration_target
	if actor.position.distance_to(target) > 1.0:
		var blockers := _exploration_blockers()
		var occupants := _exploration_occupants(index)
		var waypoint := exploration_navigation.waypoint(actor, target, area, blockers, EXPLORE_RADIUS)
		var result := {"ok": false}
		if waypoint.is_finite():
			result = ExplorationRules.local_path(actor.position, waypoint, area, blockers, occupants, EXPLORE_RADIUS)
		if not result.ok or not _resident_mob_step_clear(actor.position, waypoint):
			if not leaving:
				state.phase = "explore_pause"
				state.remaining = 1.0
			if actor.current_action != "look":
				actor.play_action("look", target - actor.position)
			return
		if actor.current_action != "walk" or state.get("exploration_waypoint") != waypoint:
			actor.play_action("walk", waypoint - actor.position)
		state.exploration_waypoint = waypoint
		var normal_speed := float(content.residents[index].speed)
		var pace := normal_speed
		if not leaving and not state.has("exploration_approach_peer"):
			# A new outing can be a leisurely stroll or a brisk walk.
			pace *= 0.76 + 0.04 * posmod(hash([state.id, state.visits, state.exploration_choices]), 7)
		actor.walk_toward_waypoint(waypoint, target, pace, normal_speed, delta)
		state.position = actor.position
		return
	if leaving:
		state.exploration_footprint_entry = entry
		state.erase("exploration_entry")
		state.erase("exploration_target")
		state.erase("exploration_waypoint")
		state.action = "rest"
		_schedule_next_action(index, _urgent_destination(index))
	else:
		_begin_exploration_pause(index)


func _choose_next_action(index: int) -> String:
	var state: Dictionary = resident_states[index]
	var environment := _environment_state()
	var origin: Vector2 = resident_nodes[index].position
	var nearby := func(action: String) -> bool:
		var goal_id := _choose_goal_id(index, action, true)
		if goal_id < 0:
			return false
		var route := path_graph.get_point_path(path_graph.get_closest_point(origin), goal_id)
		var max_distance := 640.0 if action == "cushion" else 900.0
		return not route.is_empty() and _route_length(origin, route) <= max_distance
	if bool(garden_state.meal_prepared) and not bool(garden_state.meal_served) \
			and pair_action.is_empty() and pair_session.is_empty():
		if _request_pair(index, "shared_meal"):
			return "shared_meal"
	var priority: String = IdleResidentRules.priority_action(state, content.props, placed_props, cushion_owner,
		index, game_seconds, last_friend_time, pair_action, content.settings)
	if not priority.is_empty():
		if priority == "cushion":
			if nearby.call(priority):
				cushion_owner = index
				return priority
		elif content.activities[priority].get("paired", false):
			if _request_pair(index, priority):
				return priority
		else:
			return priority
	if restoration_stage >= content.restoration.stage_costs.size() and not state.used_props.has("shared_shade") \
			and pair_action.is_empty():
		if _request_pair(index, "shared_shade"):
			return "shared_shade"
	var garden_stage := IdleGardenRules.next_stage(garden_state, content.garden)
	if garden_stage in [1, 2] and index == (garden_stage + int(garden_state.cycle) - 2) % resident_states.size() \
			and int(garden_state.noticed_stage) < garden_stage:
		return "garden_tend"
	if garden_stage == content.garden.stage_seconds.size() - 1 and not bool(garden_state.observed_scene) \
			and pair_action.is_empty():
		if _request_pair(index, "garden_%s" % garden_state.variant):
			return "garden_%s" % garden_state.variant
	var armor_request: Dictionary = armor_requests.current(String(state.id))
	if not armor_request.is_empty() and _choose_goal_id(index, String(armor_request.action), true) >= 0:
		return String(armor_request.action)
	var place_request: String = place_visit_requests.get(String(state.id), "")
	if not place_request.is_empty() and not live_requests.has(index) and not live_releases.has(index) \
			and pair_session.is_empty() and _exploration_exit_reason(state, _environment_state().raining).is_empty() \
			and _choose_goal_id(index, place_request, true) >= 0:
		place_visit_requests.erase(String(state.id))
		return place_request
	if pochette_visit_requests.has(index) and _choose_goal_id(index, "pochette_visit", true) >= 0:
		pochette_visit_requests.erase(index)
		return "pochette_visit"
	var exit_reason := _exploration_exit_reason(state, environment.raining)
	var outings: Array = content.residents[index].get("preferred_outings", [])
	if exit_reason == "rest" or (exit_reason == "meal" and _choose_goal_id(index, "eat", true) >= 0):
		return _urgent_destination(index)
	var market_cadence := 4 if "pochette_visit" in outings else 5
	if armor_request.is_empty() and int(state.visits) > 0 and int(state.visits) % market_cadence == index % market_cadence \
			and not state.recent.has("pochette_visit") and exit_reason.is_empty() \
			and pair_session.is_empty() and nearby.call("pochette_visit"):
		return "pochette_visit"
	# Shisa may help the shop on a quiet visit; this is not a customer's meal.
	if state.id == "shisa" and int(state.visits) > 0 and not state.recent.has("ramen_help") \
			and exit_reason.is_empty() and nearby.call("ramen_help"):
		if request_armor_visit(index, "ramen_help", false):
			return "ramen_help"
	if not live_requests.has(index) and not live_releases.has(index) and pair_session.is_empty() \
			and exit_reason.is_empty():
		for place_action: String in CANON_ACTIVITIES:
			var place: Dictionary = canon_places.place(place_action)
			var preferred: bool = place_action in outings or place.get("preferred_residents", []).has(String(state.id))
			var cadence := 4 if preferred else 7
			if int(state.visits) > 0 and (int(state.visits) + index + CANON_ACTIVITIES.find(place_action)) % cadence == 0 \
					and not state.recent.has(place_action) and _can_visit_place(index, place_action) \
					and nearby.call(place_action):
				return place_action
	var candidates: Array[String] = ["work", "rest", "eat", "home"]
	if exit_reason.is_empty():
		candidates.append("explore_walk")
		if not live_requests.has(index) and not live_releases.has(index) \
				and (pair_session.is_empty() or not pair_session.indices.has(index)) and _can_field_roam(index):
			candidates.append("field_roam")
		var work_due := game_seconds - float(state.last_work_time) >= float(content.settings.work_cooldown)
		if armor_request.is_empty() and work_due and materials >= 2 and int(state.visits) >= 2 \
				and environment.period in ["morning", "day"]:
			var field_job := String(content.residents[index].get("field_job", ""))
			if field_job == "labor_stickers" or (map_mode == "full" and field_job in ["labor_collect", "labor_scout"]):
				candidates.append(field_job)
		if environment.period != "night":
			if map_mode in ["east", "full"]:
				candidates.append("east_walk")
			if map_mode == "full":
				candidates.append("event_walk")
				for activity: String in OUTER_ACTIVITIES:
					if content.activities.has(activity):
						candidates.append(activity)
	if game_seconds - last_friend_time >= float(content.settings.friend_cooldown):
		candidates.append("friend")
	for prop_id in prop_definitions:
		if placed_props.has(prop_id) and (prop_id != "cushion" or cushion_owner < 0 or cushion_owner == index) \
				and not pair_cooldowns.has(prop_id):
			candidates.append(prop_id)
	if restoration_stage >= content.restoration.stage_costs.size() and not pair_cooldowns.has("shared_shade"):
		candidates.append("shared_shade")
	if garden_stage == content.garden.stage_seconds.size() - 1 and not bool(garden_state.observed_scene):
		candidates.append("garden_%s" % garden_state.variant)
	if bool(garden_state.meal_prepared) and not bool(garden_state.meal_served):
		candidates.append("shared_meal")
	for candidate in candidates.duplicate():
		if candidate == "field_roam":
			continue
		if not content.activities[candidate].get("paired", false) and _choose_goal_id(index, candidate, true) < 0:
			candidates.erase(candidate)
	var route_reversals := {}
	var route_lengths := {}
	var destination_pressure := {}
	var previous_route: PackedVector2Array = state.route
	var walking_context := _walking_context(index)
	for candidate in candidates:
		if candidate == "field_roam":
			# Local free life has no graph destination, reservation or road cost.
			route_reversals[candidate] = 0
			route_lengths[candidate] = 0.0
			continue
		var goal_id := _choose_goal_id(index, candidate)
		if candidate not in ["home", "work"] and not content.activities[candidate].get("paired", false):
			destination_pressure[candidate] = _outdoor_destination_pressure(index, path_graph.get_point_position(goal_id))
		var proposed: PackedVector2Array = IdleRouteGraph.route(path_graph, resident_nodes[index].position, goal_id, -1)
		proposed = _walking_route(index, proposed, walking_context)
		var previous_index := previous_route.size() - 2
		var reversed := 0
		for point in proposed:
			if previous_index < 0 or point.distance_to(previous_route[previous_index]) > 1.0:
				break
			reversed += 1
			previous_index -= 1
		route_reversals[candidate] = reversed
		route_lengths[candidate] = _route_length(resident_nodes[index].position, proposed)
	var stocked_work_penalty := float(content.settings.stocked_work_penalty) if restoration_stage >= content.restoration.stage_costs.size() \
		and materials >= int(content.garden.shared_meal_cost) else 0.0
	var environment_weights := IdleEnvironment.weights({"rest": 1.0, "eat": 1.0, "home": 1.0,
		"shared_shade": 1.0, "east_walk": 1.0, "event_walk": 1.0,
		"river_lookout": 1.0, "southeast_rest": 1.0, "meadow_rest": 1.0, "explore_walk": 1.0, "forest_observe": 1.0}, environment)
	var best: String = IdleResidentRules.choose_action(state, content.residents[index], candidates,
		materials, game_seconds, float(content.settings.work_cooldown), route_reversals, route_lengths, stocked_work_penalty,
		environment_weights, environment, destination_pressure)
	while content.activities.get(best, {}).get("paired", false):
		if _request_pair(index, best):
			return best
		candidates.erase(best)
		best = IdleResidentRules.choose_action(state, content.residents[index], candidates,
			materials, game_seconds, float(content.settings.work_cooldown), route_reversals, route_lengths, stocked_work_penalty,
			environment_weights, environment, destination_pressure)
	if best == "cushion":
		cushion_owner = index
	return best


func _outdoor_destination_pressure(index: int, point: Vector2) -> float:
	var neighbors := 0
	var visits: Dictionary = venue_visits.snapshot()
	for other in resident_states.size():
		if other == index:
			continue
		var state: Dictionary = resident_states[other]
		var visit: Dictionary = visits.get(state.id, {})
		var indoors: bool = visit.get("phase", "") == "staying" and visit.get("venue_id", "") in ["home", "ramen"]
		var already_near: bool = not indoors and resident_nodes[other].position.distance_to(point) < 144.0
		var approaching: bool = state.phase in ["travel", "live_travel", "pair_travel"] \
			and state.get("goal", Vector2.INF).distance_to(point) < 144.0
		if already_near or approaching:
			neighbors += 1
	if temporary_role_view != null:
		for item: Dictionary in temporary_role_view.actors.values():
			var destination := int(item.destination)
			var near: bool = CharacterEngine.foot_position(item.actor).distance_to(point) < 144.0
			var approaching: bool = item.phase == "arriving" and path_graph.has_point(destination) \
				and path_graph.get_point_position(destination).distance_to(point) < 144.0
			if near or approaching:
				neighbors += 1
	# One neighbor is a social opportunity. Several others make quiet outings more appealing.
	return minf(2.1, maxf(0.0, float(neighbors - 1)) * 0.7)


func _request_pair(index: int, action: String) -> bool:
	if live_requests.has(index) or live_releases.has(index) or not pair_session.is_empty() or not pair_action.is_empty() or pair_cooldowns.has(action):
		return false
	if world_events != null and not world_events.snapshot().is_empty():
		return false
	if action == "shared_shade":
		for resident in resident_states:
			if resident.action == "rain_shelter" and resident.phase in ["travel", "act", "dwell"]:
				return false
	if not armor_requests.current(resident_states[index].id).is_empty() or resident_states[index].has("armor_request_id"):
		return false
	if not resident_nodes[index].visible or character_engine.owner(self, index) in [CharacterEngine.Owner.LIFE_EVENT, CharacterEngine.Owner.WORLD_EVENT, CharacterEngine.Owner.LIVE_SESSION]:
		return false
	var environment := _environment_state()
	if action == "friend" and (environment.period == "night" or not _exploration_exit_reason(resident_states[index], environment.raining).is_empty()):
		return false
	var unavailable := live_requests.keys() + live_releases.keys()
	for other in resident_states.size():
		if not resident_nodes[other].visible or not armor_requests.current(resident_states[other].id).is_empty() \
				or character_engine.owner(self, other) != CharacterEngine.Owner.ROUTINE \
				or (action == "friend" and not _exploration_exit_reason(resident_states[other], environment.raining).is_empty()):
			unavailable.append(other)
	var activity := "visit" if action == "friend" else ""
	var partner_index: int = IdleResidentRules.available_partner_index(resident_states, index, content.activities, unavailable, activity)
	if partner_index < 0:
		return false
	var partner: Dictionary = resident_states[partner_index]
	pair_session = {"action": action, "indices": [index, partner_index], "ready": {index: true, partner_index: partner.phase == "dwell"},
		"phase": "invited", "invited_at": game_seconds, "last_progress_at": game_seconds,
		"arrived_at": {}, "departed_at": {}, "speeds": {}}
	pair_metrics.invited = int(pair_metrics.invited) + 1
	return true


func _mark_pair_ready(index: int) -> void:
	if pair_session.is_empty() or not pair_session.indices.has(index):
		return
	var ready: Dictionary = pair_session.ready
	ready[index] = true
	pair_session.ready = ready
	pair_session.last_progress_at = game_seconds


func _choose_goal_id(index: int, action: String, require_free: bool = false) -> int:
	if action == "home":
		return int(content.residents[index].home_node)
	if require_free and action in ["eat", "pochette_visit", "ramen_help"]:
		var place_id: String = {"eat": "ramen_main", "pochette_visit": "pochette_main", "ramen_help": "ramen_helper"}[action]
		for visit: Dictionary in venue_visits.snapshot().values():
			if visit.place_id == place_id and visit.resident_id != resident_states[index].id:
				return -1
	var slots: Array = content.activities[action].approaches
	if content.activities[action].get("paired", false):
		var pair_order: int = pair_session.get("indices", []).find(index)
		return int(slots[(pair_order if pair_order >= 0 else index) % slots.size()])
	var temporary: Array = temporary_role_view.reserved_destination_ids() if temporary_role_view != null else []
	var state: Dictionary = resident_states[index]
	var recent: Array = state.recent_goal_ids
	var start: int = (int(state.visits) + index) % slots.size()
	var urgent_rest := action == "rest" and IdleResidentRules.need_bonus("rest", state, game_seconds) >= 2.0
	if urgent_rest or action in ["event_walk", "explore_walk"]:
		var origin: Vector2 = resident_nodes[index].position
		var start_node := path_graph.get_closest_point(origin)
		var walking_costs := {}
		for slot_id in slots:
			var route := path_graph.get_point_path(start_node, int(slot_id))
			var pressure := 0.0 if urgent_rest else _outdoor_destination_pressure(index, path_graph.get_point_position(int(slot_id)))
			walking_costs[int(slot_id)] = _route_length(origin, route) + pressure * 180.0 if not route.is_empty() else INF
		slots = slots.duplicate()
		slots.sort_custom(func(left: int, right: int) -> bool:
			return walking_costs[left] < walking_costs[right])
		start = 0
	for prefer_fresh in [true, false]:
		for offset in range(slots.size()):
			var slot_id: int = int(slots[(start + offset) % slots.size()])
			if slot_id in temporary or not path_graph.has_point(slot_id) or (prefer_fresh and not urgent_rest and recent.has(slot_id)):
				continue
			var occupied := false
			var exploring_count := 0
			for other_index in range(resident_states.size()):
				if other_index == index:
					continue
				var other: Dictionary = resident_states[other_index]
				if int(other.get("goal_id", -1)) == slot_id:
					if action == "explore_walk" and other.get("exploration_entry") == slot_id 							and other.phase in ["explore_move", "explore_pause"] 							and resident_nodes[other_index].position.distance_to(path_graph.get_point_position(slot_id)) > EXPLORE_RADIUS * 4.0:
						exploring_count += 1
						if exploring_count < 2:
							continue
					occupied = true
					break
				if action == "work" and other.phase == "travel":
					var other_route: PackedVector2Array = other.route
					for route_index in range(int(other.route_index), other_route.size()):
						if other_route[route_index] == path_graph.get_point_position(slot_id):
							occupied = true
							break
					if occupied:
						break
			if not occupied:
				return slot_id
	if require_free:
		return -1
	return int(slots[start])


func _action_facing(position: Vector2, action: String) -> Vector2:
	if action in ["home", "rest", "cushion"]:
		return Vector2.DOWN
	if action == "forest_observe":
		# The grove is north of this clearing; do not face a subpixel arrival residual.
		return Vector2.UP
	if action == "shared_shade":
		return Vector2.RIGHT if position.x < _point(content.activities.shared_shade.goal).x else Vector2.LEFT
	return _point(content.activities[action].goal) - position


func _tick_pair_session(delta: float) -> void:
	if pair_session.is_empty():
		return
	var action: String = pair_session.action
	if (action == "shared_shade" and restoration_stage < content.restoration.stage_costs.size()) \
			or (action == "shared_meal" and not bool(garden_state.meal_prepared)) \
			or (action.begins_with("garden_") and (IdleGardenRules.next_stage(garden_state, content.garden) \
				< content.garden.stage_seconds.size() - 1 or action != "garden_%s" % garden_state.variant)) \
			or (prop_definitions.has(action) and not placed_props.has(action)):
		_cancel_pair()
		return
	var indices: Array = pair_session.indices
	if pair_session.phase == "invited":
		if game_seconds - float(pair_session.invited_at) > 45.0:
			_cancel_pair()
		elif pair_session.ready[indices[0]] and pair_session.ready[indices[1]]:
			_begin_pair_gather()
		return
	if pair_session.phase in ["gather", "travel"]:
		var moved := false
		var move_order: Array = indices
		if pair_session.phase == "travel":
			var leader: int = int(pair_session.leader_index)
			move_order = [leader, int(indices[0]) if int(indices[1]) == leader else int(indices[1])]
		for index in move_order:
			var old_position: Vector2 = resident_nodes[int(index)].position
			var old_state: Dictionary = resident_states[int(index)].duplicate(true)
			var was_departed: bool = pair_session.departed_at.has(index)
			var actor_moved := _advance_pair_actor(int(index), delta)
			if pair_session.phase == "travel" and old_state.phase == "pair_travel" and int(index) != int(pair_session.leader_index) \
					and resident_states[int(pair_session.leader_index)].phase != "pair_arrived" \
					and resident_nodes[int(index)].position.distance_to(resident_nodes[int(pair_session.leader_index)].position) < PAIR_FOLLOW_DISTANCE \
					and resident_nodes[int(index)].position.distance_to(resident_nodes[int(pair_session.leader_index)].position) \
						< old_position.distance_to(resident_nodes[int(pair_session.leader_index)].position):
				resident_nodes[int(index)].position = old_position
				resident_states[int(index)] = old_state
				var arrived: Dictionary = pair_session.arrived_at
				arrived.erase(index)
				pair_session.arrived_at = arrived
				var departed: Dictionary = pair_session.departed_at
				if not was_departed:
					departed.erase(index)
					pair_session.departed_at = departed
				resident_nodes[int(index)].play_action("walk", old_state.route[int(old_state.route_index)] - old_position)
				if game_seconds >= float(old_state.get("pair_detour_at", 0.0)):
					old_state.pair_detour_at = game_seconds + 1.0
					var cursor := int(old_state.route_index)
					var detour := _pair_detour(index, old_state.route[cursor], int(pair_session.leader_index))
					if not detour.is_empty():
						_install_pair_detour(old_state, detour)
				actor_moved = false
			moved = actor_moved or moved
		if moved:
			pair_session.last_progress_at = game_seconds
		if pair_session.phase == "travel":
			var gap: float = resident_nodes[int(indices[0])].position.distance_to(resident_nodes[int(indices[1])].position)
			if gap > 240.0:
				if not pair_session.has("separation_since"):
					pair_session.separation_since = game_seconds
				elif game_seconds - float(pair_session.separation_since) > 3.0:
					_cancel_pair()
					return
			else:
				pair_session.erase("separation_since")
		if game_seconds - float(pair_session.last_progress_at) > 45.0:
			_cancel_pair()
			return
		var arrived: Dictionary = pair_session.arrived_at
		if arrived.size() == 1 and game_seconds - float(arrived.values()[0]) >= 3.0:
			_cancel_pair()
			return
		if arrived.size() == indices.size():
			var wait_seconds := absf(float(arrived[indices[0]]) - float(arrived[indices[1]]))
			pair_metrics.max_arrival_wait_seconds = maxf(float(pair_metrics.max_arrival_wait_seconds), wait_seconds)
			if wait_seconds > 20.0:
				pair_metrics.wait_over_20_seconds = int(pair_metrics.wait_over_20_seconds) + 1
			if pair_session.phase == "gather":
				if resident_nodes[int(indices[0])].position.distance_to(resident_nodes[int(indices[1])].position) > 115.0:
					_cancel_pair()
				else:
					_begin_pair_travel()
			else:
				_start_pair(int(indices[0]), int(indices[1]))
		return
	if pair_session.phase == "act":
		for index in indices:
			var state: Dictionary = resident_states[int(index)]
			if state.phase != "pair_act":
				continue
			state.remaining = float(state.remaining) - delta
			resident_states[int(index)] = state
			if state.remaining <= 0.0:
				state.phase = "pair_done"
				resident_states[int(index)] = state
				_finish_action(int(index))
		if pair_action.is_empty():
			pair_metrics.completed = int(pair_metrics.completed) + 1
			var first: int = int(indices[0])
			var second: int = int(indices[1])
			resident_states[first].last_companion = resident_states[second].id
			resident_states[second].last_companion = resident_states[first].id
			pair_session = {}
			for index in indices:
				_schedule_next_action(int(index))


func _begin_pair_gather() -> void:
	var indices: Array = pair_session.indices
	if pair_session.action == "shared_meal":
		var approaches: Array = content.activities.garden_flower.approaches
		var garden_center := _point(content.garden.point)
		var targets := {}
		for order in range(indices.size()):
			var index: int = int(indices[order])
			targets[index] = {"node": int(approaches[order % approaches.size()]),
				"point": garden_center + Vector2(-40 if order == 0 else 40, 30)}
		_begin_pair_routes("gather", targets)
		return
	var first_id: int = path_graph.get_closest_point(resident_nodes[int(indices[0])].position)
	var second_id: int = path_graph.get_closest_point(resident_nodes[int(indices[1])].position)
	var between: PackedInt64Array = path_graph.get_id_path(first_id, second_id)
	if between.size() < 3:
		_begin_pair_travel()
		return
	var middle := int(between.size() / 2)
	var center: Vector2 = path_graph.get_point_position(int(between[middle]))
	var before_id: int = int(between[middle - 1])
	var after_id: int = int(between[middle + 1])
	var before: Vector2 = path_graph.get_point_position(before_id)
	var after: Vector2 = path_graph.get_point_position(after_id)
	var first_meet := center.move_toward(before, minf(55.0, center.distance_to(before) * 0.9))
	var second_meet := center.move_toward(after, minf(55.0, center.distance_to(after) * 0.9))
	if first_meet.distance_to(second_meet) < 85.0:
		var before_index := middle - 1
		while before_index > 0 and path_graph.get_point_position(int(between[before_index])).distance_to(second_meet) < 85.0:
			before_index -= 1
		before_id = int(between[before_index])
		first_meet = path_graph.get_point_position(before_id)
		var after_index := middle + 1
		while first_meet.distance_to(second_meet) < 85.0 and after_index < between.size() - 1:
			after_index += 1
			after_id = int(between[after_index])
			second_meet = path_graph.get_point_position(after_id)
		# Widely spaced graph points may overshoot the meeting distance.
		# Keep the approach point on its own edge toward the center.
		if first_meet.distance_to(second_meet) > 110.0:
			var toward := path_graph.get_point_position(int(between[before_index + 1]))
			if toward.distance_to(second_meet) <= 110.0:
				var hit := Geometry2D.segment_intersects_circle(first_meet, toward, second_meet, 110.0)
				if hit >= 0.0:
					first_meet = first_meet.lerp(toward, hit)
	_begin_pair_routes("gather", {indices[0]: {"node": before_id, "point": first_meet},
		indices[1]: {"node": after_id, "point": second_meet}})


func _begin_pair_travel() -> void:
	var indices: Array = pair_session.indices
	var goal: Vector2 = _point(content.activities[String(pair_session.action)].goal)
	pair_session.leader_index = int(indices[0]) if resident_nodes[int(indices[0])].position.distance_to(goal) <= resident_nodes[int(indices[1])].position.distance_to(goal) else int(indices[1])
	_begin_pair_routes("travel", {indices[0]: {"node": _choose_goal_id(int(indices[0]), String(pair_session.action))},
		indices[1]: {"node": _choose_goal_id(int(indices[1]), String(pair_session.action))}})
	if not pair_session.is_empty():
		pair_metrics.started = int(pair_metrics.started) + 1


func _begin_pair_routes(phase: String, targets: Dictionary) -> void:
	var routes := {}
	var shortcuts_by_resident := {}
	var travel_seconds := 0.0
	for index in pair_session.indices:
		var target: Dictionary = targets[index]
		if path_graph.get_id_path(path_graph.get_closest_point(resident_nodes[int(index)].position), int(target.node)).is_empty():
			_cancel_pair()
			return
		var route: PackedVector2Array = IdleRouteGraph.route(path_graph, resident_nodes[int(index)].position, int(target.node), -1)
		if target.has("point") and route[route.size() - 1].distance_to(target.point) > 1.0:
			route.append(target.point)
		if route.is_empty():
			_cancel_pair()
			return
		var shortcuts := []
		# Keep the shade pair on the shared approach so a new open corner does not
		# speed up the leader before the follower has cleared the same junction.
		if map_mode != "full" or phase != "travel" or pair_session.action != "shared_shade":
			route = _walking_route(int(index), route, {}, shortcuts)
		shortcuts_by_resident[index] = shortcuts
		routes[index] = route
		travel_seconds = maxf(travel_seconds, _route_length(resident_nodes[int(index)].position, route) / float(content.residents[int(index)].speed))
	var speeds := {}
	for index in pair_session.indices:
		var state: Dictionary = resident_states[int(index)]
		state.action = String(pair_session.action)
		state.phase = "pair_" + phase
		state.goal_id = int(targets[index].node)
		state.goal = targets[index].get("point", path_graph.get_point_position(int(state.goal_id)))
		state.route = routes[index]
		state.land_shortcuts = shortcuts_by_resident[index]
		state.route_index = 0
		resident_states[int(index)] = state
		var length := _route_length(resident_nodes[int(index)].position, routes[index])
		speeds[index] = maxf(1.0, length / maxf(0.25, travel_seconds))
		resident_nodes[int(index)].play_action("walk", routes[index][0] - resident_nodes[int(index)].position)
	pair_session.phase = phase
	pair_session.speeds = speeds
	pair_session.arrived_at = {}
	pair_session.departed_at = {}
	pair_session.last_progress_at = game_seconds


func _route_length(from: Vector2, route: PackedVector2Array) -> float:
	var length := 0.0
	for point in route:
		length += from.distance_to(point)
		from = point
	return length


# Both participants keep their authored bay. Route a blocked step around the
# actual neighboring feet, with the same land and object checks as a solo walk.
func _pair_detour(index: int, target: Vector2, leader: int = -1) -> PackedVector2Array:
	var actor: Node2D = resident_nodes[index]
	var foot := CharacterEngine.foot_position(actor)
	var lane := foot - actor.position
	var walkers: Array = resident_nodes + neighborhood_passers + temporary_role_view.walking_actors()
	var occupants := []
	for other: Node2D in walkers:
		if other != actor and other.visible:
			var radius := PAIR_FOLLOW_DISTANCE if leader >= 0 and other == resident_nodes[leader] else EXPLORE_RADIUS * 2.0
			occupants.append({"position": CharacterEngine.foot_position(other), "radius": radius})
	var direct_clear := func(a: Vector2, b: Vector2) -> bool:
		if leader >= 0 and not CharacterEngine.clears_foot(a, b, CharacterEngine.foot_position(resident_nodes[leader]), PAIR_FOLLOW_DISTANCE):
			return false
		return CharacterEngine.step_clear(a, b, walkers, actor, EXPLORE_RADIUS * 2.0) and _resident_mob_step_clear(a, b)
	var detour := IdleEventTrafficRoutes.plan(foot, PackedVector2Array([target + lane]), occupants,
		direct_clear, _allows_temporary_detour)
	if detour.size() <= 1:
		return PackedVector2Array()
	for i in detour.size():
		detour[i] -= lane
	return detour


func _install_pair_detour(state: Dictionary, detour: PackedVector2Array) -> void:
	var cursor := int(state.route_index)
	# The new off-road legs and the untouched tail keep per-leg traffic checks.
	var shortcuts := range(detour.size())
	for original: int in state.land_shortcuts:
		if original > cursor:
			shortcuts.append(original - cursor + detour.size() - 1)
	state.land_shortcuts = shortcuts
	state.route = detour + state.route.slice(cursor + 1)
	state.route_index = 0


func _advance_pair_actor(index: int, delta: float) -> bool:
	var state: Dictionary = resident_states[index]
	if state.phase == "pair_arrived":
		return false
	var actor: Node2D = resident_nodes[index]
	var route: PackedVector2Array = state.route
	var remaining_distance: float = float(pair_session.speeds[index]) * delta
	var moved := false
	while remaining_distance > 0.0 and int(state.route_index) < route.size():
		var target: Vector2 = route[int(state.route_index)]
		var before: Vector2 = actor.position
		var step := actor.position.move_toward(target, remaining_distance)
		if game_seconds >= float(state.get("pair_detour_at", 0.0)) and _land_step_blocker(
				index, CharacterEngine.foot_position(actor), step + actor.walking_lane_offset) >= 0:
			state.pair_detour_at = game_seconds + 1.0
			var detour := _pair_detour(index, target)
			if not detour.is_empty():
				_install_pair_detour(state, detour)
				state.position = actor.position
				return moved
		if _yield_to_land_traffic(index, target, step, actor.walking_lane_offset,
				minf(delta, remaining_distance / float(content.residents[index].speed))):
			return moved or before != actor.position
		if actor.current_action != "walk":
			actor.play_action("walk", target - actor.position)
		var distance: float = actor.position.distance_to(target)
		if distance <= remaining_distance:
			actor.position = target
			remaining_distance -= distance
			state.route_index = int(state.route_index) + 1
			if int(state.route_index) < route.size():
				actor.play_action("walk", route[int(state.route_index)] - actor.position)
		else:
			actor.position = actor.position.move_toward(target, remaining_distance)
			remaining_distance = 0.0
		moved = moved or distance > 0.0
	state.position = actor.position
	if int(state.route_index) >= route.size():
		state.phase = "pair_arrived"
		var arrived: Dictionary = pair_session.arrived_at
		arrived[index] = game_seconds
		pair_session.arrived_at = arrived
		actor.play_action("rest", _action_facing(actor.position, String(state.action)))
		actor.show_cue(_arrival_cue(String(state.action)), 1.8)
	elif moved:
		var departed: Dictionary = pair_session.departed_at
		if not departed.has(index):
			departed[index] = game_seconds
			pair_session.departed_at = departed
			if departed.size() == pair_session.indices.size() and pair_session.phase == "travel":
				pair_metrics.max_departure_delta_seconds = maxf(float(pair_metrics.max_departure_delta_seconds),
					absf(float(departed[pair_session.indices[0]]) - float(departed[pair_session.indices[1]])))
	resident_states[index] = state
	return moved


func _cancel_pair() -> void:
	if pair_session.is_empty():
		return
	var indices: Array = pair_session.indices
	var was_moving: bool = pair_session.phase != "invited"
	pair_session = {}
	pair_action = ""
	pair_finished = 0
	pair_metrics.cancelled = int(pair_metrics.cancelled) + 1
	for index in indices:
		var state: Dictionary = resident_states[int(index)]
		if was_moving or state.phase == "pair_wait":
			state.phase = "recover"
			state.remaining = 2.0
			resident_nodes[int(index)].play_action("rest", Vector2.DOWN)
	queue_redraw()


func _start_pair(first_index: int, second_index: int) -> void:
	var first: Dictionary = resident_states[first_index]
	var second: Dictionary = resident_states[second_index]
	first.phase = "pair_act"
	second.phase = "pair_act"
	first.remaining = _duration(String(first.action))
	second.remaining = first.remaining
	resident_states[first_index] = first
	resident_states[second_index] = second
	pair_action = String(first.action)
	pair_finished = 0
	pair_session.phase = "act"
	queue_redraw()
	var pair_indices := [first_index, second_index]
	for side_index in range(pair_indices.size()):
		var actor: Node2D = resident_nodes[pair_indices[side_index]]
		var other: Node2D = resident_nodes[pair_indices[1 - side_index]]
		actor.set_material_carry(false)
		var actor_action := "shade" if pair_action == "shared_shade" else "eat" if pair_action == "shared_meal" else "share" if pair_action == "snack_basket" else "tidy" if pair_action == "tidy_basket" and side_index == 0 else "garden_flower" if pair_action == "garden_flower" and side_index == 0 else "work" if pair_action == "garden_berry" and side_index == 0 else "garden_receive" if pair_action == "garden_berry" else "friend"
		var facing := _point(content.garden.point) - actor.position if pair_action == "garden_flower" else other.position - actor.position
		actor.play_action(actor_action, facing)
		actor.place_pair_labels(-1 if actor.position.x < other.position.x else 1)
		var line: String = ["바람이 시원해", "응, 같이 쉬자"][side_index] if pair_action == "shared_shade" else ["친구야!", "응!"][side_index] if pair_action == "friend" else ["나눠 먹자", "고마워!"][side_index] if pair_action == "snack_basket" else ["같이 먹자", "응, 잘 먹을게!"][side_index] if pair_action == "shared_meal" else ["같이 정리하자", "좋아!"][side_index] if pair_action == "tidy_basket" else ["꽃이 피었어!", "응, 예쁘다"][side_index] if pair_action == "garden_flower" else ["열매를 딸게", "같이 나눠 먹자"][side_index]
		actor.show_cue(line, 2.5)
	if camera_controller.has_method("emphasize_social"):
		camera_controller.emphasize_social(pair_indices, 8.0)


func _finish_action(index: int) -> bool:
	var state: Dictionary = resident_states[index]
	var action: String = state.action
	var completed_armor_request := false
	if state.has("armor_request_id"):
		var completed: Dictionary = armor_requests.complete(String(state.id), action, game_seconds, String(state.armor_request_id))
		state.erase("armor_request_id")
		if not completed.is_empty():
			completed_armor_request = true
			_show_armor_result(index, completed)
			if observing_enabled and window_lifecycle.focused \
					and (DisplayServer.get_name() == "headless" or DisplayServer.window_can_draw()):
				journal.record({"event_id": completed.request_id, "source": "virtual_life", "status": "completed",
					"observed": true, "action": "armor_" + completed.staff_id, "resident_ids": [state.id],
					"at": int(Time.get_unix_time_from_system())})
	if action in ["eat", "home", "pochette_visit", "ramen_help"]:
		venue_visits.depart(String(state.id))
		venue_visits.finish(String(state.id))
		_refresh_presentation_visibility()
		_refresh_venue_panel()
	if action in ["eat", "shared_meal"]:
		state.last_meal_at = game_seconds
	if action in ["rest", "cushion", "river_lookout", "southeast_rest", "meadow_rest", "shared_shade", "rain_shelter"] or (action == "home" and int(state.visits) > 0):
		state.last_rest_at = game_seconds
	state.visits = int(state.visits) + 1
	var recent: Array = state.recent
	recent.append(action)
	if recent.size() > 2:
		recent.pop_front()
	state.recent = recent
	var recent_goal_ids: Array = state.recent_goal_ids
	recent_goal_ids.append(int(state.goal_id))
	if recent_goal_ids.size() > 2:
		recent_goal_ids.pop_front()
	state.recent_goal_ids = recent_goal_ids
	var definition: Dictionary = content.activities[action]
	var paired: bool = definition.get("paired", false)
	var completed_pair := false
	var scene_id: String = "" if paired else String(definition.get("scene_id", ""))
	var prop_id := action if prop_definitions.has(action) else ""
	materials += int(definition.get("material_reward", 0))
	if int(definition.get("material_reward", 0)) > 0:
		state.last_work_time = game_seconds
	if action == "work" and int(definition.get("material_reward", 0)) > 0:
		resident_nodes[index].set_material_carry(true)
		work_trace_until[int(state.goal_id)] = game_seconds + 12.0
		queue_redraw()
		state.work_visits = int(state.get("work_visits", 0)) + 1
	if action == pair_action:
		pair_finished += 1
		if pair_finished >= 2:
			completed_pair = true
			scene_id = String(definition.get("scene_id", ""))
			if content.settings.pair_revisit_seconds.has(action):
				pair_cooldowns[action] = float(content.settings.pair_revisit_seconds[action])
			if action == "shared_meal":
				garden_state.meal_prepared = false
				garden_state.meal_served = true
				_save_game()
			if action == "friend":
				last_friend_time = game_seconds
			for pair_index in pair_session.indices:
				var pair_state: Dictionary = state if int(pair_index) == index else resident_states[int(pair_index)]
				if prop_definitions.has(action) or action == "shared_shade":
					var pair_used: Dictionary = pair_state.used_props
					pair_used[action] = true
					pair_state.used_props = pair_used
				if int(pair_index) == index:
					state = pair_state
				else:
					resident_states[int(pair_index)] = pair_state
			pair_action = ""
			pair_finished = 0
			queue_redraw()
	if action == "cushion":
		cushion_owner = -1
	if not prop_id.is_empty() and not paired:
		var used: Dictionary = state.used_props
		used[prop_id] = true
		state.used_props = used
	activity_log.append({"resident": state.id, "action": action, "prop_id": prop_id, "scene_id": scene_id, "time": game_seconds})
	var garden_scene_completed := observing_enabled and completed_pair and IdleGardenRules.can_record_scene(garden_state, scene_id, true, content.garden)
	if garden_scene_completed:
		garden_state.observed_scene = true
	if not scene_id.is_empty() and observing_enabled:
		var first_time := not discovered_scenes.has(scene_id)
		discovered_scenes[scene_id] = int(discovered_scenes.get(scene_id, 0)) + 1
		if first_time:
			resident_nodes[index].show_cue("새 장면 발견!", 2.3)
			last_visit_report = "%s의 새 장면 · %s" % [content.residents[index].name, content.scenes[scene_id].title]
			summary_expires_at = game_seconds + 6.0
	if observing_enabled and (not paired or completed_pair) and window_lifecycle.focused \
			and (DisplayServer.get_name() == "headless" or DisplayServer.window_can_draw()):
		var resident_ids: Array[String] = []
		if completed_pair:
			for pair_index in pair_session.indices:
				resident_ids.append(String(content.residents[int(pair_index)].id))
		else:
			resident_ids.append(String(state.id))
		journal_next_id += 1
		journal.record({"event_id": "life:%d" % journal_next_id, "source": "virtual_life",
			"status": "completed", "observed": true, "action": action,
			"resident_ids": resident_ids, "scene_id": scene_id,
			"at": int(Time.get_unix_time_from_system())})
		if journal_panel.visible:
			_refresh_journal_panel()
	if garden_scene_completed:
		_save_game()
	resident_states[index] = state
	if completed_armor_request or action in CANON_ACTIVITIES:
		_save_game()
	game_changed.emit(game_snapshot())
	return completed_armor_request


func _duration(action: String) -> float:
	return float(content.activities[action].duration)


func _actor_action(action: String) -> String:
	return String(content.activities[action].actor_action)


func _arrival_cue(action: String) -> String:
	return String(content.activities[action].cue)


func _apply_camera_zoom(multiplier: float) -> void:
	if camera_controller == null:
		return
	camera_controller.framed_area = Rect2()
	camera_controller.camera.zoom = Vector2.ONE * camera_controller.full_zoom * clampf(multiplier, 1.0, 3.0)
	camera_controller._clamp_position()


func _remember_camera_zoom() -> void:
	settings.camera_zoom = clampf(camera_controller.camera.zoom.x / camera_controller.full_zoom, 1.0, 3.0)
	if is_instance_valid(settings_zoom):
		settings_zoom.set_value_no_signal(settings.camera_zoom)
	_persist_settings()


func _apply_audio_settings() -> void:
	AudioServer.set_bus_mute(0, not bool(settings.audio_enabled))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, float(settings.audio_volume))))


func _persist_settings() -> void:
	if DisplayServer.get_name() != "headless" or settings_path != IdleSettings.DEFAULT_PATH:
		IdleSettings.save_settings(settings, settings_path)


func _toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible
	if settings_panel.visible:
		settings_zoom.set_value_no_signal(float(settings.camera_zoom))
		settings_audio.set_pressed_no_signal(bool(settings.audio_enabled))
		settings_volume.set_value_no_signal(float(settings.audio_volume))
		settings_connection.set_pressed_no_signal(bool(settings.connection_status_visible))
		settings_weather.select(WEATHER_OPTIONS.find(settings.weather_mode))
		settings_panel.move_to_front()


func _environment_state() -> Dictionary:
	var clock: Dictionary = Time.get_time_dict_from_system()
	var seconds := int(clock.hour) * 3600 + int(clock.minute) * 60 + int(clock.second)
	var weather_override := OS.get_environment("CHIIKAWA_WEATHER")
	if weather_override.is_empty():
		weather_override = String(settings.get("weather_mode", "auto"))
	return IdleEnvironment.state(environment_elapsed_offset + game_seconds, Time.get_date_string_from_system(), seconds, weather_override)


func _update_environment() -> void:
	var current := _environment_state()
	environment_tint.color = current.tint
	if rain_layer.raining != bool(current.raining) or rain_layer.forced.is_empty():
		rain_layer.force("rain" if current.raining else "clear")
	environment_label.text = "%s · %s" % ["비" if current.raining else "맑음",
		{"morning": "아침", "day": "낮", "evening": "저녁", "night": "밤"}.get(current.period, "낮")]
	var night: bool = current.period == "night"
	if homes_at_night == night:
		return
	homes_at_night = night
	for index in resident_states.size():
		var state: Dictionary = resident_states[index]
		if state.action == "home" and state.phase == "act" and not live_requests.has(index):
			resident_nodes[index].play_action("sleep" if night else "home", Vector2.DOWN)
	if venue_panel.visible:
		_refresh_venue_panel()


func _open_venue_panel() -> void:
	venue_panel.show_full_room()
	venue_panel.visible = true
	venue_panel.move_to_front()
	venue_panel.update_work_badges(resident_nodes)
	_refresh_venue_panel()


func _is_labor_action(action: String) -> bool:
	return action == "work" or action in ["labor_collect", "labor_stickers", "labor_scout"]


func request_armor_visit(index: int, staff_id: String, announced: bool = true) -> bool:
	var action: String = IdleArmorRequests.REQUESTS.get(staff_id, {}).get("action", "")
	if content.activities.get(action, {}).get("full_map_only", false) and map_mode != "full":
		return false
	if save_read_only or index < 0 or index >= resident_states.size() or live_requests.has(index) or live_releases.has(index):
		return false
	var request: Dictionary = armor_requests.accept(String(resident_states[index].id), staff_id, game_seconds)
	if request.is_empty():
		return false
	if pair_session.get("phase") == "invited" and pair_session.indices.has(index):
		_cancel_pair()
	if announced:
		resident_states[index].announced_armor_request = request.request_id
	_show_armor_result(index, request)
	_save_game()
	return true


func cancel_armor_request(index: int, reason: String = "user") -> bool:
	if index < 0 or index >= resident_states.size():
		return false
	var executing := resident_states[index].has("armor_request_id")
	var result: Dictionary = armor_requests.cancel(String(resident_states[index].id), reason, game_seconds)
	resident_states[index].erase("armor_request_id")
	resident_states[index].erase("labor_counter")
	labor_queue.erase(String(resident_states[index].id))
	if result.is_empty():
		return false
	if executing and reason == "user" and resident_states[index].phase in ["travel", "labor_wait", "labor_receipt", "labor_return_wait", "act"]:
		_schedule_next_action(index, "home")
	_show_armor_result(index, result)
	_save_game()
	return true


func _show_armor_result(index: int, result: Dictionary) -> void:
	var text: String = armor_content.requests[result.staff_id].messages[result.status]
	var queued_labor: bool = result.staff_id in IdleArmorRequests.WORK_TICKETS and result.status == "accepted"
	if queued_labor:
		text = "창구 옆에서 일감 표를 고르러 가요"
	resident_nodes[index].show_cue(text, 3.0)
	var staff_id: String = armor_content.requests[result.staff_id].staff_id
	if not queued_labor:
		armor_reactions[staff_id] = {"until": game_seconds + 3.0, "status": result.status, "text": text}
	queue_redraw()
	if resident_states[index].get("announced_armor_request") == result.request_id:
		last_visit_report = "%s · %s" % [content.residents[index].name, text]
		summary_expires_at = game_seconds + 5.0
		if result.status != "accepted":
			resident_states[index].erase("announced_armor_request")
	_refresh_venue_panel()


func _selected_armor_staff() -> String:
	if venue_selector.selected == 0:
		return "ramen"
	if venue_selector.selected == content.residents.size() + 1:
		return "pochette"
	if venue_selector.selected == content.residents.size() + 2:
		return "labor"
	return ""


func _selected_canon_activity() -> String:
	var offset: int = venue_selector.selected - content.residents.size() - 3
	return String(CANON_ACTIVITIES[offset]) if offset >= 0 and offset < CANON_ACTIVITIES.size() else ""


func _can_visit_place(index: int, action: String) -> bool:
	if index < 0 or index >= resident_states.size() or action not in CANON_ACTIVITIES:
		return false
	var allowed: Array = canon_places.place(action).get("allowed_residents", [])
	return allowed.is_empty() or allowed.has(String(resident_states[index].id))


func request_place_visit(index: int, action: String) -> bool:
	if save_read_only or not _can_visit_place(index, action) or live_requests.has(index) or live_releases.has(index):
		return false
	place_visit_requests[String(resident_states[index].id)] = action
	resident_nodes[index].show_cue("하던 일을 마치고 " + String(canon_places.place(action).title) + "에 가요", 3.0)
	_refresh_venue_panel()
	return true


func _request_selected_armor(index: int) -> void:
	var place_action := _selected_canon_activity()
	if not place_action.is_empty():
		request_place_visit(index, place_action)
		return
	var staff_id := _selected_armor_staff()
	if staff_id == "labor":
		staff_id = String(labor_ticket_selector.get_selected_metadata())
	request_armor_visit(index, "ramen_help" if staff_id == "ramen" and resident_states[index].id == "shisa" else staff_id)


func request_pochette_visit(index: int) -> bool:
	if save_read_only or index < 0 or index >= resident_states.size():
		return false
	pochette_visit_requests[index] = true
	_refresh_venue_panel()
	return true


func _refresh_venue_panel() -> void:
	if not venue_panel.visible or venue_selector.item_count == 0:
		return
	for actor in venue_actors:
		actor.visible = false
		actor.queue_free()
	venue_actors.clear()
	var selected := venue_selector.selected
	var canon_activity := _selected_canon_activity()
	var path := RamenRoom.BACKGROUND
	var venue_id := "ramen"
	var title := "郎 · 라멘 가게"
	if selected > 0 and selected <= content.residents.size():
		var id: String = String(content.residents[selected - 1].id)
		venue_id = "home"
		title = _resident_venue_name(content.residents[selected - 1])
		path = {"chiikawa": "res://assets/candidates/village_interiors_20261103b/chiikawa_room.png",
			"hachiware": "res://assets/candidates/village_interiors_20261103b/hachiware_cave_room.png",
			"usagi": "res://assets/candidates/village_interiors_20261103b/hut_room.png"}.get(id,
			"res://assets/candidates/village_interiors_20261103b/hut_room.png")
	elif selected == content.residents.size() + 2:
		venue_id = "labor"
		title = "일감 표 · 풀 제출"
	elif selected > content.residents.size():
		venue_id = "pochette"
		title = "포셰트 잠옷 노점"
	if canon_activity == "bookshop_visit":
		venue_image.texture = venue_panel.facility_plate(canon_activity)
	elif not canon_activity.is_empty():
		venue_image.texture = canon_places.yard_preview
	elif venue_id in ["pochette", "labor"]:
		venue_image.texture = venue_panel.facility_plate(venue_id)
	else:
		venue_image.texture = load(path)
	venue_image.visible = venue_image.texture != null
	_update_venue_staff()
	var occupants: Array[String] = []
	var occupant_ids: Array[String] = []
	var visits: Dictionary = venue_visits.snapshot()
	var guest := ""
	for visit in visits.values():
		if visit.venue_id != venue_id or visit.phase != "staying":
			continue
		if venue_id == "home" and selected > 0 and visit.resident_id != content.residents[selected - 1].id:
			continue
		if venue_id == "ramen" and visit.place_id == "ramen_main":
			guest = String(visit.resident_id)
		for resident: Dictionary in content.residents:
			if resident.id == visit.resident_id:
				occupants.append(String(resident.name))
				occupant_ids.append(String(resident.id))
	venue_caption.text = title + " · " + ("안에 " + "·".join(occupants) if not occupants.is_empty() else "지금은 비어 있어요")
	pochette_request_row.visible = venue_id in ["pochette", "ramen", "labor"]
	labor_ticket_selector.visible = venue_id == "labor" and canon_activity.is_empty()
	for item in labor_ticket_selector.item_count:
		var ticket: String = labor_ticket_selector.get_item_metadata(item)
		var action: String = IdleArmorRequests.REQUESTS[ticket].action
		labor_ticket_selector.set_item_disabled(item, content.activities.get(action, {}).get("full_map_only", false) and map_mode != "full")
	if labor_ticket_selector.is_item_disabled(labor_ticket_selector.selected):
		labor_ticket_selector.select(0)
	var request_lines: Array[String] = []
	for index in resident_states.size():
		var request: Dictionary = armor_requests.current(String(resident_states[index].id))
		if not request.is_empty():
			request_lines.append("%s · %s · 수락" % [content.residents[index].name, request.title])
		if index < pochette_request_row.get_child_count():
			var button: Button = pochette_request_row.get_child(index)
			button.disabled = save_read_only or not request.is_empty() or live_requests.has(index) or live_releases.has(index)
			button.tooltip_text = "시사의 가게 돕기" if venue_id == "ramen" and resident_states[index].id == "shisa" else title + " 요청"
	for request: Dictionary in armor_requests.recent_entries(3):
		request_lines.append("%s · %s · %s" % [roster_catalog.get(request.resident_id, {}).get("name", request.resident_id), request.title, request.status_title])
	var place_note: String = String(armor_content.canon_notes.get(venue_id, ""))
	if venue_id == "ramen":
		place_note += " " + String(armor_content.canon_notes.shisa)
	armor_status.text = ("요청 후 현재 생활을 마치고 방문해요." if place_note.is_empty() else place_note)
	if not request_lines.is_empty():
		armor_status.text += "\n" + "\n".join(request_lines)
	if not canon_activity.is_empty():
		var place: Dictionary = canon_places.place(canon_activity)
		venue_caption.text = String(place.title)
		armor_status.text = String(place.get("description", "")) + "\n책방 마당 시안 · 배치와 외형은 게임용 구성입니다. 공부만으로 검정 합격이나 재료를 얻지는 않습니다."
		pochette_request_row.visible = true
		for index in resident_states.size():
			var button: Button = pochette_request_row.get_child(index)
			button.disabled = save_read_only or not _can_visit_place(index, canon_activity) or live_requests.has(index) or live_releases.has(index)
			button.tooltip_text = String(place.title) + " 방문 요청"
		return
	if venue_id == "home":
		var home_key := "chiikawa_home" if selected > 0 and content.residents[selected - 1].id == "chiikawa" else "hachiware_cave" if selected > 0 and content.residents[selected - 1].id == "hachiware" else "resident_home"
		var home_place: Dictionary = canon_places.place(home_key)
		armor_status.text += "\n" + String(home_place.get("game_note", "집의 배치와 그림은 게임용 구성입니다."))
	for occupant_index in range(occupant_ids.size()):
		var resident_id: String = occupant_ids[occupant_index]
		var actor_index := -1
		for index in range(content.residents.size()):
			if content.residents[index].id == resident_id:
				actor_index = index
				break
		if actor_index < 0:
			continue
		var source_actor: Node2D = resident_nodes[actor_index]
		var room_actor := AnimatedSprite2D.new()
		if venue_id == "home":
			var room: Dictionary = legacy_houses.get(resident_id, legacy_houses.get("shared", {}))
			var image_size := _point(room.image_size)
			var contact := _point(room.sleep_spot)
			if not legacy_houses.has(resident_id):
				# V2 staging on the floor of the common placeholder illustration.
				contact = {
					"usagi": Vector2(780, 715), "shisa": Vector2(690, 680),
					"kani": Vector2(1210, 760), "rakko": Vector2(1000, 790),
					"kurimanju": Vector2(610, 755), "momonga": Vector2(840, 795)
				}.get(resident_id, contact)
			var image_scale := minf(venue_image.size.x / image_size.x, venue_image.size.y / image_size.y)
			venue_image.add_child(room_actor)
			source_actor.pose_home_view(room_actor, _room_point(contact, image_size),
				float(room.sleeper_scale) * image_scale, source_actor.current_action == "sleep", bool(room.flip))
			room_actor.set_meta("resident_id", resident_id)
			venue_actors.append(room_actor)
			venue_panel.attach_messages(room_actor, source_actor)
			continue
		room_actor.sprite_frames = source_actor.sprite.sprite_frames
		var helper: bool = String(resident_states[actor_index].action) == "ramen_help"
		var clip := "idle" if helper else "eating" if venue_id == "ramen" else "idle"
		var variant := "momonga_v1_ramen" if venue_id == "ramen" and not helper and resident_id == "momonga" else clip
		var animation := String(source_actor.clips.animation_for(clip, "S", variant))
		room_actor.animation = animation if room_actor.sprite_frames.has_animation(animation) else "idle_S"
		if venue_id == "ramen":
			RamenRoom.place_resident(room_actor, helper, int(visits[resident_id].seat))
		else:
			room_actor.scale = Vector2.ONE * 0.50
			room_actor.position = Vector2(250, 225)
		if venue_id == "ramen" and helper:
			ramen_counter_clip.add_child(room_actor)
		else:
			venue_image.add_child(room_actor)
		room_actor.set_meta("resident_id", resident_id)
		room_actor.play()
		venue_actors.append(room_actor)
		venue_panel.attach_messages(room_actor, source_actor)
		RamenRoom.place_diner_message(room_actor)
		if helper and venue_id == "ramen" and not guest.is_empty():
			_greet_ramen_guest(actor_index, guest, room_actor)


func _greet_ramen_guest(helper_index: int, guest: String, actor: AnimatedSprite2D) -> void:
	var guest_index := resident_states.find_custom(func(state: Dictionary) -> bool: return state.id == guest)
	if guest_index < 0:
		return
	var state: Dictionary = resident_states[helper_index]
	var visit_key := "%s:%d" % [guest, int(resident_states[guest_index].visits)]
	if state.get("ramen_greeted_visit", "") != visit_key:
		state.ramen_greeted_visit = visit_key
		state.ramen_greet_until = game_seconds + 0.85
	var remaining := float(state.ramen_greet_until) - game_seconds
	var seat := RamenRoom.seat_center(int(venue_visits.snapshot()[guest].seat))
	var facing := &"idle_W" if seat.x < actor.position.x else &"idle_E"
	if remaining <= 0.0 or not actor.sprite_frames.has_animation(facing):
		return
	var idle := actor.animation
	actor.play(facing)
	var turn_back := actor.create_tween()
	turn_back.tween_interval(remaining)
	turn_back.tween_callback(actor.play.bind(idle))


func _room_point(point: Vector2, source_size: Vector2) -> Vector2:
	var frame := venue_image.size
	var scale := minf(frame.x / source_size.x, frame.y / source_size.y)
	return (frame - source_size * scale) / 2.0 + point * scale


func _build_ui() -> void:
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(hud)
	var ui := hud
	material_label.position = Vector2(30, 20)
	material_label.size = Vector2(500, 36)
	material_label.add_theme_font_size_override("font_size", 24)
	material_label.add_theme_color_override("font_color", Color("#624c57"))
	ui.add_child(material_label)
	album_label.position = Vector2(30, 58)
	album_label.size = Vector2(520, 26)
	album_label.add_theme_font_size_override("font_size", 17)
	album_label.add_theme_color_override("font_color", Color("#736579"))
	ui.add_child(album_label)
	album_button.text = "앨범 보기"
	album_button.position = Vector2(270, 56)
	album_button.size = Vector2(190, 32)
	album_button.pressed.connect(_toggle_album)
	ui.add_child(album_button)
	journal_button.text = "생활 일기"
	journal_button.position = Vector2(470, 56)
	journal_button.size = Vector2(110, 32)
	journal_button.pressed.connect(_toggle_journal)
	ui.add_child(journal_button)
	album_panel.position = Vector2(30, 100)
	album_panel.custom_minimum_size = Vector2(410, 610)
	var album_style := StyleBoxFlat.new()
	album_style.bg_color = Color("#fffaf0")
	album_style.border_color = Color("#b99e88")
	album_style.set_border_width_all(2)
	album_style.set_corner_radius_all(10)
	album_style.set_content_margin_all(18)
	album_panel.add_theme_stylebox_override("panel", album_style)
	album_panel.visible = false
	ui.add_child(album_panel)
	album_contents.add_theme_color_override("font_color", Color("#45343d"))
	album_contents.add_theme_font_size_override("font_size", 16)
	album_contents.custom_minimum_size = Vector2(360, 0)
	album_scroll.custom_minimum_size = Vector2(370, 570)
	album_panel.add_child(album_scroll)
	album_scroll.add_child(album_contents)
	journal_panel.position = Vector2(30, 100)
	journal_panel.custom_minimum_size = Vector2(410, 610)
	journal_panel.add_theme_stylebox_override("panel", album_style.duplicate())
	journal_panel.visible = false
	ui.add_child(journal_panel)
	var journal_layout := VBoxContainer.new()
	journal_panel.add_child(journal_layout)
	var close_journal := Button.new()
	close_journal.text = "생활 일기 닫기"
	close_journal.pressed.connect(func() -> void: journal_panel.visible = false)
	journal_layout.add_child(close_journal)
	journal_date_filter.item_selected.connect(func(_index: int) -> void: _refresh_journal_panel())
	journal_layout.add_child(journal_date_filter)
	var journal_scroll := ScrollContainer.new()
	journal_scroll.custom_minimum_size = Vector2(370, 510)
	journal_layout.add_child(journal_scroll)
	journal_contents.custom_minimum_size = Vector2(360, 0)
	journal_contents.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal_contents.add_theme_font_size_override("font_size", 15)
	journal_contents.add_theme_color_override("font_color", Color("#45343d"))
	journal_scroll.add_child(journal_contents)
	for index in range(content.props.size()):
		var prop_id: String = content.props[index].id
		var button := Button.new()
		button.position = Vector2(30 + index * 185, 125)
		button.size = Vector2(175, 46)
		button.pressed.connect(func() -> void: place_prop(prop_id))
		ui.add_child(button)
		prop_buttons[prop_id] = button
	decor_button.text = "소품 배치 관리"
	decor_button.position = Vector2(30, 735)
	decor_button.size = Vector2(170, 32)
	decor_button.pressed.connect(func() -> void:
		decor_panel.visible = not decor_panel.visible
		if decor_panel.visible:
			decor_panel.move_to_front())
	ui.add_child(decor_button)
	decor_panel.position = Vector2(30, 410)
	decor_panel.custom_minimum_size = Vector2(340, 175)
	decor_panel.add_theme_stylebox_override("panel", album_style.duplicate())
	decor_panel.visible = false
	ui.add_child(decor_panel)
	var decor_layout := VBoxContainer.new()
	decor_panel.add_child(decor_layout)
	var close_decor := Button.new()
	close_decor.text = "배치 관리 닫기"
	close_decor.pressed.connect(func() -> void: decor_panel.visible = false)
	decor_layout.add_child(close_decor)
	for definition: Dictionary in content.props:
		var prop_id: String = String(definition.id)
		var decor_row := HBoxContainer.new()
		decor_layout.add_child(decor_row)
		var action := Button.new()
		action.pressed.connect(func() -> void:
			if placed_props.has(prop_id):
				recover_prop(prop_id)
			else:
				place_prop(prop_id))
		decor_row.add_child(action)
		decor_actions[prop_id] = action
		var move_action := Button.new()
		move_action.pressed.connect(func() -> void: move_prop(prop_id))
		decor_row.add_child(move_action)
		decor_move_actions[prop_id] = move_action
	restoration_label.position = Vector2(900, 20)
	restoration_label.size = Vector2(510, 78)
	restoration_label.add_theme_font_size_override("font_size", 17)
	restoration_label.add_theme_color_override("font_color", Color("#624c57"))
	ui.add_child(restoration_label)
	restoration_button.position = Vector2(900, 105)
	restoration_button.size = Vector2(235, 46)
	restoration_button.add_theme_color_override("font_disabled_color", Color("#5c4c52"))
	restoration_button.pressed.connect(func() -> void:
		if restoration_stage >= content.restoration.stage_costs.size():
			build_lanterns()
		else:
			restore_shared_shade())
	ui.add_child(restoration_button)
	summary_label.position = Vector2(900, 165)
	summary_label.size = Vector2(510, 58)
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	summary_label.add_theme_font_size_override("font_size", 16)
	summary_label.add_theme_color_override("font_color", Color("#736579"))
	ui.add_child(summary_label)
	live_queue_label.position = Vector2(270, 10)
	live_queue_label.size = Vector2(420, 42)
	live_queue_label.add_theme_font_size_override("font_size", 16)
	live_queue_label.add_theme_color_override("font_color", Color("#624c57"))
	live_queue_label.visible = false
	ui.add_child(live_queue_label)
	live_sessions_button.text = "AI 세션 목록"
	live_sessions_button.position = Vector2(590, 94)
	live_sessions_button.size = Vector2(290, 32)
	live_sessions_button.visible = false
	live_sessions_button.pressed.connect(_open_live_sessions)
	ui.add_child(live_sessions_button)
	map_button.position = Vector2(590, 56)
	map_button.size = Vector2(170, 32)
	map_button.pressed.connect(func() -> void:
		if map_mode == "full":
			camera_controller.frame_area(CENTRAL_VIEW)
		else:
			set_map_mode("full"))
	ui.add_child(map_button)
	observation_button.position = Vector2(590, 132)
	observation_button.size = Vector2(290, 32)
	observation_button.pressed.connect(_toggle_observation_mode)
	ui.add_child(observation_button)
	garden_label.position = Vector2(30, 185)
	garden_label.size = Vector2(470, 60)
	garden_label.add_theme_font_size_override("font_size", 16)
	garden_label.add_theme_color_override("font_color", Color("#624c57"))
	ui.add_child(garden_label)
	for variant in content.garden.variants:
		var button := Button.new()
		button.position = Vector2(30 + garden_buttons.size() * 175, 250)
		button.size = Vector2(165, 42)
		button.pressed.connect(func() -> void: plant_garden(String(variant)))
		ui.add_child(button)
		garden_buttons[String(variant)] = button
	shared_meal_button.size = Vector2(260, 42)
	shared_meal_button.pressed.connect(prepare_shared_meal)
	ui.add_child(shared_meal_button)
	live_detail_panel.position = Vector2(970, 85)
	live_detail_panel.custom_minimum_size = Vector2(430, 700)
	var detail_style := StyleBoxFlat.new()
	detail_style.bg_color = Color("#fffaf0")
	detail_style.border_color = Color("#b99e88")
	detail_style.set_border_width_all(2)
	detail_style.set_corner_radius_all(10)
	detail_style.set_content_margin_all(16)
	live_detail_panel.add_theme_stylebox_override("panel", detail_style)
	live_detail_panel.visible = false
	ui.add_child(live_detail_panel)
	var detail_layout := VBoxContainer.new()
	live_detail_panel.add_child(detail_layout)
	var close_detail := Button.new()
	close_detail.text = "닫기"
	close_detail.pressed.connect(func() -> void: live_detail_panel.visible = false)
	detail_layout.add_child(close_detail)
	live_session_search.placeholder_text = "세션·프로젝트·작업 제목 검색"
	live_session_search.clear_button_enabled = true
	live_session_search.text_changed.connect(func(_value: String) -> void: _refresh_live_session_list())
	detail_layout.add_child(live_session_search)
	var filter_row := HBoxContainer.new()
	detail_layout.add_child(filter_row)
	for option in ["전체 제공자", "Claude", "Codex", "Orca"]:
		live_provider_filter.add_item(option)
	live_provider_filter.item_selected.connect(func(_index: int) -> void: _refresh_live_session_list())
	filter_row.add_child(live_provider_filter)
	for option in ["전체 기록", "현재", "종료"]:
		live_view_filter.add_item(option)
	live_view_filter.item_selected.connect(func(_index: int) -> void: _refresh_live_session_list())
	filter_row.add_child(live_view_filter)
	var reset_filters := Button.new()
	reset_filters.text = "필터 초기화"
	reset_filters.pressed.connect(_reset_live_filters)
	filter_row.add_child(reset_filters)
	for option in ["전체 상태", "작업", "승인", "입력", "대기", "완료", "실패", "중단", "연결 종료", "확인 중"]:
		live_status_filter.add_item(option)
	live_status_filter.item_selected.connect(func(_index: int) -> void: _refresh_live_session_list())
	detail_layout.add_child(live_status_filter)
	var navigation_row := HBoxContainer.new()
	detail_layout.add_child(navigation_row)
	live_parent_button.text = "부모"
	live_parent_button.pressed.connect(func() -> void: _select_related_session(true))
	navigation_row.add_child(live_parent_button)
	live_child_button.text = "자식"
	live_child_button.pressed.connect(func() -> void: _select_related_session(false))
	navigation_row.add_child(live_child_button)
	live_copy_button.text = "선택 정보 복사"
	live_copy_button.pressed.connect(func() -> void: DisplayServer.clipboard_set(_selected_session_copy_text()))
	navigation_row.add_child(live_copy_button)
	orca_history_view = IdleOrcaHistoryView.new()
	orca_history_view.position = Vector2(410, 185)
	ui.add_child(orca_history_view)
	orca_history_view.history_changed.connect(_refresh_live_status)
	var orca_history_button := Button.new()
	orca_history_button.text = "Orca 이력"
	orca_history_button.pressed.connect(func() -> void:
		orca_history_view.show()
		orca_history_view.move_to_front())
	navigation_row.add_child(orca_history_button)
	camera_follow_button.text = "따라가기"
	camera_follow_button.pressed.connect(_toggle_camera_follow)
	navigation_row.add_child(camera_follow_button)
	var visibility_row := HBoxContainer.new()
	detail_layout.add_child(visibility_row)
	resident_visibility_button.pressed.connect(_toggle_resident_visibility)
	visibility_row.add_child(resident_visibility_button)
	session_visibility_button.pressed.connect(_toggle_session_visibility)
	visibility_row.add_child(session_visibility_button)
	work_only_button.text = "작업 중만"
	work_only_button.toggled.connect(func(enabled: bool) -> void:
		work_only_mode = enabled
		_refresh_presentation_visibility())
	visibility_row.add_child(work_only_button)
	live_session_list.custom_minimum_size = Vector2(390, 130)
	live_session_list.item_selected.connect(_select_live_session)
	detail_layout.add_child(live_session_list)
	live_history_more_button.text = "수신 이력 더 보기"
	live_history_more_button.pressed.connect(func() -> void:
		live_history_limit = 20 if live_history_limit == 5 else 5
		_refresh_live_detail())
	detail_layout.add_child(live_history_more_button)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.custom_minimum_size = Vector2(390, 315)
	detail_layout.add_child(detail_scroll)
	live_detail_contents.custom_minimum_size = Vector2(390, 0)
	live_detail_contents.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	live_detail_contents.add_theme_font_size_override("font_size", 15)
	live_detail_contents.add_theme_color_override("font_color", Color("#45343d"))
	detail_scroll.add_child(live_detail_contents)
	venue_panel.add_theme_stylebox_override("panel", album_style.duplicate())
	venue_panel.hide()
	ui.add_child(venue_panel)
	_rebuild_venue_selector()
	venue_selector.item_selected.connect(func(_index: int) -> void: _refresh_venue_panel())
	var cancel_requests := Button.new()
	cancel_requests.text = "수락한 생활 요청 중단"
	cancel_requests.pressed.connect(func() -> void:
		for index in resident_states.size(): cancel_armor_request(index))
	for ticket: String in IdleArmorRequests.WORK_TICKETS:
		labor_ticket_selector.add_item(String(IdleArmorRequests.REQUESTS[ticket].title))
		labor_ticket_selector.set_item_metadata(labor_ticket_selector.item_count - 1, ticket)
	labor_ticket_selector.select(0)
	labor_ticket_selector.hide()
	venue_panel.configure(venue_selector, venue_caption, venue_image, armor_status,
		cancel_requests, labor_ticket_selector, pochette_request_row)
	pochette_request_row.hide()
	_rebuild_pochette_controls()
	ramen_counter_clip.clip_contents = true
	ramen_counter_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	venue_image.add_child(ramen_counter_clip)
	ramen_counter_clip.add_child(ramen_counter_staff)
	ramen_counter_staff.configure("ramen_armor", Vector2.ZERO)
	ramen_counter_staff.scale = Vector2.ONE * 0.86
	ramen_counter_clip.hide()
	venue_image.add_child(black_clock_star)
	black_clock_star.hide()
	venue_image.add_child(elephant_dream)
	elephant_dream.texture = visual_textures.get("nightmare_elephant")
	elephant_dream.hide()
	roster_button.text = "주민 관리"
	roster_button.position = Vector2(770, 56)
	roster_button.size = Vector2(112, 32)
	ui.add_child(roster_button)
	roster_panel.position = Vector2(600, 160)
	roster_panel.custom_minimum_size = Vector2(290, 0)
	roster_panel.add_theme_stylebox_override("panel", album_style.duplicate())
	ui.add_child(roster_panel)
	roster_panel.hide()
	var roster_layout := VBoxContainer.new()
	roster_panel.add_child(roster_layout)
	var close_roster := Button.new()
	close_roster.text = "주민 관리 닫기"
	close_roster.pressed.connect(roster_panel.hide)
	roster_layout.add_child(close_roster)
	roster_layout.add_child(roster_summary)
	for id: String in roster_catalog:
		var action := Button.new()
		action.pressed.connect(_toggle_roster_resident.bind(id))
		roster_layout.add_child(action)
		roster_actions[id] = action
	roster_button.pressed.connect(func() -> void:
		roster_panel.show()
		roster_panel.move_to_front()
		_refresh_roster_controls())
	add_child(environment_tint)
	add_child(rain_layer)
	environment_label.position = Vector2(675, 20)
	ui.add_child(environment_label)
	_update_environment()
	_build_settings_controls(ui, album_style)
	album_panel.move_to_front()


func _build_settings_controls(ui: Node, panel_style: StyleBox) -> void:
	settings_button.text = "설정"
	settings_button.position = Vector2(770, 20)
	settings_button.size = Vector2(112, 30)
	settings_button.pressed.connect(_toggle_settings)
	ui.add_child(settings_button)
	settings_panel.position = Vector2(600, 160)
	settings_panel.custom_minimum_size = Vector2(290, 0)
	settings_panel.add_theme_stylebox_override("panel", panel_style.duplicate())
	settings_panel.hide()
	ui.add_child(settings_panel)
	var layout := VBoxContainer.new()
	settings_panel.add_child(layout)
	var close := Button.new()
	close.text = "설정 닫기"
	close.pressed.connect(settings_panel.hide)
	layout.add_child(close)
	var zoom_label := Label.new()
	zoom_label.text = "카메라 확대"
	layout.add_child(zoom_label)
	settings_zoom.min_value = 1.0
	settings_zoom.max_value = 3.0
	settings_zoom.step = 0.05
	settings_zoom.value_changed.connect(func(value: float) -> void:
		settings.camera_zoom = value
		_apply_camera_zoom(value)
		_persist_settings())
	layout.add_child(settings_zoom)
	settings_audio.text = "소리"
	settings_audio.toggled.connect(func(enabled: bool) -> void:
		settings.audio_enabled = enabled
		_apply_audio_settings()
		_persist_settings())
	layout.add_child(settings_audio)
	var volume_label := Label.new()
	volume_label.text = "음량"
	layout.add_child(volume_label)
	settings_volume.max_value = 1.0
	settings_volume.step = 0.05
	settings_volume.value_changed.connect(func(value: float) -> void:
		settings.audio_volume = value
		_apply_audio_settings()
		_persist_settings())
	layout.add_child(settings_volume)
	settings_connection.text = "연결 상태 표시"
	settings_connection.toggled.connect(func(enabled: bool) -> void:
		settings.connection_status_visible = enabled
		_refresh_live_status()
		_persist_settings())
	layout.add_child(settings_connection)
	var weather_label := Label.new()
	weather_label.text = "마을 날씨"
	layout.add_child(weather_label)
	for option in ["자동", "맑음", "비"]:
		settings_weather.add_item(option)
	settings_weather.item_selected.connect(func(index: int) -> void:
		settings.weather_mode = WEATHER_OPTIONS[index]
		_update_environment()
		_persist_settings())
	layout.add_child(settings_weather)
	var reset := Button.new()
	reset.text = "관람 설정 초기화"
	reset.pressed.connect(_reset_view_settings)
	layout.add_child(reset)


func _layout_hud() -> void:
	var viewport_size := get_viewport_rect().size
	compact_hud = viewport_size.x < DESKTOP_HUD_SIZE.x
	var layout_size := COMPACT_HUD_SIZE if compact_hud else DESKTOP_HUD_SIZE
	var hud_scale := minf(1.0, minf(viewport_size.x / layout_size.x, viewport_size.y / layout_size.y))
	hud.scale = Vector2.ONE * hud_scale
	var bottom_row := viewport_size.y / hud_scale - 50.0
	var minimap: Control = camera_overlay.minimap
	minimap.scale = hud.scale
	var minimap_size := minimap.size * hud_scale
	minimap.position = Vector2(viewport_size.x - minimap_size.x - 20.0,
		viewport_size.y - minimap_size.y - 20.0 if compact_hud else 15.0)

	material_label.position.y = 12.0 if compact_hud else 20.0
	album_label.position.y = 47.0 if compact_hud else 58.0
	album_button.position = Vector2(30, 76) if compact_hud else Vector2(270, 56)
	journal_button.position = Vector2(230, 76) if compact_hud else Vector2(470, 56)
	journal_button.size.x = 126.0 if compact_hud else 110.0
	map_button.position = Vector2(366, 76) if compact_hud else Vector2(590, 56)
	map_button.size.x = 156.0 if compact_hud else 170.0
	roster_button.position = Vector2(532, 76) if compact_hud else Vector2(770, 56)
	roster_button.size.x = 90.0 if compact_hud else 112.0
	settings_button.position = Vector2(632, 76) if compact_hud else Vector2(770, 20)
	settings_button.size = Vector2(70, 32) if compact_hud else Vector2(112, 30)
	live_queue_label.position = Vector2(195, 12) if compact_hud else Vector2(270, 10)
	live_queue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if compact_hud else TextServer.AUTOWRAP_OFF
	live_queue_label.size = Vector2(360, 60) if compact_hud else Vector2(420, 42)
	live_sessions_button.position = Vector2(30, 118) if compact_hud else Vector2(1090, bottom_row)
	observation_button.position = Vector2(330, 118) if compact_hud else Vector2(790, bottom_row)
	environment_label.position = Vector2(570, 12) if compact_hud else Vector2(675, 20)
	restoration_label.position = Vector2(30, bottom_row - 145.0) if compact_hud else Vector2(900, bottom_row - 142.0)
	restoration_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if compact_hud else TextServer.AUTOWRAP_OFF
	restoration_label.size = Vector2(305, 78) if compact_hud else Vector2(510, 78)
	restoration_button.position = Vector2(30, bottom_row - 57.0) if compact_hud else Vector2(900, bottom_row - 57.0)
	summary_label.position = Vector2(395, 302) if compact_hud else Vector2(900, 165)
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if compact_hud else TextServer.AUTOWRAP_OFF
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if compact_hud else HORIZONTAL_ALIGNMENT_RIGHT
	summary_label.size = Vector2(305, 100) if compact_hud else Vector2(510, 85)
	decor_button.position.y = bottom_row

	for panel in hud_panel_origins:
		_place_hud_panel(panel)
	_refresh_progress_controls()


func _place_hud_panel(panel: Control) -> void:
	if panel == venue_panel:
		venue_panel.place(get_viewport_rect().size, camera_overlay.minimap.get_global_rect(), hud.scale.x)
		return
	var origin := Vector2(hud_panel_origins[panel])
	if not compact_hud:
		panel.position = origin
		return
	var margin := Vector2.ONE * HUD_EDGE_MARGIN
	var panel_size := panel.size.max(panel.get_combined_minimum_size())
	var available_size := get_viewport_rect().size / hud.scale
	var minimap_corner: Vector2 = camera_overlay.minimap.position / hud.scale
	if panel_size.y + margin.y * 2.0 <= minimap_corner.y:
		available_size.y = minimap_corner.y
	else:
		available_size.x = minimap_corner.x
	panel.position = origin.clamp(margin, (available_size - panel_size - margin).max(margin))


func _reset_view_settings() -> void:
	settings = IdleSettings.defaults()
	hidden_residents.clear()
	_apply_camera_zoom(float(settings.camera_zoom))
	_apply_audio_settings()
	_persist_settings()
	_refresh_presentation_visibility()
	_refresh_live_status()
	settings_zoom.set_value_no_signal(float(settings.camera_zoom))
	settings_audio.set_pressed_no_signal(bool(settings.audio_enabled))
	settings_volume.set_value_no_signal(float(settings.audio_volume))
	settings_connection.set_pressed_no_signal(bool(settings.connection_status_visible))
	settings_weather.select(0)
	_update_environment()


func _resident_venue_name(resident: Dictionary) -> String:
	return "우사기 쉼터" if resident.id == "usagi" else String(resident.name) + "의 집"


func _rebuild_venue_selector() -> void:
	venue_selector.clear()
	venue_selector.add_item("郎 · 라멘 가게")
	for resident: Dictionary in content.residents:
		venue_selector.add_item(_resident_venue_name(resident))
	venue_selector.add_item("포셰트 잠옷 노점")
	venue_selector.add_item("일감 표 · 풀 제출")
	for activity: String in CANON_ACTIVITIES:
		venue_selector.add_item(String(canon_places.place(activity).title))
	venue_selector.select(0)
	_rebuild_pochette_controls()
	_refresh_venue_panel()


func _rebuild_pochette_controls() -> void:
	if not pochette_request_row.is_inside_tree():
		return
	for child in pochette_request_row.get_children():
		pochette_request_row.remove_child(child)
		child.queue_free()
	for index in range(content.residents.size()):
		var button := Button.new()
		button.text = String(content.residents[index].name)
		button.tooltip_text = "포셰트 가게 방문 요청"
		button.disabled = save_read_only
		button.pressed.connect(_request_selected_armor.bind(index))
		pochette_request_row.add_child(button)


func _toggle_roster_resident(id: String) -> void:
	var present := resident_states.any(func(state: Dictionary) -> bool: return state.id == id)
	var changed := remove_resident(id) if present else admit_resident(id)
	_refresh_roster_controls()
	if not changed:
		roster_summary.text = "지금은 주민 구성을 바꿀 수 없어요."


func _refresh_roster_controls() -> void:
	if not roster_panel.visible:
		return
	roster_summary.text = "상주 주민 %d명" % resident_nodes.size()
	var present := {}
	for state: Dictionary in resident_states:
		present[state.id] = true
	var available: Array[String] = roster.available(_occupied_cast_ids())
	var busy: bool = not pair_session.is_empty() or not live_sessions.snapshot().slots.is_empty()
	for id: String in roster_actions:
		var button: Button = roster_actions[id]
		var core_resident := id in ["chiikawa", "hachiware", "usagi"]
		button.text = "%s · %s" % [roster_catalog[id].name,
			"상주" if core_resident else "퇴거" if present.has(id) else "입주"]
		button.disabled = save_read_only or core_resident or (busy if present.has(id) else not available.has(id))


func _refresh_ui() -> void:
	map_button.text = "마을 중심 보기" if map_mode == "full" else "전체 지도 보기"
	map_button.disabled = save_read_only and map_mode != "full"
	_refresh_roster_controls()
	_refresh_progress_controls()
	_refresh_live_status()
	if live_detail_panel.visible:
		_refresh_live_detail()


func _toggle_resident_visibility() -> void:
	var index := _selected_resident_index()
	if index < 0:
		return
	var id: String = String(content.residents[index].id)
	hidden_residents[id] = not bool(hidden_residents.get(id, false))
	settings.hidden_residents = hidden_residents.duplicate(true)
	_persist_settings()
	_refresh_presentation_visibility()
	_refresh_live_detail()


func _toggle_session_visibility() -> void:
	if selected_session_key.is_empty():
		return
	hidden_sessions[selected_session_key] = not bool(hidden_sessions.get(selected_session_key, false))
	_refresh_presentation_visibility()
	_refresh_live_detail()


func _show_live_cue(index: int, key: String, message: String, seconds: float) -> void:
	var id: String = String(content.residents[index].id)
	if IdleVisibilityPolicy.lease_cue_visible(hidden_sessions, hidden_residents, id, key):
		resident_nodes[index].show_cue(message, seconds)
	else:
		resident_nodes[index].show_cue("", 0.0)


func _refresh_presentation_visibility() -> void:
	if live_sessions == null:
		return
	var current: Dictionary = live_sessions.snapshot()
	_refresh_resident_session_badges(current)
	var visits: Dictionary = venue_visits.snapshot()
	for index in range(resident_nodes.size()):
		var id: String = String(content.residents[index].id)
		var visible: bool = IdleVisibilityPolicy.resident_visible(hidden_residents, id)
		if work_only_mode:
			var lease_active := false
			if current.slots.has(index):
				var key: String = String(current.slots[index].key)
				lease_active = IdleLiveSessionRules.classify(current.records.get(key, {})).active
			visible = visible and lease_active
		var visit: Dictionary = visits.get(id, {})
		if visit.get("phase") == "staying":
			var venue_id := String(visit.get("venue_id", ""))
			var has_house: bool = not content.residents[index].get("home_visual", {}).is_empty()
			if venue_id in ["ramen", "pochette"] or (venue_id == "home" and has_house):
				visible = false
		resident_nodes[index].visible = visible
		if not visible and camera_controller != null and camera_controller.follow_index == index:
			camera_controller.move_to(camera_controller.camera.global_position)
		if current.slots.has(index):
			var key: String = String(current.slots[index].key)
			if not IdleVisibilityPolicy.lease_cue_visible(hidden_sessions, hidden_residents, id, key):
				resident_nodes[index].cue_label.visible = false

	queue_redraw()

func _refresh_progress_controls() -> void:
	decor_button.visible = not observation_mode
	material_label.text = "마을 재료  %d" % materials
	album_label.text = "발견한 장면  %d" % discovered_scenes.size()
	var unread_scenes := maxi(0, discovered_scenes.size() - album_seen_count)
	album_button.text = "앨범 보기 · 새 장면 %d" % unread_scenes if unread_scenes > 0 else "앨범 보기"
	journal_button.text = "생활 일기 · %d" % journal.entry_count()
	if album_panel.visible:
		_refresh_album()
	if journal_panel.visible:
		_refresh_journal_panel()
	summary_label.text = last_visit_report if game_seconds < summary_expires_at else ""
	summary_label.visible = not summary_label.text.is_empty()
	var available_prop_index := 0
	for prop_id in prop_buttons:
		var button: Button = prop_buttons[prop_id]
		var definition: Dictionary = prop_definitions[prop_id]
		button.visible = not placed_props.has(prop_id)
		button.position = Vector2(30 + available_prop_index * 118, 164) if compact_hud else Vector2(215 + available_prop_index * 185, decor_button.position.y)
		button.size.x = 110.0 if compact_hud else 175.0
		if button.visible:
			available_prop_index += 1
		button.text = "%s  %d" % [definition.title, 0 if recovered_props.has(prop_id) else definition.cost]
		button.disabled = save_read_only or materials < (0 if recovered_props.has(prop_id) else int(definition.cost))
	for prop_id in decor_actions:
		var action: Button = decor_actions[prop_id]
		action.text = "%s · %s" % [prop_definitions[prop_id].title,
			"회수" if placed_props.has(prop_id) else "다시 놓기 (무료)" if recovered_props.has(prop_id) else "구매·놓기"]
		action.disabled = save_read_only or (not placed_props.has(prop_id) and not recovered_props.has(prop_id) and materials < int(prop_definitions[prop_id].cost))
		var move_action: Button = decor_move_actions[prop_id]
		move_action.text = "원래 자리" if prop_placements.has(prop_id) else "다른 자리"
		move_action.disabled = save_read_only or not placed_props.has(prop_id) or prop_id in _busy_props()

	var costs: Array = content.restoration.stage_costs
	var unlocked: bool = IdleRestorationRules.unlocked(placed_props, discovered_scenes, content.restoration)
	restoration_button.visible = not lanterns_built
	if restoration_stage >= costs.size():
		restoration_label.text = "공동 그늘막 · 등불 완성" if lanterns_built else "공동 그늘막 · 완성"
		restoration_button.text = "재료 %d개로 등불 달기" % int(content.restoration.lantern_cost)
		restoration_button.disabled = save_read_only or materials < int(content.restoration.lantern_cost)
	else:
		var cost: int = IdleRestorationRules.next_cost(restoration_stage, content.restoration)
		if unlocked:
			restoration_label.text = "공동 그늘막 · %d/%d단계" % [restoration_stage, costs.size()]
			restoration_button.text = "재료 %d개로 한 단계 복원" % cost
		else:
			var prop_titles: Array[String] = []
			for prop_id in content.restoration.required_props:
				prop_titles.append(String(prop_definitions[String(prop_id)].title))
			var scene_titles: Array[String] = []
			for scene_id in content.restoration.required_scenes:
				scene_titles.append(String(content.scenes[String(scene_id)].title))
			restoration_label.text = "공동 그늘막 · 잠김\n%s를 놓고,\n%s를 보세요." % ["·".join(prop_titles), "·".join(scene_titles)]
			restoration_button.text = "복원 조건을 채워요"
		restoration_button.disabled = save_read_only or not unlocked or materials < cost
	var garden_unlocked := _garden_unlocked()
	var garden_top := 125 if available_prop_index == 0 else 185
	if compact_hud:
		garden_top += 39
	else:
		garden_top = int(decor_button.position.y) - 172
	garden_label.position.y = garden_top
	garden_label.visible = garden_unlocked
	var garden_stage := IdleGardenRules.next_stage(garden_state, content.garden)
	if garden_unlocked:
		if garden_stage < 0:
			garden_label.text = "공동 수풀 · 꽃 또는 열매를 심어 보세요"
		elif garden_stage < content.garden.stage_seconds.size() - 1:
			var next_seconds: int = int(content.garden.stage_seconds[garden_stage + 1] - float(garden_state.elapsed_game_seconds))
			garden_label.text = "공동 수풀 · %s 자라는 중 (%d/%d단계)\n다음 변화까지 %d초" % ["꽃" if garden_state.variant == "flower" else "열매", garden_stage + 1, content.garden.stage_seconds.size(), maxi(0, next_seconds)]
		else:
			var next_line := "친구와 함께 살펴볼 차례예요"
			if garden_state.meal_prepared:
				next_line = "식탁을 차렸어요 · 함께 먹을 차례예요"
			elif garden_state.meal_served:
				next_line = "함께 먹었어요 · 다른 품종으로 심어 보세요"
			elif garden_state.observed_scene:
				next_line = "식탁을 차리거나 다른 품종을 심어 보세요"
			garden_label.text = "공동 수풀 · %s 완성\n%s" % ["꽃" if garden_state.variant == "flower" else "열매", next_line]
	for variant in garden_buttons:
		var button: Button = garden_buttons[variant]
		button.position.y = garden_top + 65
		button.visible = garden_unlocked
		button.text = "%s 심기 · 재료 %d" % ["꽃" if variant == "flower" else "열매", int(content.garden.cost)]
		button.disabled = save_read_only or not IdleGardenRules.can_plant(variant, materials, garden_state, garden_unlocked, content.garden)
	shared_meal_button.position = Vector2(30, garden_top + 120)
	shared_meal_button.visible = garden_unlocked and bool(garden_state.observed_scene) and not bool(garden_state.meal_served)
	shared_meal_button.text = "공동 식탁 차리기 · 재료 %d" % int(content.garden.shared_meal_cost) if not garden_state.meal_prepared else "식탁을 차렸어요 · 함께 먹기 기다려요"
	shared_meal_button.disabled = save_read_only or not IdleGardenRules.can_prepare_shared_meal(materials, garden_state, content.garden)
	if observation_mode:
		for control in [material_label, album_label, album_button, album_panel, journal_button, journal_panel, restoration_label,
				restoration_button, summary_label, garden_label, shared_meal_button]:
			control.visible = false
		for button in prop_buttons.values() + garden_buttons.values():
			button.visible = false
	observation_button.text = "꾸미기 보기 · H" if observation_mode else "관람 모드 · H"


func _toggle_observation_mode() -> void:
	observation_mode = not observation_mode
	if observation_mode:
		decor_panel.hide()
		album_panel.visible = false
		journal_panel.visible = false
	else:
		for control in [material_label, album_label, album_button, journal_button, restoration_label]:
			control.visible = true
	_refresh_ui()


func _refresh_live_detail() -> void:
	if live_sessions == null or (selected_session_key.is_empty() and
			(live_detail_resident < 0 or live_detail_resident >= resident_nodes.size())):
		return
	var follow_index := _selected_follow_index()
	camera_follow_button.disabled = follow_index < 0
	camera_follow_button.text = "따라가기 해제" if follow_index >= 0 and camera_controller.follow_index == follow_index else "따라가기"
	var name: String = String(content.residents[live_detail_resident].name) if live_detail_resident >= 0 else "실제 세션"
	var current: Dictionary = live_sessions.snapshot()
	var record: Dictionary = {}
	if not selected_session_key.is_empty():
		record = current.records.get(selected_session_key, {})
	elif current.slots.has(live_detail_resident):
		record = current.records.get(String(current.slots[live_detail_resident].key), {})
	else:
		for key in current.records:
			if int(live_sessions.preferences.get(key, -1)) == live_detail_resident \
					and bool(current.records[key].get("connected", false)) \
					and (record.is_empty() or int(current.records[key].get("lastEventAt", 0)) > int(record.get("lastEventAt", 0))):
				record = current.records[key]
	live_parent_button.disabled = _related_session_key(true).is_empty()
	live_child_button.disabled = _related_session_key(false).is_empty()
	live_copy_button.disabled = selected_session_key.is_empty() or record.is_empty()
	var resident_index := _selected_resident_index()
	resident_visibility_button.disabled = resident_index < 0
	resident_visibility_button.text = "주민 다시 표시" if resident_index >= 0 and hidden_residents.get(String(content.residents[resident_index].id), false) else "주민 숨기기"
	session_visibility_button.disabled = selected_session_key.is_empty()
	session_visibility_button.text = "세션 표식 표시" if not selected_session_key.is_empty() and hidden_sessions.get(selected_session_key, false) else "세션 표식 숨기기"
	if record.is_empty():
		live_detail_contents.text = "선택한 실제 AI 세션의 기록이 더 이상 없습니다." if not selected_session_key.is_empty() else \
			"%s\n\n자율 생활 중\n연결된 실제 AI 세션이 없습니다." % name
		return
	var state: Dictionary = IdleLiveSessionRules.classify(record)
	var progress: Dictionary = record.get("taskProgress", {}) if record.get("taskProgress") is Dictionary else {}
	var lines := [name + " · 실제 AI 세션", "제공자: " + String(record.get("provider", "")),
		"세션: " + String(record.get("sessionId", "")),
		"상태: " + String(state.text), "최근 이벤트: " + String(record.get("lastEvent", ""))]
	match progress.get("lifecycle", ""):
		"completed":
			lines.append("최근 턴: 응답을 마쳤어요")
		"failed":
			lines.append("최근 턴: 작업 중 오류가 있었어요")
		"interrupted":
			lines.append("최근 턴: 작업이 중단됐어요")
	for field in [{"key": "agentId", "title": "에이전트"}, {"key": "parentAgentId", "title": "부모"},
			{"key": "projectName", "title": "프로젝트"}]:
		var value: Variant = record.get(field.key, null)
		if value is String and not value.is_empty():
			lines.append(String(field.title) + ": " + value)
	var task_title: Variant = progress.get("taskTitle", null)
	if task_title is String and not task_title.is_empty():
		lines.append("작업: " + task_title)
	var current_step: Variant = progress.get("currentStep", null)
	if current_step is String and not current_step.is_empty():
		lines.append("현재 단계: " + current_step)
	var activity := String(progress.get("currentActivity", record.get("currentActivity", "")))
	if not activity.is_empty():
		lines.append("수신 활동 분류: " + activity)
	var latest_tool: Variant = progress.get("latestTool", null)
	if latest_tool is String and not latest_tool.is_empty():
		lines.append("최근 도구: " + latest_tool)
	var started_at := int(progress.get("startedAt", 0))
	if started_at > 0:
		lines.append("시작: " + Time.get_datetime_string_from_unix_time(int(started_at / 1000), true) + " UTC")
	var last_event_at := int(record.get("lastEventAt", 0))
	if last_event_at > 0:
		lines.append("마지막 이벤트: " + Time.get_datetime_string_from_unix_time(int(last_event_at / 1000), true) + " UTC")
	var blocked_reason: Variant = progress.get("blockedReason", null)
	if blocked_reason is String and not blocked_reason.is_empty():
		lines.append("확인된 대기·오류: " + blocked_reason)
	if progress.get("progressType", "") == "explicit_plan" and int(progress.get("totalSteps", 0)) > 0:
		lines.append("확인된 단계: %d/%d" % [int(progress.get("completedSteps", 0)), int(progress.totalSteps)])
		var steps: Array = progress.get("steps", []) if progress.get("steps", []) is Array else []
		for step in steps.slice(maxi(0, steps.size() - 3)):
			if step is Dictionary:
				lines.append(" · %s: %s" % [String(step.get("status", "")), String(step.get("step", ""))])
	if bool(state.estimated):
		lines.append("활동 분류: 추정")
	lines.append("")
	var history: Array = live_sessions.history_for(String(record.get("key", "")))
	live_history_more_button.visible = history.size() > 5
	live_history_more_button.text = "최근 5건 보기" if live_history_limit > 5 else "수신 이력 더 보기 · 최대 20건"
	lines.append("Provider 수신 이벤트 · 앱 실행 중 최근 %d건" % live_history_limit)
	if history.is_empty():
		lines.append("앱 실행 중 수신한 관찰 이벤트가 없습니다.")
	else:
		for entry: Dictionary in history.slice(maxi(0, history.size() - live_history_limit)):
			var timestamp := int(entry.get("lastEventAt", 0))
			var observed_at := Time.get_datetime_string_from_unix_time(int(timestamp / 1000), true) + " UTC" if timestamp > 0 else "시각 미확인"
			lines.append("%s · %s · 수신 분류 %s" % [observed_at, String(entry.get("lastEvent", "")),
				String(entry.get("currentActivity", ""))])
			var parent: Variant = entry.get("parentAgentId", null)
			if parent is String and not parent.is_empty():
				lines.append("  부모: " + parent)
	live_detail_contents.text = "\n".join(lines)


func _toggle_album() -> void:
	album_panel.visible = not album_panel.visible
	if album_panel.visible:
		journal_panel.visible = false
		album_panel.move_to_front()
		album_seen_count = discovered_scenes.size()
		_save_game()
	_refresh_ui()


func _toggle_journal() -> void:
	journal_panel.visible = not journal_panel.visible
	if journal_panel.visible:
		album_panel.visible = false
		journal_panel.move_to_front()
		journal_date_filter.clear()
		journal_date_filter.add_item("최근 기록")
		for date in journal.dates():
			journal_date_filter.add_item(date)
		journal_date_filter.select(0)
		_refresh_journal_panel()


func _refresh_journal_panel() -> void:
	var entries: Array = journal.recent_entries(20) if journal_date_filter.selected <= 0 else \
		journal.entries_for_date(journal_date_filter.get_item_text(journal_date_filter.selected))
	var lines: Array[String] = ["마을 생활 일기 · 실제 AI 이력과 별개", ""]
	if entries.is_empty():
		lines.append("관람 중 완료한 생활 기록이 없습니다.")
	else:
		for entry: Dictionary in entries:
			lines.append("%s UTC · %s" % [Time.get_datetime_string_from_unix_time(int(entry.at), true),
				"·".join(entry.names)])
			lines.append(String(entry.title))
			lines.append("")
	journal_contents.text = "\n".join(lines)


func _refresh_album() -> void:
	var lines: Array[String] = ["마을 앨범 · 가상 생활 기록", ""]
	if discovered_scenes.is_empty():
		lines.append("아직 발견한 장면이 없어요.")
	else:
		for scene_id in content.scenes:
			if not discovered_scenes.has(scene_id):
				continue
			var scene: Dictionary = content.scenes[scene_id]
			lines.append("%s  ·  %d회" % [scene.title, int(discovered_scenes[scene_id])])
			lines.append(String(scene.description))
			lines.append("")
	album_contents.text = "\n".join(lines)


func _draw_venue_occupancy() -> void:
	if venue_visits == null or work_only_mode:
		return
	var font := ThemeDB.fallback_font
	var occupied := {}
	for visit: Dictionary in venue_visits.snapshot().values():
		var id := String(visit.resident_id)
		if visit.phase != "staying" or not IdleVisibilityPolicy.resident_visible(hidden_residents, id):
			continue
		var resident: Dictionary = roster_catalog.get(id, {})
		if resident.is_empty():
			continue
		var anchor: Vector2
		var activity := ""
		match String(visit.venue_id):
			"home":
				var visual: Dictionary = resident.get("home_visual", {})
				if visual.is_empty():
					continue
				var rise := 22.0 if visual.get("asset") == "roster_temporary_home" else float(visual.pivot[1]) + 12.0
				anchor = _point(resident.home) - Vector2(0.0, rise)
				activity = "임시 거처에서 쉬는 중" if visual.get("asset") == "roster_temporary_home" else "집 안"
			"ramen", "pochette":
				var facility: Dictionary = armor_hub.anchors.get(visit.venue_id, {})
				if facility.is_empty():
					continue
				anchor = Vector2(facility.bounds.get_center().x, facility.bounds.position.y - 12.0)
				activity = "식사 중" if visit.venue_id == "ramen" else "구경 중"
				if visit.place_id == "ramen_helper":
					activity = "가게 돕는 중"
		if activity.is_empty():
			continue
		var row: int = int(occupied.get(anchor, 0))
		occupied[anchor] = row + 1
		anchor.y -= row * 27.0
		var caption := "%s · %s" % [String(resident.name), activity]
		var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20.0
		var plate := Rect2(anchor - Vector2(width * 0.5, 24.0), Vector2(width, 24.0))
		draw_style_box(_armor_reaction_style(), plate)
		draw_string(font, plate.position + Vector2(10, 17), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#45343d"))


func _draw() -> void:
	var worn_tracks: Array[Dictionary] = expanded_map_labels.worn_tracks if expanded_map_labels != null else []
	preload("res://scripts/idle_game/idle_open_ground.gd").draw_ground(
		self, map_mode, map_bounds, visual_textures["ground"], map_zones, map_zone_textures,
		canon_places.yard_ground, ground_overrides, worn_tracks)
	canon_places.draw_paths(self)
	for stage_index in range(mini(restoration_stage, shade_layers.size())):
		draw_texture(shade_layers[stage_index], _point(content.activities.shared_shade.goal) - Vector2(125, 75))
	if lanterns_built:
		var shade_center := _point(content.activities.shared_shade.goal)
		for offset in [-55.0, 55.0]:
			var bulb := shade_center + Vector2(offset, -35)
			draw_line(bulb + Vector2(0, -20), bulb, Color("#986f58"), 2.0)
			draw_circle(bulb, 13.0, Color(1.0, 0.85, 0.45, 0.25))
			draw_circle(bulb, 7.0, Color("#ffd978"))
	# Home visuals are content-driven so new residents do not need scene code changes.
	for resident: Dictionary in content.residents:
		var home := _point(resident.home)
		var visual: Dictionary = resident.get("home_visual", {})
		if visual.is_empty():
			continue
		var asset_id := String(visual.get("asset", ""))
		if not visual_textures.has(asset_id):
			continue
		var destination := Rect2(home - _point(visual.pivot), _point(visual.size))
		if asset_id == "roster_temporary_home":
			var porch := Rect2(home + Vector2(-24.0, -22.0), Vector2(48.0, 19.0))
			draw_rect(destination, Color(0.79, 0.72, 0.57, 0.23))
			draw_rect(porch, Color("#d9c69c"))
			draw_line(porch.position + Vector2(0, porch.size.y), porch.end, Color("#9d886a"), 2.0)
			continue
		if visual.has("region"):
			var source: Array = visual.region
			draw_texture_rect_region(visual_textures[asset_id], destination,
				Rect2(float(source[0]), float(source[1]), float(source[2]), float(source[3])))
		else:
			draw_texture_rect(visual_textures[asset_id], destination, false)
	var work: Dictionary = content.activities.work
	var grass: Texture2D = visual_textures["work_weed"]
	for ground_position: Array in work.field_tufts:
		var foot := _point(ground_position)
		var width := float(16 + posmod(int(foot.x + 3 * foot.y), 13))
		var size := Vector2(width, width * 0.48)
		draw_texture_rect(grass, Rect2(foot - size * Vector2(0.5, 1.0), size), false, Color(1, 1, 1, 0.82))
	for slot_index in work.visual_slots.size():
		var goal_id: int = int(work.approaches[slot_index])
		if work_trace_until.has(goal_id) or goal_id == _embedded_grass_plot:
			continue
		var foot := _point(work.visual_slots[slot_index])
		var width := float(21 + posmod(int(foot.x + foot.y), 8))
		var size := Vector2(width, width * 0.53)
		draw_texture_rect(grass, Rect2(foot - size * Vector2(0.5, 1.0), size), false)
	armor_hub.configure(content.activities, path_graph, visual_textures["noodle_table"])
	armor_hub.draw_facilities(self)
	var picked_tags: Array = []
	for state: Dictionary in resident_states:
		if state.phase == "labor_receipt":
			picked_tags.append(String(state.action))
	armor_hub.draw_job_tickets(self, picked_tags, map_mode == "full")
	_draw_venue_occupancy()
	canon_places.draw_facilities(self)
	if training_ground.enabled and path_graph.has_point(2025):
		FacilityExteriors.draw_facade(self, "hunt", path_graph.get_point_position(2025) + Vector2(-18, 16))
	training_ground.draw(self)
	for staff_id: String in armor_reactions:
		if float(armor_reactions[staff_id].until) <= game_seconds:
			continue
		var plate: Rect2 = armor_hub.reaction_rect(staff_id)
		var font := ThemeDB.fallback_font
		const FONT_SIZE := 14
		var baseline := (plate.size.y - font.get_height(FONT_SIZE)) * 0.5 + font.get_ascent(FONT_SIZE)
		draw_style_box(_armor_reaction_style(), plate)
		draw_string(font, plate.position + Vector2(4, baseline), String(armor_reactions[staff_id].text),
			HORIZONTAL_ALIGNMENT_CENTER, plate.size.x - 8.0, FONT_SIZE, Color("#45343d"))
	if bool(garden_state.meal_prepared):
		draw_texture_rect(prop_textures["snack_basket"], Rect2(armor_hub.tabletop_center - Vector2(28, 35), Vector2(56, 42)), false)
	for prop_id in ["cushion", "snack_basket", "tidy_basket"]:
		if not placed_props.has(prop_id):
			continue
		if prop_id == "tidy_basket" and pair_action == prop_id and pair_session.get("phase", "") == "act":
			continue
		var visual: Dictionary = prop_definitions[prop_id].visual
		draw_texture_rect(prop_textures[prop_id], Rect2(_point(prop_anchors.get(prop_id, content.activities[prop_id].goal)) - _point(visual.pivot),
			_point(visual.size)), false)


func _refresh_embedded_grass() -> void:
	var plot := -1
	for index in resident_states.size():
		var state: Dictionary = resident_states[index]
		if (state.id == "rakko" and state.phase == "act" and state.action == "work"
				and resident_nodes[index].visible and resident_nodes[index].sprite.animation == &"clip_rakko_dir05_grass_pull_S"):
			plot = int(state.goal_id)
			break
	if plot != _embedded_grass_plot:
		_embedded_grass_plot = plot
		queue_redraw()


func _armor_reaction_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fff5df")
	style.set_corner_radius_all(5)
	return style


func _next_return_choice() -> String:
	if save_read_only:
		return ""
	for prop: Dictionary in content.props:
		var prop_id := String(prop.id)
		if not placed_props.has(prop_id) and materials >= int(prop.cost):
			return "다음 선택 · %s 놓기" % String(prop.title)
	if IdleRestorationRules.can_restore(restoration_stage, materials, placed_props,
			discovered_scenes, content.restoration):
		return "다음 선택 · 공동 그늘막 한 단계 복원"
	if _garden_unlocked():
		if IdleGardenRules.can_prepare_shared_meal(materials, garden_state, content.garden):
			return "다음 선택 · 공동 식탁 차리기"
		for variant in content.garden.variants:
			if IdleGardenRules.can_plant(String(variant), materials, garden_state, true, content.garden):
				return "다음 선택 · %s 심기" % ("꽃" if variant == "flower" else "열매")
	return ""


func _load_game() -> void:
	var parsed: Variant = _read_save(save_path)
	if parsed is Dictionary and int(parsed.get("schema_version", 0)) > SAVE_SCHEMA_VERSION:
		_reject_newer_save()
		return
	if not parsed is Dictionary:
		parsed = _read_save(save_path + ".bak")
	if not parsed is Dictionary:
		return
	if int(parsed.get("schema_version", 0)) > SAVE_SCHEMA_VERSION:
		_reject_newer_save()
		return
	var saved_roster: Variant = parsed.get("roster", {})
	if saved_roster is Dictionary and roster.restore(saved_roster):
		if int(parsed.get("roster_cast_version", 0)) < 1:
			for id in IdleRoster.DEFAULT_IDS:
				roster.admit(id, id)
	_apply_map_mode(String(parsed.get("map_mode", "base")))
	life_events.load_snapshot(parsed.get("life_event_cooldowns", {}), game_seconds)
	var world_event_save: Variant = parsed.get("world_event_cooldowns", {})
	world_event_save = world_event_save.duplicate(true) if world_event_save is Dictionary else {}
	var old_life_save: Variant = parsed.get("life_event_cooldowns", {})
	if old_life_save is Dictionary and old_life_save.get("cooldowns") is Dictionary:
		var remaining_c: Variant = old_life_save.cooldowns.get("C", 0.0)
		if (remaining_c is int or remaining_c is float) and is_finite(float(remaining_c)) and float(remaining_c) > 0.0:
			if not world_event_save.get("cooldowns") is Dictionary:
				world_event_save.cooldowns = {}
			var current_c: Variant = world_event_save.cooldowns.get("C", 0.0)
			var current_remaining := float(current_c) if (current_c is int or current_c is float) and is_finite(float(current_c)) else 0.0
			world_event_save.cooldowns.C = maxf(float(remaining_c), current_remaining)
	world_events.load_snapshot(world_event_save, game_seconds)
	var saved_weather: Variant = parsed.get("world_event_weather_state", {})
	if saved_weather is Dictionary:
		world_event_weather_state = IdleWorldEventContext.weather_state(null, saved_weather)
	journal.load_snapshot(parsed.get("journal", null))
	armor_requests.load_snapshot(parsed.get("armor_requests", null), game_seconds)
	journal_next_id = maxi(0, int(parsed.get("journal_next_id", 0)))
	for entry in journal.snapshot().entries:
		var suffix := String(entry.event_id).trim_prefix("life:")
		if suffix.is_valid_int():
			journal_next_id = maxi(journal_next_id, int(suffix))
	materials = maxi(0, int(parsed.get("materials", 0)))
	placed_props = parsed.get("placed_props", {}) if parsed.get("placed_props", {}) is Dictionary else {}
	recovered_props = parsed.get("recovered_props", {}) if parsed.get("recovered_props", {}) is Dictionary else {}
	for prop_id in recovered_props.keys():
		if not prop_definitions.has(prop_id) or placed_props.has(prop_id):
			recovered_props.erase(prop_id)
	var restored_placements: Variant = parsed.get("prop_placements", {})
	if restored_placements is Dictionary:
		for prop_id in restored_placements:
			if prop_id in ["cushion", "snack_basket", "tidy_basket"] and prop_slots.has(String(restored_placements[prop_id])):
				prop_placements[prop_id] = restored_placements[prop_id]
	discovered_scenes = parsed.get("discovered_scenes", {}) if parsed.get("discovered_scenes", {}) is Dictionary else {}
	album_seen_count = clampi(int(parsed.get("album_seen_count", discovered_scenes.size())), 0, discovered_scenes.size())
	restoration_stage = clampi(int(parsed.get("restoration_stage", 0)), 0, content.restoration.stage_costs.size())
	lanterns_built = parsed.get("lanterns_built", false) == true \
		and restoration_stage >= content.restoration.stage_costs.size()
	var offline_seconds := maxi(0, int(Time.get_unix_time_from_system()) - int(parsed.get("saved_at", 0)))
	environment_elapsed_offset = _bounded_saved_number(parsed.get("environment_elapsed", 0.0), 315360000.0)
	var saved_routines: Variant = parsed.get("resident_routines", {})
	if saved_routines is Dictionary:
		var roster_ids: Array = roster.snapshot().residents.map(func(entry: Dictionary) -> String: return String(entry.character_id))
		for id: String in roster_ids:
			var routine: Variant = saved_routines.get(id)
			if not routine is Dictionary:
				continue
			var state := {}
			for field in ["meal_age", "rest_age"]:
				var value: Variant = routine.get(field)
				var age := _bounded_saved_number(value, MAX_ROUTINE_AGE)
				state[field] = minf(MAX_ROUTINE_AGE, age + offline_seconds) if value is float or value is int else 0.0
			var companion: Variant = routine.get("companion")
			if companion is String and companion != id and companion in roster_ids:
				state.companion = companion
			restored_routines[id] = state
	var loaded_cooldowns: Variant = parsed.get("pair_cooldowns", {})
	if loaded_cooldowns is Dictionary:
		for action in content.settings.pair_revisit_seconds:
			var remaining_cooldown: float = clampf(float(loaded_cooldowns.get(action, 0.0)) - offline_seconds,
				0.0, float(content.settings.pair_revisit_seconds[action]))
			if remaining_cooldown > 0.0:
				pair_cooldowns[action] = remaining_cooldown
	var loaded_garden: Variant = parsed.get("garden", {})
	var garden_ready_message := ""
	if loaded_garden is Dictionary and content.garden.variants.has(String(loaded_garden.get("variant", ""))):
		garden_state = {"variant": String(loaded_garden.variant),
			"elapsed_game_seconds": maxf(0.0, float(loaded_garden.get("elapsed_game_seconds", 0.0))),
			"observed_scene": bool(loaded_garden.get("observed_scene", false)),
			"cycle": maxi(1, int(loaded_garden.get("cycle", 1))),
			"meal_prepared": bool(loaded_garden.get("meal_prepared", false)),
			"meal_served": bool(loaded_garden.get("meal_served", false)),
			"noticed_stage": clampi(int(loaded_garden.get("noticed_stage", 0)), 0, 2)}
		var saved_stage := IdleGardenRules.next_stage(garden_state, content.garden)
		garden_state = IdleGardenRules.advance_elapsed(garden_state, float(offline_seconds))
		var returned_stage := IdleGardenRules.next_stage(garden_state, content.garden)
		if returned_stage > saved_stage:
			garden_state.noticed_stage = maxi(int(garden_state.noticed_stage), mini(returned_stage, 2))
			if returned_stage == content.garden.stage_seconds.size() - 1 and not bool(garden_state.observed_scene):
				garden_ready_message = "꽃이 피었어요 · 함께 살펴볼 차례예요." if garden_state.variant == "flower" else "열매가 익었어요 · 함께 살펴볼 차례예요."
	var gained := mini(int(content.settings.offline_material_cap), offline_seconds / int(content.settings.offline_seconds_per_material))
	if gained > 0:
		materials += gained
		last_visit_report = "돌아오는 동안 마을 재료 %d개가 모였어요." % gained
	if not garden_ready_message.is_empty():
		last_visit_report += ("\n" if not last_visit_report.is_empty() else "") + garden_ready_message
	else:
		var next_choice := _next_return_choice()
		if not next_choice.is_empty():
			last_visit_report += ("\n" if not last_visit_report.is_empty() else "") + next_choice
	if not last_visit_report.is_empty():
		summary_expires_at = game_seconds + 8.0


func _bounded_saved_number(value: Variant, maximum: float) -> float:
	if (value is float or value is int) and is_finite(float(value)):
		return clampf(float(value), 0.0, maximum)
	return 0.0


func _save_game() -> void:
	if save_read_only:
		return
	var temporary_path := save_path + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return
	var routines := {}
	for state: Dictionary in resident_states:
		var routine := {"meal_age": clampf(game_seconds - float(state.last_meal_at), 0.0, MAX_ROUTINE_AGE),
			"rest_age": clampf(game_seconds - float(state.last_rest_at), 0.0, MAX_ROUTINE_AGE)}
		if state.has("last_companion"):
			routine.companion = String(state.last_companion)
		routines[String(state.id)] = routine
	file.store_string(JSON.stringify({"schema_version": SAVE_SCHEMA_VERSION,
		"map_mode": map_mode,
		"roster": roster.snapshot(), "roster_cast_version": 1,
		"resident_routines": routines, "environment_elapsed": environment_elapsed_offset + game_seconds,
		"materials": materials, "placed_props": placed_props, "recovered_props": recovered_props,
		"prop_placements": prop_placements,
		"life_event_cooldowns": life_events.save_snapshot(game_seconds),
		"world_event_cooldowns": world_events.save_snapshot(game_seconds),
		"world_event_weather_state": world_event_weather_state,
		"journal": journal.snapshot(), "journal_next_id": journal_next_id,
		"armor_requests": armor_requests.snapshot(),
		"discovered_scenes": discovered_scenes, "album_seen_count": album_seen_count,
		"restoration_stage": restoration_stage, "lanterns_built": lanterns_built, "garden": garden_state,
		"pair_cooldowns": pair_cooldowns,
		"saved_at": int(Time.get_unix_time_from_system())}))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK or not _read_save(temporary_path) is Dictionary:
		return
	var primary_path := ProjectSettings.globalize_path(save_path)
	var backup_path := ProjectSettings.globalize_path(save_path + ".bak")
	var temporary_absolute := ProjectSettings.globalize_path(temporary_path)
	var rotated := false
	if _read_save(save_path) is Dictionary:
		if FileAccess.file_exists(save_path + ".bak"):
			if DirAccess.remove_absolute(backup_path) != OK:
				return
		if DirAccess.rename_absolute(primary_path, backup_path) != OK:
			return
		rotated = true
	if DirAccess.rename_absolute(temporary_absolute, primary_path) != OK:
		if rotated:
			DirAccess.rename_absolute(backup_path, primary_path)
		push_warning("마을 저장 파일을 교체하지 못했습니다.")


func _read_save(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var json := JSON.new()
	return json.data if json.parse(file.get_as_text()) == OK else null


func _reject_newer_save() -> void:
	save_read_only = true
	last_visit_report = "더 새로운 버전의 마을 저장 파일입니다. 이 버전에서는 진행할 수 없어요."
	summary_expires_at = INF


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_game()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and window_lifecycle != null:
		window_lifecycle.on_focus_changed(false)
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN and window_lifecycle != null:
		var report: String = window_lifecycle.on_focus_changed(true)
		if not report.is_empty() and not save_read_only:
			last_visit_report = report
			summary_expires_at = game_seconds + 8.0
			_refresh_ui()


func _open_live_sessions() -> void:
	live_detail_resident = -1
	live_detail_panel.visible = true
	_refresh_live_session_list()
	if selected_session_key.is_empty() and live_session_list.item_count > 0:
		_select_live_session(0)
	else:
		_refresh_live_detail()

func _refresh_live_session_list() -> void:
	if live_sessions == null or not live_detail_panel.visible:
		return
	var records: Dictionary = live_sessions.snapshot().records
	var keys: Array = records.keys()
	keys.sort()
	live_session_list.clear()
	var selected_index := -1
	var provider_filter := String(["", "claude", "codex", "orca"][maxi(0, live_provider_filter.selected)])
	var status_filter := String(["", "working", "approval", "input", "idle", "completed",
		"failed", "interrupted", "disconnected", "unknown"][maxi(0, live_status_filter.selected)])
	var query := live_session_search.text.strip_edges().to_lower()
	for attention_only in [true, false]:
		for key in keys:
			var record: Dictionary = records[key]
			var state: Dictionary = IdleLiveSessionRules.classify(record)
			if not provider_filter.is_empty() and record.get("provider") != provider_filter:
				continue
			if not status_filter.is_empty() and state.status != status_filter:
				continue
			if (live_view_filter.selected == 1 and state.terminal) or (live_view_filter.selected == 2 and not state.terminal):
				continue
			var progress: Variant = record.get("taskProgress")
			var title: Variant = progress.get("taskTitle", "") if progress is Dictionary else ""
			var searchable := ("%s %s %s %s %s %s" % [key, record.get("sessionId", ""),
				record.get("agentId", ""), record.get("projectName", ""), state.text,
				title if title is String else ""]).to_lower()
			if not query.is_empty() and query not in searchable:
				continue
			if (state.status in ["approval", "input"]) != attention_only:
				continue
			var index := live_session_list.item_count
			live_session_list.add_item("%s · %s · %s" % [
				String(record.get("provider", "")), String(record.get("sessionId", "")), String(state.text)])
			live_session_list.set_item_metadata(index, key)
			if key == selected_session_key:
				selected_index = index
	if selected_index >= 0:
		live_session_list.select(selected_index)

func _reset_live_filters() -> void:
	live_session_search.text = ""
	live_provider_filter.select(0)
	live_view_filter.select(0)
	live_status_filter.select(0)
	_refresh_live_session_list()


func _step_live_selection(direction: int) -> void:
	var count := live_session_list.item_count
	if count == 0:
		return
	var selected := live_session_list.get_selected_items()
	var next := (0 if direction > 0 else count - 1) if selected.is_empty() else posmod(selected[0] + direction, count)
	_select_live_session(next)


func _select_live_session(index: int) -> void:
	if index < 0 or index >= live_session_list.item_count:
		return
	var next_key := String(live_session_list.get_item_metadata(index))
	if next_key != selected_session_key:
		live_history_limit = 5
	selected_session_key = next_key
	live_detail_resident = -1
	live_session_list.select(index)
	_refresh_live_detail()

func _related_session_key(parent: bool) -> String:
	if live_sessions == null or selected_session_key.is_empty():
		return ""
	var records: Dictionary = live_sessions.snapshot().records
	var selected: Dictionary = records.get(selected_session_key, {})
	if selected.is_empty():
		return ""
	var agent_id: String = selected.get("agentId", "") if selected.get("agentId", "") is String else ""
	var session_id: String = selected.get("sessionId", "") if selected.get("sessionId", "") is String else ""
	# Bridge roots may omit agentId; child identities must not alias their session ID.
	var identity := agent_id if not agent_id.is_empty() else session_id
	var parent_id: String = selected.get("parentAgentId", "") if selected.get("parentAgentId", "") is String else ""
	var keys: Array = records.keys()
	keys.sort()
	for key in keys:
		if key == selected_session_key:
			continue
		var other: Dictionary = records[key]
		if other.get("provider", "") != selected.get("provider", ""):
			continue
		var other_agent: String = other.get("agentId", "") if other.get("agentId") is String else ""
		var other_session: String = other.get("sessionId", "") if other.get("sessionId") is String else ""
		var other_identity := other_agent if not other_agent.is_empty() else other_session
		var other_parent: String = other.get("parentAgentId", "") if other.get("parentAgentId") is String else ""
		if parent and not parent_id.is_empty() and parent_id == other_identity:
			return key
		if not parent and not identity.is_empty() and other_parent == identity:
			return key
	return ""

func _select_related_session(parent: bool) -> void:
	var key := _related_session_key(parent)
	if key.is_empty():
		return
	live_session_search.text = ""
	live_provider_filter.select(0)
	live_view_filter.select(0)
	live_status_filter.select(0)
	live_history_limit = 5
	selected_session_key = key
	_refresh_live_session_list()
	_refresh_live_detail()

func _selected_session_copy_text() -> String:
	if live_sessions == null or selected_session_key.is_empty():
		return ""
	var record: Dictionary = live_sessions.snapshot().records.get(selected_session_key, {})
	if record.is_empty():
		return ""
	var state: Dictionary = IdleLiveSessionRules.classify(record)
	var lines := ["제공자: " + String(record.get("provider", "")),
		"세션: " + String(record.get("sessionId", "")), "상태: " + String(state.text)]
	for field in [{"key": "agentId", "title": "에이전트"}, {"key": "parentAgentId", "title": "부모"},
			{"key": "projectName", "title": "프로젝트"}]:
		var value: Variant = record.get(field.key, null)
		if value is String and not value.is_empty():
			lines.append(String(field.title) + ": " + value)
	return "\n".join(lines)

func _selected_follow_index() -> int:
	var index := _selected_resident_index()
	return index if index >= 0 and resident_nodes[index].visible else -1

func _toggle_camera_follow() -> void:
	if camera_controller == null:
		return
	var index := _selected_follow_index()
	if index < 0:
		return
	if camera_controller.follow_index == index:
		camera_controller.show_all()
	else:
		camera_controller.follow_actor(index)
	if live_detail_panel.visible:
		_refresh_live_detail()

func _selected_resident_index() -> int:
	if not selected_session_key.is_empty() and live_sessions != null:
		for slot in live_sessions.snapshot().slots:
			if live_sessions.snapshot().slots[slot].key == selected_session_key:
				return int(slot)
		return -1
	return live_detail_resident if live_detail_resident in range(resident_nodes.size()) else -1
