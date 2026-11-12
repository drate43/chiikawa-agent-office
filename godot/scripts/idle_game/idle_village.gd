extends Node2D

signal game_changed(snapshot: Dictionary)

# This scene runs as a village game even when no coding agent is connected.
const IdleResident := preload("res://scripts/idle_game/idle_resident.gd")
const IdleResidentRules := preload("res://scripts/rules/idle_resident_rules.gd")
const IdleRouteGraph := preload("res://scripts/idle_game/idle_route_graph.gd")
const IdleRestorationRules := preload("res://scripts/rules/idle_restoration_rules.gd")
const IdleGardenRules := preload("res://scripts/rules/idle_garden_rules.gd")
const IdleGardenView := preload("res://scripts/idle_game/idle_garden_view.gd")
const IdleLiveSessions := preload("res://scripts/idle_game/idle_live_sessions.gd")
const IdleLiveSessionRules := preload("res://scripts/rules/idle_live_session_rules.gd")
const LiveAgentBridge := preload("res://scripts/live_agent_bridge.gd")
const CONTENT_PATH := "res://data/idle_game/village.json"
const SAVE_SCHEMA_VERSION := 1
const LIVE_VISIT_SECONDS := 6.0
const LIVE_MANAGER_SECONDS := 1.5
const MANAGER_ACTIVITIES := ["coding", "researching", "planning", "reviewing", "testing", "debugging"]

@export var save_path := "user://idle_village.json"
@export var observing_enabled := true
@export var live_bridge_enabled := true

var materials := 0
var restoration_stage := 0
var garden_state := {"variant": "", "elapsed_game_seconds": 0.0, "observed_scene": false,
	"cycle": 0, "meal_prepared": false, "meal_served": false, "noticed_stage": 0}
var placed_props := {}
var discovered_scenes := {}
var album_seen_count := 0
var resident_states: Array[Dictionary] = []
var activity_log: Array[Dictionary] = []
var game_seconds := 0.0
var save_clock := 0.0
var resident_nodes: Array[Node2D] = []
var material_label := Label.new()
var album_label := Label.new()
var album_button := Button.new()
var album_panel := PanelContainer.new()
var album_scroll := ScrollContainer.new()
var album_contents := Label.new()
var summary_label := Label.new()
var prop_buttons := {}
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
var prop_definitions: Dictionary = {}
var prop_textures: Dictionary = {}
var visual_textures: Dictionary = {}
var work_trace_until := {}
var path_graph: AStar2D
var shade_layers: Array[Texture2D] = []
var live_work_texture: Texture2D
var live_sessions: Node
var live_bridge: Node
var live_requests := {}
var live_releases := {}
var live_queue_label := Label.new()
var live_manager_sprite := Sprite2D.new()
var live_manager_idle: Texture2D
var live_manager_point: Texture2D
var manager_seen := {}


func _load_content() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONTENT_PATH))
	assert(parsed is Dictionary and parsed.has("residents") and parsed.has("activities") and parsed.has("props") and parsed.has("scenes") and parsed.has("settings") and parsed.has("paths") and parsed.has("restoration") and parsed.has("garden") and parsed.has("live_workstation") and parsed.has("live_manager") and parsed.has("visual_assets"), "Invalid idle village content")
	content = parsed
	path_graph = IdleRouteGraph.build(content.paths)
	for asset_id in content.visual_assets:
		var texture: Texture2D = load(String(content.visual_assets[asset_id]))
		assert(texture != null, "Missing idle visual texture: %s" % asset_id)
		visual_textures[asset_id] = texture
	live_work_texture = load(String(content.live_workstation.asset))
	assert(live_work_texture != null, "Missing live workstation texture")
	live_manager_idle = load(String(content.live_manager.idle_asset))
	live_manager_point = load(String(content.live_manager.point_asset))
	assert(live_manager_idle != null and live_manager_point != null, "Missing live manager texture")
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


func _ready() -> void:
	_load_content()
	_load_game()
	_build_ui()
	garden_view = IdleGardenView.new()
	add_child(garden_view)
	garden_view.configure(content.garden)
	_refresh_garden_view()
	for definition: Dictionary in content.residents:
		var actor := IdleResident.new()
		actor.position = _point(definition.home)
		add_child(actor)
		var clip_ids: Array = content.action_clip_ids + definition.get("action_clip_ids", [])
		actor.configure(String(definition.id), String(definition.name), String(definition.walk),
			clip_ids, definition.get("side_walk", {}), visual_textures["work_weed"])
		resident_nodes.append(actor)
		resident_states.append({"id": definition.id, "action": "home", "phase": "act", "remaining": 1.0,
			"position": actor.position, "goal": actor.position, "goal_id": int(definition.home_node), "visits": 0, "recent": [], "recent_goal_ids": [],
			"used_props": {}, "route": PackedVector2Array(), "route_index": 0,
			"pending_pair": "", "last_work_time": -INF, "growth_notice_stage": 0})
		actor.play_action("home", Vector2.DOWN)
	var workstation := Sprite2D.new()
	var station_rect: Array = content.live_workstation.rect
	workstation.texture = live_work_texture
	workstation.position = Vector2(float(station_rect[0]) + float(station_rect[2]) / 2.0,
		float(station_rect[1]) + float(station_rect[3]) / 2.0)
	workstation.scale = Vector2(float(station_rect[2]) / live_work_texture.get_width(),
		float(station_rect[3]) / live_work_texture.get_height())
	workstation.z_index = 1
	add_child(workstation)
	live_manager_sprite.texture = live_manager_idle
	live_manager_sprite.position = _point(content.live_manager.position)
	live_manager_sprite.scale = Vector2.ONE * float(content.live_manager.scale)
	live_manager_sprite.z_index = 2
	add_child(live_manager_sprite)
	_layout_resident_labels()
	queue_redraw()
	_refresh_ui()
	_setup_live_sessions()


func _process(delta: float) -> void:
	tick_game(delta)


func tick_game(delta: float) -> void:
	if save_read_only:
		return
	var remaining := maxf(0.0, delta)
	while remaining > 0.0:
		var step := minf(remaining, 0.25)
		remaining -= step
		game_seconds += step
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
		if not String(garden_state.variant).is_empty():
			garden_state = IdleGardenRules.advance_elapsed(garden_state, step)
			_refresh_garden_view()
		_maybe_yield_narrow_passage()
		for index in range(resident_states.size()):
			_tick_resident(index, step)
		_tick_pair_session(step)
		save_clock += step
		if save_clock >= 15.0:
			save_clock = 0.0
			_save_game()
	_layout_resident_labels()
	_refresh_ui()


func _layout_resident_labels() -> void:
	for actor: Node2D in resident_nodes:
		actor.place_safe_labels(0)
	for index in range(resident_nodes.size()):
		var actor: Node2D = resident_nodes[index]
		var bounds: Rect2 = actor.label_bounds()
		if _label_position_clear(index, bounds):
			continue
		var preferred_side := -1
		for other_index in range(resident_nodes.size()):
			if other_index != index and bounds.intersects(resident_nodes[other_index].sprite_bounds()):
				preferred_side = -1 if resident_nodes[other_index].position.x >= actor.position.x else 1
				break
		var placed := false
		for distance in [40, 80, 120, 155]:
			for side in [preferred_side, -preferred_side]:
				actor.place_safe_labels(side * distance)
				if _label_position_clear(index, actor.label_bounds()):
					placed = true
					break
			if placed:
				break
	if pair_action == "shared_shade":
		for index in range(resident_nodes.size()):
			if resident_states[index].action == "shared_shade" and resident_states[index].phase == "act":
				resident_nodes[index].name_label.position.y -= 40.0
				resident_nodes[index].cue_label.position.y -= 40.0


func _label_position_clear(index: int, bounds: Rect2) -> bool:
	if not Rect2(0, 0, 1440, 810).encloses(bounds):
		return false
	for other_index in range(resident_nodes.size()):
		if other_index == index:
			continue
		if bounds.intersects(resident_nodes[other_index].sprite_bounds()):
			return false
		if other_index < index and bounds.intersects(resident_nodes[other_index].label_bounds()):
			return false
	return true


func place_prop(prop_id: String) -> bool:
	if save_read_only or not prop_definitions.has(prop_id) or placed_props.has(prop_id) or materials < int(prop_definitions[prop_id].cost):
		return false
	materials -= int(prop_definitions[prop_id].cost)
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
		"restoration_stage": restoration_stage,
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
	add_child(live_sessions)
	if live_bridge_enabled:
		live_bridge = LiveAgentBridge.new()
		live_bridge.connection_changed.connect(live_sessions.on_connection)
		live_bridge.snapshot_received.connect(live_sessions.on_snapshot)
		live_bridge.session_update.connect(live_sessions.on_session)
		add_child(live_bridge)


func _on_live_control(slot: int, key: String, state: Dictionary) -> void:
	var manager_visit: bool = state.status == "working" and state.activity in MANAGER_ACTIVITIES \
		and manager_seen.get(key, "") != state.activity
	live_requests[slot] = {"key": key, "state": state, "manager_visit": manager_visit}
	resident_nodes[slot].show_cue("실제 세션을 확인하러 가요", 3.0)
	if not pair_session.is_empty() and pair_session.phase == "invited" and pair_session.indices.has(slot):
		_cancel_pair()


func _on_live_state(slot: int, key: String, state: Dictionary) -> void:
	if not live_requests.has(slot) or live_requests[slot].key != key:
		return
	live_requests[slot].state = state
	if resident_states[slot].phase == "live_act":
		resident_nodes[slot].play_action("live_work" if state.gesture == "work" else "home", Vector2.DOWN)
		resident_nodes[slot].show_cue(String(state.text), 60.0)
	elif state.status == "confirming":
		resident_nodes[slot].show_cue(String(state.text), 15.0)


func _on_live_release(slot: int, key: String, state: Dictionary) -> void:
	if not live_requests.has(slot) or live_requests[slot].key != key:
		return
	live_releases[slot] = state
	resident_nodes[slot].show_cue(String(state.text), 2.0)
	if resident_states[slot].phase == "live_act":
		_start_live_reaction(slot)


func _on_live_queue(keys: Array[String]) -> void:
	_refresh_live_status()


func _refresh_live_status() -> void:
	if live_sessions == null:
		return
	var current: Dictionary = live_sessions.snapshot()
	if not bool(current.connected) or bool(current.awaiting_snapshot):
		live_queue_label.text = "실제 세션 연결 확인 중" if not current.records.is_empty() else ""
		live_queue_label.visible = not current.records.is_empty()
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
	var status_line := "실제 세션 %d개 진행 · 화면 방문 대기 %d건" % [active_count, waiting_count]
	var attention: Array[String] = []
	if approval_count > 0:
		attention.append("승인 필요 %d건" % approval_count)
	if input_count > 0:
		attention.append("입력 필요 %d건" % input_count)
	live_queue_label.text = " · ".join(attention) + "\n" + status_line if not attention.is_empty() else status_line
	live_queue_label.visible = active_count > 0 or waiting_count > 0


func _try_begin_live_transition(index: int) -> bool:
	if live_releases.has(index):
		_start_live_reaction(index)
		return true
	if not live_requests.has(index):
		return false
	var visit_manager: bool = bool(live_requests[index].get("manager_visit", false))
	var approaches: Array = content.live_manager.approaches if visit_manager else content.live_workstation.approaches
	var target_id: int = int(approaches[index % approaches.size()])
	_start_live_route(index, target_id, visit_manager)
	return true


func _start_live_route(index: int, target_id: int, visit_manager: bool) -> void:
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
	state.goal = path_graph.get_point_position(target_id)
	state.route = route
	state.route_index = 0
	resident_states[index] = state
	if route.is_empty():
		_arrive_live_route(index)
	else:
		actor.play_action("walk", route[0] - actor.position)
		actor.show_cue("노동 접수처에 들러요" if visit_manager else "실제 세션을 확인하러 가요", 3.0)


func _arrive_live_route(index: int) -> void:
	if resident_states[index].phase == "live_manager_travel":
		var observed: Dictionary = live_requests[index].state
		if observed.status != "working" or observed.activity not in MANAGER_ACTIVITIES:
			var work_approaches: Array = content.live_workstation.approaches
			_start_live_route(index, int(work_approaches[index % work_approaches.size()]), false)
			return
		var state: Dictionary = resident_states[index]
		state.phase = "live_manager"
		state.remaining = LIVE_MANAGER_SECONDS
		resident_states[index] = state
		var key: String = String(live_requests[index].key)
		manager_seen[key] = String(live_requests[index].state.activity)
		live_manager_sprite.texture = live_manager_point
		resident_nodes[index].play_action("look", live_manager_sprite.position - resident_nodes[index].position)
		resident_nodes[index].show_cue("노동 갑옷에게 인사해요", LIVE_MANAGER_SECONDS)
	else:
		_start_live_act(index)


func _start_live_reaction(index: int) -> void:
	var state: Dictionary = resident_states[index]
	state.action = "live"
	state.phase = "live_react"
	state.remaining = 2.0
	resident_states[index] = state
	resident_nodes[index].play_action("home", Vector2.DOWN)
	resident_nodes[index].show_cue(String(live_releases[index].text), 2.0)


func _start_live_act(index: int) -> void:
	var state: Dictionary = resident_states[index]
	state.phase = "live_act"
	state.remaining = LIVE_VISIT_SECONDS
	state.live_look_done = false
	state.live_idle_resumed = false
	resident_states[index] = state
	live_sessions.actor_ready(index, String(live_requests[index].key))


func _tick_live_travel(index: int, delta: float) -> void:
	var state: Dictionary = resident_states[index]
	var actor: Node2D = resident_nodes[index]
	var route: PackedVector2Array = state.route
	var target: Vector2 = route[int(state.route_index)]
	actor.position = actor.position.move_toward(target, float(content.residents[index].speed) * delta)
	state.position = actor.position
	if actor.position.distance_to(target) <= 1.0:
		state.route_index = int(state.route_index) + 1
		resident_states[index] = state
		if live_releases.has(index):
			_start_live_reaction(index)
		elif int(state.route_index) >= route.size():
			_arrive_live_route(index)
		else:
			actor.play_action("walk", route[int(state.route_index)] - actor.position)
	else:
		resident_states[index] = state


func _tick_resident(index: int, delta: float) -> void:
	var state: Dictionary = resident_states[index]
	var actor: Node2D = resident_nodes[index]
	if state.phase in ["live_manager_travel", "live_travel"]:
		_tick_live_travel(index, delta)
		return
	if state.phase == "live_manager":
		state.remaining = float(state.remaining) - delta
		resident_states[index] = state
		if float(state.remaining) <= 0.0:
			live_manager_sprite.texture = live_manager_idle
			if live_releases.has(index):
				_start_live_reaction(index)
			else:
				var approaches: Array = content.live_workstation.approaches
				_start_live_route(index, int(approaches[index % approaches.size()]), false)
		return
	if state.phase == "live_act":
		state.remaining = float(state.remaining) - delta
		if not bool(state.live_look_done) and float(state.remaining) <= 4.0:
			actor.play_action("look", Vector2.DOWN)
			state.live_look_done = true
		elif bool(state.live_look_done) and not bool(state.live_idle_resumed) and float(state.remaining) <= 2.5:
			actor.play_action("live_work" if live_requests[index].state.gesture == "work" else "home", Vector2.DOWN)
			state.live_idle_resumed = true
		resident_states[index] = state
		if float(state.remaining) <= 0.0:
			live_sessions.presentation_finished(index, String(live_requests[index].key))
		return
	if state.phase == "live_react":
		state.remaining = float(state.remaining) - delta
		resident_states[index] = state
		if state.remaining <= 0.0:
			var key: String = String(live_requests[index].key)
			live_requests.erase(index)
			live_releases.erase(index)
			live_sessions.actor_released(index, key)
			_schedule_next_action(index)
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
	if state.phase == "travel":
		var route: PackedVector2Array = state.route
		var target: Vector2 = route[int(state.route_index)]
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
		actor.position = actor.position.move_toward(target, speed * delta)
		state.position = actor.position
		if actor.position.distance_to(target) <= 1.0:
			resident_states[index] = state
			if pair_session.is_empty() and _try_begin_live_transition(index):
				return
			state.route_index = int(state.route_index) + 1
			if int(state.route_index) >= route.size():
				var action: String = state.action
				state.phase = "act"
				state.remaining = _duration(action)
				var facing := _action_facing(actor.position, action)
				actor.set_material_carry(false)
				actor.play_action(_actor_action(action), facing)
				var noticed_stage: int = int(state.growth_notice_stage)
				if action == "garden_tend" and noticed_stage == IdleGardenRules.next_stage(garden_state, content.garden):
					garden_state.noticed_stage = noticed_stage
					actor.show_cue(String(content.garden.growth_cues[noticed_stage]), _duration(action))
					_save_game()
				else:
					actor.show_cue(_arrival_cue(action), 1.8)
			else:
				actor.play_action("walk", route[int(state.route_index)] - actor.position)
	elif state.phase == "act":
		state.remaining = float(state.remaining) - delta
		if state.remaining <= 0.0:
			_finish_action(index)
			_mark_pair_ready(index)
			if _start_post_action_dwell(index):
				return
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


func _schedule_next_action(index: int) -> void:
	if _try_begin_live_transition(index):
		return
	var actor: Node2D = resident_nodes[index]
	var state: Dictionary = resident_states[index]
	var previous_action: String = state.action
	var previous_goal_id: int = int(state.goal_id)
	var next_action := _choose_next_action(index)
	state.action = next_action
	state.growth_notice_stage = IdleGardenRules.next_stage(garden_state, content.garden) if next_action == "garden_tend" else 0
	state.phase = "travel"
	state.goal_id = _choose_goal_id(index, next_action)
	state.goal = path_graph.get_point_position(int(state.goal_id))
	if (previous_action == "work" or next_action == "work") and actor.position.distance_to(path_graph.get_point_position(previous_goal_id)) <= 1.0:
		var exit_route: PackedVector2Array = path_graph.get_point_path(previous_goal_id, int(state.goal_id))
		if exit_route.size() > 1:
			exit_route.remove_at(0)
		state.route = exit_route
	else:
		state.route = IdleRouteGraph.route(path_graph, actor.position, int(state.goal_id), -1)
	state.route_index = 0
	resident_states[index] = state
	actor.play_action("walk", state.route[0] - actor.position)
	if previous_action == "garden_tend":
		actor.show_cue("", 0.0)


func _choose_next_action(index: int) -> String:
	var state: Dictionary = resident_states[index]
	if bool(garden_state.meal_prepared) and not bool(garden_state.meal_served) \
			and pair_action.is_empty() and pair_session.is_empty():
		_request_pair(index, "shared_meal")
	var priority: String = IdleResidentRules.priority_action(state, content.props, placed_props, cushion_owner,
		index, game_seconds, last_friend_time, pair_action, content.settings)
	if not priority.is_empty():
		if priority == "cushion":
			cushion_owner = index
			return priority
		if content.activities[priority].get("paired", false):
			_request_pair(index, priority)
		else:
			return priority
	if restoration_stage >= content.restoration.stage_costs.size() and not state.used_props.has("shared_shade") \
			and pair_action.is_empty():
		_request_pair(index, "shared_shade")
	var garden_stage := IdleGardenRules.next_stage(garden_state, content.garden)
	if garden_stage in [1, 2] and index == (garden_stage + int(garden_state.cycle) - 2) % resident_states.size() \
			and int(garden_state.noticed_stage) < garden_stage:
		return "garden_tend"
	if garden_stage == content.garden.stage_seconds.size() - 1 and not bool(garden_state.observed_scene) \
			and pair_action.is_empty():
		_request_pair(index, "garden_%s" % garden_state.variant)
	var candidates: Array[String] = ["work", "rest", "eat", "home"]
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
		if not content.activities[candidate].get("paired", false) and _choose_goal_id(index, candidate, true) < 0:
			candidates.erase(candidate)
	var route_reversals := {}
	var route_lengths := {}
	var previous_route: PackedVector2Array = state.route
	for candidate in candidates:
		var goal_id := _choose_goal_id(index, candidate)
		var proposed: PackedVector2Array = IdleRouteGraph.route(path_graph, resident_nodes[index].position, goal_id, -1)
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
	var best: String = IdleResidentRules.choose_action(state, content.residents[index], candidates,
		materials, game_seconds, float(content.settings.work_cooldown), route_reversals, route_lengths, stocked_work_penalty)
	while content.activities[best].get("paired", false):
		_request_pair(index, best)
		candidates.erase(best)
		best = IdleResidentRules.choose_action(state, content.residents[index], candidates,
			materials, game_seconds, float(content.settings.work_cooldown), route_reversals, route_lengths, stocked_work_penalty)
	if best == "cushion":
		cushion_owner = index
	return best


func _request_pair(index: int, action: String) -> void:
	if not pair_session.is_empty() or not pair_action.is_empty() or pair_cooldowns.has(action):
		return
	var partner_index: int = IdleResidentRules.available_partner_index(resident_states, index, content.activities)
	if partner_index < 0:
		return
	var partner: Dictionary = resident_states[partner_index]
	pair_session = {"action": action, "indices": [index, partner_index], "ready": {index: true, partner_index: partner.phase == "dwell"},
		"phase": "invited", "invited_at": game_seconds, "last_progress_at": game_seconds,
		"arrived_at": {}, "departed_at": {}, "speeds": {}}
	pair_metrics.invited = int(pair_metrics.invited) + 1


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
	var slots: Array = content.activities[action].approaches
	if content.activities[action].get("paired", false):
		var pair_order: int = pair_session.get("indices", []).find(index)
		return int(slots[(pair_order if pair_order >= 0 else index) % slots.size()])
	var state: Dictionary = resident_states[index]
	var recent: Array = state.recent_goal_ids
	var start: int = (int(state.visits) + index) % slots.size()
	for prefer_fresh in [true, false]:
		for offset in range(slots.size()):
			var slot_id: int = int(slots[(start + offset) % slots.size()])
			if prefer_fresh and recent.has(slot_id):
				continue
			var occupied := false
			for other_index in range(resident_states.size()):
				if other_index == index:
					continue
				var other: Dictionary = resident_states[other_index]
				if int(other.get("goal_id", -1)) == slot_id:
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
					and resident_nodes[int(index)].position.distance_to(resident_nodes[int(pair_session.leader_index)].position) < 68.0:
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
	if was_moving:
		for index in indices:
			var state: Dictionary = resident_states[int(index)]
			state.phase = "recover"
			state.remaining = 2.0
			resident_states[int(index)] = state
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


func _finish_action(index: int) -> void:
	var state: Dictionary = resident_states[index]
	var action: String = state.action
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
		resident_nodes[index].set_material_carry(true)
		work_trace_until[int(state.goal_id)] = game_seconds + 12.0
		queue_redraw()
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
	if garden_scene_completed:
		_save_game()
	resident_states[index] = state
	game_changed.emit(game_snapshot())


func _duration(action: String) -> float:
	return float(content.activities[action].duration)


func _actor_action(action: String) -> String:
	return String(content.activities[action].actor_action)


func _arrival_cue(action: String) -> String:
	return String(content.activities[action].cue)


func _build_ui() -> void:
	var ui: CanvasLayer = $UI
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
	for index in range(content.props.size()):
		var prop_id: String = content.props[index].id
		var button := Button.new()
		button.position = Vector2(30 + index * 185, 125)
		button.size = Vector2(175, 46)
		button.pressed.connect(func() -> void: place_prop(prop_id))
		ui.add_child(button)
		prop_buttons[prop_id] = button
	restoration_label.position = Vector2(900, 20)
	restoration_label.size = Vector2(510, 78)
	restoration_label.add_theme_font_size_override("font_size", 17)
	restoration_label.add_theme_color_override("font_color", Color("#624c57"))
	ui.add_child(restoration_label)
	restoration_button.position = Vector2(900, 105)
	restoration_button.size = Vector2(235, 46)
	restoration_button.add_theme_color_override("font_disabled_color", Color("#5c4c52"))
	restoration_button.pressed.connect(func() -> void: restore_shared_shade())
	ui.add_child(restoration_button)
	summary_label.position = Vector2(900, 165)
	summary_label.size = Vector2(510, 58)
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	summary_label.add_theme_font_size_override("font_size", 16)
	summary_label.add_theme_color_override("font_color", Color("#736579"))
	ui.add_child(summary_label)
	live_queue_label.position = Vector2(590, 20)
	live_queue_label.size = Vector2(290, 52)
	live_queue_label.add_theme_font_size_override("font_size", 16)
	live_queue_label.add_theme_color_override("font_color", Color("#624c57"))
	live_queue_label.visible = false
	ui.add_child(live_queue_label)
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
	album_panel.move_to_front()


func _refresh_ui() -> void:
	_refresh_live_status()
	material_label.text = "마을 재료  %d" % materials
	album_label.text = "발견한 장면  %d" % discovered_scenes.size()
	var unread_scenes := maxi(0, discovered_scenes.size() - album_seen_count)
	album_button.text = "앨범 보기 · 새 장면 %d" % unread_scenes if unread_scenes > 0 else "앨범 보기"
	if album_panel.visible:
		_refresh_album()
	summary_label.text = last_visit_report if game_seconds < summary_expires_at else ""
	summary_label.visible = not summary_label.text.is_empty()
	var available_prop_index := 0
	for prop_id in prop_buttons:
		var button: Button = prop_buttons[prop_id]
		var definition: Dictionary = prop_definitions[prop_id]
		button.visible = not placed_props.has(prop_id)
		button.position = Vector2(30 + available_prop_index * 185, 125)
		if button.visible:
			available_prop_index += 1
		button.text = "%s  %d" % [definition.title, definition.cost]
		button.disabled = save_read_only or materials < int(definition.cost)
	var costs: Array = content.restoration.stage_costs
	var unlocked: bool = IdleRestorationRules.unlocked(placed_props, discovered_scenes, content.restoration)
	restoration_button.visible = restoration_stage < costs.size()
	if restoration_stage >= costs.size():
		restoration_label.text = "공동 그늘막 · 완성"
		restoration_button.text = "함께 쉴 수 있어요"
		restoration_button.disabled = true
	else:
		var cost: int = IdleRestorationRules.next_cost(restoration_stage, content.restoration)
		if unlocked:
			restoration_label.text = "공동 그늘막 · %d/%d단계" % [restoration_stage, costs.size()]
			restoration_button.text = "재료 %d개로 한 단계 복원" % cost
		else:
			restoration_label.position = Vector2(900, 20)
			restoration_label.size = Vector2(510, 78)
			var prop_titles: Array[String] = []
			for prop_id in content.restoration.required_props:
				prop_titles.append(String(prop_definitions[String(prop_id)].title))
			var scene_titles: Array[String] = []
			for scene_id in content.restoration.required_scenes:
				scene_titles.append(String(content.scenes[String(scene_id)].title))
			restoration_label.text = "공동 그늘막 · 잠김\n%s를 놓고,\n%s를 보세요." % ["·".join(prop_titles), "·".join(scene_titles)]
			restoration_button.text = "복원 조건을 채워요"
		if unlocked:
			restoration_label.position = Vector2(900, 20)
			restoration_label.size = Vector2(510, 78)
		restoration_button.disabled = save_read_only or not unlocked or materials < cost
	var garden_unlocked := _garden_unlocked()
	var garden_top := 125 if available_prop_index == 0 else 185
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


func _toggle_album() -> void:
	album_panel.visible = not album_panel.visible
	if album_panel.visible:
		album_seen_count = discovered_scenes.size()
		_save_game()
	_refresh_ui()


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


func _draw() -> void:
	draw_texture_rect(visual_textures["ground"], Rect2(0, 0, 1440, 810), false)
	for stage_index in range(mini(restoration_stage, shade_layers.size())):
		draw_texture(shade_layers[stage_index], _point(content.activities.shared_shade.goal) - Vector2(125, 75))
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
		if visual.has("region"):
			var source: Array = visual.region
			draw_texture_rect_region(visual_textures[asset_id], destination,
				Rect2(float(source[0]), float(source[1]), float(source[2]), float(source[3])))
		else:
			draw_texture_rect(visual_textures[asset_id], destination, false)
	for slot_index in range(content.activities.work.visual_slots.size()):
		var visual_slot: Array = content.activities.work.visual_slots[slot_index]
		draw_texture_rect(visual_textures["work_weed"], Rect2(_point(visual_slot) - Vector2(45, 42), Vector2(90, 83)), false)
		var goal_id: int = int(content.activities.work.approaches[slot_index])
		if work_trace_until.has(goal_id):
			var trace_point := _point(visual_slot) + Vector2(44, 30)
			draw_line(trace_point + Vector2(-7, 0), trace_point + Vector2(3, 5), Color("#708e50"), 3.0)
			draw_line(trace_point + Vector2(0, -3), trace_point + Vector2(8, 4), Color("#708e50"), 3.0)
	for slot_id in content.activities.rest.approaches:
		var spot: Vector2 = path_graph.get_point_position(int(slot_id))
		draw_texture_rect(visual_textures["rest_mat"], Rect2(spot + Vector2(-70, -55), Vector2(150, 90)), false)
	var eat_goal := _point(content.activities.eat.goal)
	draw_texture(visual_textures["noodle_table"], eat_goal - Vector2(72, 70))
	if bool(garden_state.meal_prepared):
		draw_texture_rect(prop_textures["snack_basket"], Rect2(eat_goal + Vector2(-28, -60), Vector2(56, 42)), false)
	for prop_id in ["cushion", "snack_basket", "tidy_basket"]:
		if not placed_props.has(prop_id):
			continue
		if prop_id == "tidy_basket" and pair_action == prop_id and pair_session.get("phase", "") == "act":
			continue
		var visual: Dictionary = prop_definitions[prop_id].visual
		draw_texture_rect(prop_textures[prop_id], Rect2(_point(content.activities[prop_id].goal) - _point(visual.pivot),
			_point(visual.size)), false)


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
	materials = maxi(0, int(parsed.get("materials", 0)))
	placed_props = parsed.get("placed_props", {}) if parsed.get("placed_props", {}) is Dictionary else {}
	discovered_scenes = parsed.get("discovered_scenes", {}) if parsed.get("discovered_scenes", {}) is Dictionary else {}
	album_seen_count = clampi(int(parsed.get("album_seen_count", discovered_scenes.size())), 0, discovered_scenes.size())
	restoration_stage = clampi(int(parsed.get("restoration_stage", 0)), 0, content.restoration.stage_costs.size())
	var offline_seconds := maxi(0, int(Time.get_unix_time_from_system()) - int(parsed.get("saved_at", 0)))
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
	if not last_visit_report.is_empty():
		summary_expires_at = game_seconds + 8.0


func _save_game() -> void:
	if save_read_only:
		return
	var temporary_path := save_path + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"schema_version": SAVE_SCHEMA_VERSION,
		"materials": materials, "placed_props": placed_props,
		"discovered_scenes": discovered_scenes, "album_seen_count": album_seen_count,
		"restoration_stage": restoration_stage, "garden": garden_state,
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
