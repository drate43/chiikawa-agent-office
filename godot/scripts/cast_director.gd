extends Node

# Character creation (cast, labels, badges, behavior controller) and activity assignment: state -> zone ->
# reserved action point -> route. The per-actor arrays (agents, controllers, actor_keys, agent_labels,
# agent_badges, social_effects) stay on the world because most modules share them.
# Walk art lives in cast_art.gd, the reward greeting in cast_reward_greeting.gd (world.cast_greeting) and the
# home spot choice in rules/home_spot_rules.gd; the names below that forward to them are kept because
# venue_visits.gd, agent_slots.gd and many tests read them as world.cast.<name>.
const RoutePlanner := preload("res://scripts/route_planner.gd")
const RouteVarietyRules := preload("res://scripts/rules/route_variety_rules.gd")
const StrollVarietyRules := preload("res://scripts/rules/stroll_variety_rules.gd")
const AGENT_SCENE := preload("res://scenes/mock_agent.tscn")
const BEHAVIOR_CONTROLLER := preload("res://scripts/behavior_controller.gd")
const BehaviorStyles := preload("res://scripts/behavior_styles.gd")
const AssignmentRules := preload("res://scripts/rules/assignment_rules.gd")
const CastArt := preload("res://scripts/cast_art.gd")
const CastRewardGreeting := preload("res://scripts/cast_reward_greeting.gd")
const HomeSpotRules := preload("res://scripts/rules/home_spot_rules.gd")
const REWARD_GREET_LINES := CastRewardGreeting.REWARD_GREET_LINES
const REWARD_GREET_DEFAULT := CastRewardGreeting.REWARD_GREET_DEFAULT
const TURN_DONE_LINES := {"chiikawa": "후—", "hachiware": "다 했다!", "usagi": "야하!", "momonga": "흥!", "kurimanju": "하아…", "rakko": "좋아.", "shisa": "해냈어요!", "kani": "!"}
const TAP_REACT_LINES := {"chiikawa": "와아…", "hachiware": "헤헤…", "usagi": "야하!", "momonga": "봐봐!", "kurimanju": "하아…", "rakko": "흠.", "shisa": "네!", "kani": "!"}
const WALK_DIRECTION_SCALE_PATH := "res://data/walk_direction_scale.json"
const MANAGER_VISIT_ACTIVITIES := ["coding", "researching", "planning", "reviewing", "testing", "debugging"]
const FIXED_PROTAGONIST_COUNT := 3
const WALK_SCALE_PROFILES := CastArt.WALK_SCALE_PROFILES
const HOME_SPACING := HomeSpotRules.SPACING
const HOME_OVERFLOW := HomeSpotRules.OVERFLOW
var world
var requested_manager_visits := {}
var active_manager_visits := {}
var waiting_roam := {}
# agent index -> rest spot last handed out by walk_home (only counts while the actor is going to or at it).
var home_spots := {}
var roam_random := RandomNumberGenerator.new()
var reward_greeting: Dictionary:
	get: return world.cast_greeting.reward_greeting
var reward_greeting_last_s: float:
	get: return world.cast_greeting.last_s
	set(value): world.cast_greeting.last_s = value
var reward_greeting_random: RandomNumberGenerator:
	get: return world.cast_greeting.random


func _ready() -> void:
	roam_random.randomize()


func _process(delta: float) -> void:
	world.cast_greeting._process(delta)
	for index_value in waiting_roam.keys():
		var index: int = index_value
		if index < 0 or index >= world.agents.size() or (not _is_fixed_protagonist(index) and not world.live_sessions.values().has(index) and not world.orca_slots.values().has(index)):
			stop_waiting_roam(index)
			continue
		var state: Dictionary = waiting_roam[index]
		var actor: CharacterBody2D = world.agents[index]
		if state.moving and actor.route.is_empty():
			state.moving = false
			# Free Live visitors pause briefly at the rest clearing; assigned rest/sleep
			# never enters waiting_roam and keeps its controller-owned timing.
			var short_rest: bool = world.live_mode == 0 and state.get("clearing", false) and not actor.sleeping and world.ZONE_INFO.rest.bounds.has_point(actor.position)
			# Idle art is a single frame, so a Live visitor standing 12-22 s read as frozen; other Live clearings stop 6-10 s.
			var live_clearing: bool = world.live_mode == 0 and state.get("clearing", false)
			state.pause = roam_random.randf_range(4.0, 7.0) if short_rest else roam_random.randf_range(6.0, 10.0) if live_clearing else roam_random.randf_range(12.0, 22.0) if state.get("clearing", false) else roam_random.randf_range(1.5, 4.0)
		elif not state.moving:
			state.pause = maxf(0.0, float(state.pause) - delta)
			if state.pause <= 0.0:
				state.moving = _route_waiting_actor(index)
				if not state.moving:
					state.pause = 2.0
		waiting_roam[index] = state


func start_waiting_roam(index: int) -> void:
	if reward_greeting.get("index", -1) == index:
		return
	if world.world_events != null and index >= 0 and index < world.agents.size() and world.world_events.has_actor(world.agents[index]):
		return
	if index < 0 or index >= world.agents.size() or (not _is_fixed_protagonist(index) and not world.live_sessions.values().has(index) and not world.orca_slots.values().has(index)):
		return
	var key: String = world.actor_keys[index]
	if waiting_roam.has(index) or world.riverside.owns(key) or world.district_rest.owns(key):
		return
	if world.live_mode == 0:
		world.agents[index].controlled = false
	world.controllers[index].clear_assignment()
	world.controllers[index].agent_activity = "idle"
	world.controllers[index].zone_name = "hamlet"
	world.agents[index].task_state = "idle"
	waiting_roam[index] = {"moving": false, "pause": 0.0}
	waiting_roam[index].moving = _route_waiting_actor(index)


func stop_waiting_roam(index: int) -> void:
	if not waiting_roam.has(index):
		return
	waiting_roam.erase(index)
	if index < 0 or index >= world.agents.size():
		return
	var actor: CharacterBody2D = world.agents[index]
	actor.route.clear()
	actor.route_index = 0
	actor.booth_safe_stroll = false
	actor.social_destination = Vector2.INF
	actor.velocity = Vector2.ZERO


func _route_waiting_actor(index: int) -> bool:
	var actor: CharacterBody2D = world.agents[index]
	var map: RID = world.navigation_region.get_navigation_map()
	# Initial scene setup can run before the navigation map has synchronized.
	# The waiting-roam loop retries after two seconds when this returns false.
	if NavigationServer2D.map_get_iteration_id(map) == 0:
		return false
	var destinations: Array[int] = []
	# Any lane point outside the zones that show a session state (StrollVarietyRules.state_zones): a stroll
	# ending in the meadow or at the plaza would read as coding or waiting for approval.
	for point_id in world.path_graph.get_point_ids():
		var point: Vector2 = world.path_graph.get_point_position(point_id)
		# A lane point inside a booth's counter is off the mesh: the walker flipped left/right every
		# frame for ~15 s before giving up (docs/AMBIENT_MOTION_AUDIT_2026-10-31.md, 2차 수정).
		if StrollVarietyRules.stroll_point_ok(point, world.ZONE_INFO, world.STATE_ZONES) and point.distance_to(actor.global_position) > 72.0 and not (world.ambient_villagers != null and world.ambient_villagers.in_booth(point, 20.0)) and NavigationServer2D.map_get_closest_point(map, point).distance_to(point) <= 8.0:
			destinations.append(point_id)
	if destinations.is_empty() or roam_random.randf() < 0.65:
		var clearings := PackedVector2Array()
		var state_zones := StrollVarietyRules.state_zones(world.STATE_ZONES)
		for zone in world.ZONE_INFO:
			if state_zones.has(zone):
				continue
			for point: Vector2 in world.ZONE_INFO[zone].get("leisurePoints", []):
				if _roam_clearing_available(point, index):
					clearings.append(point)
		if not clearings.is_empty():
			var first := roam_random.randi_range(0, clearings.size() - 1)
			for offset in range(clearings.size()):
				var destination: Vector2 = clearings[(first + offset) % clearings.size()]
				var route: PackedVector2Array = RoutePlanner.plan_to(world.path_graph, actor.global_position, destination, RoutePlanner.stroll_seed(world, actor))
				route.append(destination)
				if _assign_stroll(actor, route):
					waiting_roam[index]["clearing"] = true
					return true
	waiting_roam[index]["clearing"] = false
	if destinations.is_empty():
		return false
	for _attempt in range(mini(8, destinations.size())):
		var target_id: int = destinations[roam_random.randi_range(0, destinations.size() - 1)]
		var destination: Vector2 = world.path_graph.get_point_position(target_id)
		var route: PackedVector2Array = RoutePlanner.plan(world.path_graph, actor.global_position, target_id, RoutePlanner.stroll_seed(world, actor))
		if route.is_empty():
			continue
		var occupied := false
		for other_index in range(world.agents.size()):
			if other_index != index and world.agents[other_index].visible and world.agents[other_index].position.distance_to(destination) < 80.0:
				occupied = true
				break
		if occupied:
			continue
		if _assign_stroll(actor, route):
			return true
	return false


# Waiting-roam stroll: per-trip pace, sideways lane offset and look-around stop (none of these on work trips).
func _assign_stroll(actor: CharacterBody2D, route: PackedVector2Array) -> bool:
	var variety: Dictionary = world.ambient_villagers.stroll_variety(actor, route) if world.ambient_villagers != null else {"route": route, "look": {}}
	if not _stroll_route_clear(actor.global_position, variety.route):
		return false
	actor.assign_task("idle", variety.route)
	actor.booth_safe_stroll = true
	actor.vary_pace()
	actor.look_around(variety.look)
	return true


func _stroll_route_clear(start: Vector2, route: PackedVector2Array) -> bool:
	if world.ambient_villagers == null:
		return true
	var previous := start
	for waypoint in route:
		var steps := maxi(1, ceili(previous.distance_to(waypoint) / 12.0))
		for step in range(1, steps + 1):
			if world.ambient_villagers.in_booth(previous.lerp(waypoint, float(step) / steps), 0.0):
				return false
		previous = waypoint
	return true


func _roam_clearing_available(point: Vector2, index: int) -> bool:
	if world.agents[index].position.distance_to(point) <= 96.0:
		return false
	var map: RID = world.navigation_region.get_navigation_map()
	if NavigationServer2D.map_get_iteration_id(map) == 0 or NavigationServer2D.map_get_closest_point(map, point).distance_to(point) > 8.0:
		return false
	if world.ambient_villagers != null and world.ambient_villagers.in_booth(point, 20.0): # same booth-wall margin as background residents
		return false
	for info in world.ZONE_INFO.values():
		for position: Vector2 in info.get("interactionPositions", []):
			if position.distance_to(point) < 68.0: return false
		for entry: Vector2 in info.get("entryPoints", []):
			if entry.distance_to(point) < 68.0: return false
	for staff in world.LAYOUT.staff:
		if staff.position.distance_to(point) < 96.0: return false
	for path in world.paths:
		for segment in range(path.size() - 1):
			if Geometry2D.get_closest_point_to_segment(point, path[segment], path[segment + 1]).distance_to(point) < 38.0: return false
	for other in world.agents:
		if other != world.agents[index] and other.visible and other.position.distance_to(point) < 96.0: return false
	return true


func setup_agents() -> void:
	for index in range(world.CHARACTER_CAST.size()):
		spawn_agent(index)
		apply_codex_pet_walk_art(index)
		set_actor_presence(index, world.live_mode == 1 or _is_fixed_protagonist(index))
		if world.live_mode == 0 and _is_fixed_protagonist(index):
			start_waiting_roam(index)


func set_actor_presence(index: int, present: bool) -> void:
	if index < 0 or index >= world.agents.size():
		return
	if world.live_mode == 1:
		stop_waiting_roam(index)
	var has_session: bool = world.live_sessions.values().has(index) or world.orca_slots.values().has(index)
	var keep_protagonist: bool = world.live_mode == 0 and _is_fixed_protagonist(index)
	world.agents[index].visible = present or keep_protagonist
	world.agents[index].set_physics_process(world.agents[index].visible)
	world.agents[index].get_node("CollisionShape2D").set_deferred("disabled", not world.agents[index].visible)
	world.controllers[index].set_process(world.agents[index].visible)
	if has_session:
		apply_codex_pet_walk_art(index)
	if not present and not keep_protagonist:
		world.agents[index].controlled = false
	elif keep_protagonist and not has_session:
		start_waiting_roam(index)
	elif present and world.live_mode == 1 and not has_session:
		world.agents[index].controlled = index == 0


func _is_fixed_protagonist(index: int) -> bool:
	return index >= 0 and index < FIXED_PROTAGONIST_COUNT


func apply_codex_pet_walk_art(index: int) -> void:
	CastArt.apply_codex_pet_walk_art(world.agents[index])


func _walk_head_width(image: Image, character_id: String) -> float:
	return CastArt.walk_head_width(image, character_id)


func _usagi_head_width(image: Image) -> float:
	return CastArt.usagi_head_width(image)


func hide_unassigned_actors() -> void:
	for index in range(world.agents.size()):
		if not world.live_sessions.values().has(index) and not world.orca_slots.values().has(index):
			if world.registry.records.get(world.actor_keys[index], {}).get("provider") == "mock":
				world.registry.records.erase(world.actor_keys[index])
			world.actor_keys[index] = ""
			set_actor_presence(index, _is_fixed_protagonist(index))


func spawn_agent(index: int) -> void:
	var agent: CharacterBody2D = AGENT_SCENE.instantiate()
	var character: Dictionary = world.CHARACTER_CAST[index % world.CHARACTER_CAST.size()]
	agent.action_manifest = character.manifest
	agent.behavior_profile = character.profile
	var sprite_frames: SpriteFrames = character.walk.duplicate(true)
	agent.get_node("Sprite").sprite_frames = sprite_frames
	var character_id := String(character.profile.character_id)
	agent.display_scale = CastArt.fit(sprite_frames, character_id)
	agent.name = "Agent%d" % (index + 1)
	agent.position = world.ZONES["central"] + Vector2(((index % 3) - 1) * 140, 36 + floori(float(index) / 3.0) * 96)
	agent.controlled = index == 0
	world.add_child(agent)
	# After _ready on purpose: placeholder action motion tracks bake the plain display_scale; the direction factor is walk/idle only.
	var direction_scales = JSON.parse_string(FileAccess.get_file_as_string(WALK_DIRECTION_SCALE_PATH))
	agent.direction_scale = direction_scales.get(character_id, {}) if direction_scales is Dictionary else {}
	agent.sprite.scale = agent._base_sprite_scale() # hidden actors skip physics, so refresh the _ready value now
	agent.sprite.position = agent._base_sprite_position()
	CastArt.pad_all_sprite_frames(agent.sprite.sprite_frames)
	agent.ground_motion.connect(world.movement_dust.record_motion)
	var name_label := Label.new()
	name_label.text = String(agent.behavior_profile.display_name)
	name_label.position = Vector2(-80, -158 if agent.behavior_profile.character_id == "usagi" else -125)
	name_label.size.x = 160.0
	# Project/task titles can be long; keep the label one centered line and trim the tail.
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", Color("#2e4935"))
	name_label.add_theme_color_override("font_shadow_color", Color("#fff9e6"))
	name_label.add_theme_constant_override("shadow_offset_x", 1)
	name_label.add_theme_constant_override("shadow_offset_y", 1)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agent.add_child(name_label)
	world.agent_labels.append(name_label)
	var badge := Label.new()
	badge.name = "TaskBadge"
	badge.position = name_label.position + Vector2(2, -55)
	badge.size.x = 156.0
	badge.size.y = 52.0
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 17)
	badge.add_theme_color_override("font_color", Color("#315940"))
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("#fff9e6", 0.94)
	badge_style.border_color = Color("#b1c6a4")
	badge_style.set_border_width_all(1)
	badge_style.set_corner_radius_all(8)
	badge.add_theme_stylebox_override("normal", badge_style)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agent.add_child(badge)
	world.agent_badges.append(badge)
	var social_effect := Label.new()
	social_effect.name = "SocialEffect"
	# Ordinary social cues stay above the task badge. Scene dialogue moves closer
	# to the speaker while the routine badge folds (overview_panel.layout_actor_labels).
	social_effect.position = badge.position + Vector2(0, -33)
	social_effect.size.x = 156.0
	social_effect.size.y = 29.0
	social_effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	social_effect.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	social_effect.add_theme_font_size_override("font_size", 18)
	social_effect.add_theme_color_override("font_color", Color("#714d83"))
	var cue_style := StyleBoxFlat.new()
	cue_style.bg_color = Color("#fff9ef", 0.96)
	cue_style.border_color = Color("#d9bdd6")
	cue_style.set_border_width_all(1)
	cue_style.set_corner_radius_all(10)
	social_effect.add_theme_stylebox_override("normal", cue_style)
	social_effect.self_modulate.a = 0.0
	social_effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agent.add_child(social_effect)
	world.social_effects.append(social_effect)
	world.agents.append(agent)
	world.actor_keys.append(world.registry.upsert_mock(index) if world.live_mode == 1 else "")
	if not world.actor_keys[-1].is_empty():
		world.registry.records[world.actor_keys[-1]]["characterName"] = "%s Agent %d" % [name_label.text, index + 1]
	name_label.text = AssignmentRules.label(name_label.text, {})
	var controller = BEHAVIOR_CONTROLLER.new()
	controller.name = "BehaviorController"
	agent.add_child(controller)
	controller.setup(index, agent)
	controller.assignment_cleared.connect(func() -> void:
		requested_manager_visits.erase(index)
		active_manager_visits.erase(index))
	agent.arrived.connect(func(_activity: String) -> void: _on_manager_arrived(index))
	agent.behavior_style = controller.style
	agent.move_speed = float(character.speed)
	controller.transition_requested.connect(func(activity: String) -> void: route_agent_state(index, activity))
	controller.next_action_requested.connect(func(activity: String) -> void: route_agent_state(index, activity, true))
	controller.activity_started.connect(func(activity: String, zone: String) -> void: world.staff_npcs.on_arrival(activity, zone, world.actor_keys[index]))
	controller.staged_event.connect(func(text: String) -> void: world.debug_overlay.log_staged(world.actor_keys[index], text))
	world.controllers.append(controller)


func assign_agent_state(agent_index: int, new_state: String, visit_manager: bool = false) -> void:
	if agent_index < 0 or agent_index >= world.agents.size() or not world.STATE_ZONES.has(new_state):
		return
	if world.world_events != null:
		world.world_events.cancel_actor(world.agents[agent_index], "activity_changed")
	if reward_greeting.get("index", -1) == agent_index:
		end_reward_greeting(false)
	world.venue_visits.release(agent_index)
	stop_waiting_roam(agent_index)
	if visit_manager and new_state in MANAGER_VISIT_ACTIVITIES and (world.controllers[agent_index].agent_activity != new_state or world.agents[agent_index].task_state == "idle"):
		requested_manager_visits[agent_index] = new_state
	if new_state not in ["idle", "unknown"] and world.social_director.social_scene.get("indices", []).has(agent_index):
		world.social_director.end_social()
	if world.guest_visitors.momonga_encounter.get("index", -1) == agent_index and new_state not in ["idle", "unknown"]:
		world.guest_visitors.end_momonga_encounter()
	if new_state != "idle":
		world.riverside.cancel_key(world.actor_keys[agent_index])
		world.district_rest.cancel_key(world.actor_keys[agent_index])
	world.controllers[agent_index].request_activity(new_state, true)


func request_manager_visit(agent_index: int, activity: String) -> void:
	if activity in MANAGER_VISIT_ACTIVITIES:
		requested_manager_visits[agent_index] = activity


func route_agent_state(agent_index: int, new_state: String, next_point: bool = false) -> void:
	if agent_index < 0 or agent_index >= world.agents.size() or not world.STATE_ZONES.has(new_state):
		return
	if world.world_events != null:
		world.world_events.cancel_actor(world.agents[agent_index], "activity_changed")
	active_manager_visits.erase(agent_index)
	var visit_requested: bool = requested_manager_visits.get(agent_index, "") == new_state
	requested_manager_visits.erase(agent_index)
	if visit_requested and not next_point and _begin_manager_visit(agent_index, new_state):
		return
	if new_state == "idle" and world.district_rest.owns(world.actor_keys[agent_index]) and world.district_rest.eligible(world.actor_keys[agent_index]):
		return
	if world.guest_visitors.momonga_encounter.get("index", -1) == agent_index:
		world.guest_visitors.end_momonga_encounter()
	world.riverside.cancel_key(world.actor_keys[agent_index])
	world.district_rest.cancel_key(world.actor_keys[agent_index])
	if new_state == "idle" and world.controllers[agent_index].foraged_items == 1 and world.district_rest._pantry_allowed(agent_index) and not world.district_rest.pantry_item:
		world.controllers[agent_index].clear_assignment()
		world.agents[agent_index].clear_reaction()
		if world.district_rest.start(world.actor_keys[agent_index]):
			return
	var agent: CharacterBody2D = world.agents[agent_index]
	var zone_name: String = world.STATE_ZONES[new_state]
	var action_point = find_action_point(zone_name, agent_index, new_state, next_point)
	if action_point == null:
		if zone_name in ["forest", "forest_marron", "meadow", "battle"]:
			world.controllers[agent_index].clear_assignment()
			agent.task_state = new_state
			world.controllers[agent_index].waiting_for_resource = true
			return
		if not next_point:
			world.controllers[agent_index].pending_activity = new_state
			world.controllers[agent_index].aggregation_remaining = 0.5
		return
	action_point.visual_offset = Vector2.ZERO
	action_point.z_index = 0
	if action_point.kind == "Weed":
		var front_action: String = agent.action_animation_for("grass_pull", "S")
		if not front_action.is_empty() and agent.sprite.sprite_frames.has_animation(front_action):
			action_point.visual_offset = action_point.action_position + Vector2(10, 2) - action_point.global_position
			action_point.z_index = 2
		action_point.queue_redraw()
	var target_id: int = world.zone_ids[zone_name]
	var route: PackedVector2Array = RoutePlanner.plan(world.path_graph, agent.position, target_id)
	# Already working in the zone: walk straight to the next slot instead of out to the entrance node and back.
	if RouteVarietyRules.inside_zone_skip(zone_name, world.ZONE_INFO[zone_name]["bounds"], agent.position):
		route = PackedVector2Array()
	while not route.is_empty() and route[-1].distance_to(world.ZONES[zone_name]) <= 80.0:
		route.remove_at(route.size() - 1)
	if zone_name == "meadow":
		# Enter each work row from its outer edge so occupied slots do not block the shared center path.
		var bounds: Rect2 = world.ZONE_INFO[zone_name]["bounds"]
		var rows_mid: float = world.ZONES[zone_name].y
		var positions: Array = world.ZONE_INFO[zone_name].get("interactionPositions", [])
		if not positions.is_empty():
			rows_mid = positions.reduce(func(total: float, point: Vector2): return total + point.y, 0.0) / positions.size()
		var lane_y: float = action_point.action_position.y + (-60.0 if action_point.action_position.y < rows_mid else 60.0)
		route.append_array(PackedVector2Array([Vector2(bounds.end.x - 15.0, lane_y), Vector2(action_point.action_position.x, lane_y)]))
	route.append(action_point.action_position)
	var deliver_weeds: bool = next_point and new_state == "coding" and world.controllers[agent_index].weed_bundle_pending
	var collection_stand: Vector2 = world.ZONES["meadow"] + Vector2(55, -35)
	if deliver_weeds:
		# The painted collection counter is a real stop between completed weeds and the next patch.
		route = PackedVector2Array([collection_stand, action_point.action_position])
	world.controllers[agent_index].begin_navigation(new_state, zone_name, action_point, route)
	if deliver_weeds:
		agent.delivery_waypoint = collection_stand
	if world.mock_demo.mock_demo_phase.is_empty():
		world.status_label.text = "F1: 조작 안내 · H: 마을 보기 · 0: 배율 초기화\nAgent %d: %s → %s" % [agent_index + 1, new_state, world.ZONE_NAMES[zone_name]]


func start_reward_return(agent_index: int) -> Vector2:
	var controller = world.controllers[agent_index]
	var actor: CharacterBody2D = world.agents[agent_index]
	if controller.action_point == null or controller.action_point.animation_state != "reward_picked":
		return Vector2.INF
	var destination := walk_home(agent_index)
	actor.set_carry_kind("reward")
	return destination


func try_reward_greeting(recipient: int, meet_at: Vector2) -> bool:
	return world.cast_greeting.try_reward_greeting(recipient, meet_at)


func end_reward_greeting(return_back: bool) -> void:
	world.cast_greeting.end_reward_greeting(return_back)


func _greeter_free(index: int) -> bool:
	return world.cast_greeting.greeter_free(index)


# The character's own hamlet home (also the reward return target); clears the assignment and walks there.
# Several sessions resting at once each get a distinct spot: own door first, then a free door, then
# beside/above a door (HOME_OVERFLOW), so naps never stack on one point.
func walk_home(agent_index: int) -> Vector2:
	var actor: CharacterBody2D = world.agents[agent_index]
	var taken: Array[Vector2] = []
	for other in home_spots:
		if other != agent_index and HomeSpotRules.spot_taken(home_spots[other], world.agents[other].route, world.agents[other].global_position):
			taken.append(home_spots[other])
	var destination := HomeSpotRules.pick(world.ZONE_INFO.hamlet.interactionPositions, agent_index, taken)
	home_spots[agent_index] = destination
	world.controllers[agent_index].clear_assignment()
	actor.assign_task("idle", _home_route(actor.position, destination, RoutePlanner.stroll_seed(world, actor)))
	actor.vary_pace()
	return destination


# Road graph to the hamlet, then the door. From inside the hamlet the mesh path goes door to door directly:
# the closest road point is north of the houses, and the detour there and back stalled walkers.
func _home_route(from: Vector2, to: Vector2, seed: int = -1) -> PackedVector2Array:
	var route := PackedVector2Array()
	if not world.ZONE_INFO.hamlet.bounds.has_point(from):
		route = RoutePlanner.plan_to(world.path_graph, from, to, seed)
	route.append(to)
	return route


func _begin_manager_visit(agent_index: int, activity: String) -> bool:
	if not world.staff_npcs.figures.has("labor_armor") or not world.ZONE_INFO.central.has("requestBoard"):
		return false
	var actor: CharacterBody2D = world.agents[agent_index]
	var board: Vector2 = world.ZONE_INFO.central.requestBoard.position
	var stand_at := board + Vector2((agent_index % 3 - 1) * 40, 40)
	var route: PackedVector2Array = RoutePlanner.plan(world.path_graph, actor.position, world.zone_ids.central)
	while not route.is_empty() and route[-1].distance_to(world.ZONES.central) <= 80.0:
		route.remove_at(route.size() - 1)
	route.append(stand_at)
	world.controllers[agent_index].begin_manager_visit(activity, route)
	active_manager_visits[agent_index] = activity
	world.debug_overlay.log_staged(world.actor_keys[agent_index], "노동 갑옷에게 가는 중 (게임 연출)")
	return true


func _on_manager_arrived(agent_index: int) -> void:
	if not active_manager_visits.has(agent_index):
		return
	var activity: String = active_manager_visits[agent_index]
	active_manager_visits.erase(agent_index)
	if world.controllers[agent_index].agent_activity != activity or world.agents[agent_index].task_state != activity:
		return
	world.agents[agent_index].face_toward(world.staff_npcs.figures.labor_armor.node.global_position)
	world.staff_npcs.gesture("labor_armor")
	world.debug_overlay.log_staged(world.actor_keys[agent_index], "노동 갑옷에게 작업표 받음 (게임 연출)")
	route_agent_state(agent_index, activity)


func find_action_point(zone_name: String, agent_index: int, activity: String, exclude_current: bool = false):
	var slots: Array = world.interactions[zone_name]
	if activity in ["waiting_approval", "completed"]:
		# Use the actual board/counter positions before overflowing to other central slots.
		var board_slots: Array = []
		var priority_slots: Array = world.ZONE_INFO[zone_name].get("requestBoard", {}).get("waitSlots", []) if activity == "waiting_approval" else world.ZONE_INFO[zone_name].get("rewardCounter", {}).get("receiveSlots", [])
		for slot_index in priority_slots:
			board_slots.append(slots[slot_index])
		for slot in slots:
			if not board_slots.has(slot):
				board_slots.append(slot)
		slots = board_slots
	if zone_name == "battle" and not exclude_current:
		# Prefer the same monster's two real positions before static training props.
		slots = [slots[0], slots[-1]] + slots.slice(1, slots.size() - 1)
	var current = world.controllers[agent_index].action_point
	if not exclude_current and current != null and slots.has(current) and current.supported_actions.has(activity) and current.reserved_by == agent_index and (current.regrow_seconds <= 0.0 or current.reservation_state == "occupied"):
		return current
	for offset in range(slots.size()):
		var slot = slots[offset if (zone_name == "battle" and not exclude_current) or activity in ["waiting_approval", "completed"] else (agent_index + offset) % slots.size()]
		if slot == current:
			continue
		if slot.reserve(agent_index, activity):
			return slot
	return null


func on_interaction_cycle(interaction_id: String) -> void:
	for controller in world.controllers:
		controller.on_interaction_cycle(interaction_id)
	for controller in world.controllers:
		if bool(BehaviorStyles.value(controller.style, "cheers_friends")) and controller.action_point != null:
			for other in world.controllers:
				if other != controller and other.action_point != null and other.action_point.interaction_id == interaction_id and controller.actor.global_position.distance_to(other.actor.global_position) < 150.0:
					controller.show_cheer()


func on_resource_available(_interaction_id: String) -> void:
	for index in range(world.controllers.size()):
		var controller = world.controllers[index]
		if controller.waiting_for_resource and controller.action_point == null and controller.agent_activity in ["coding", "researching", "debugging"] and controller.pending_activity.is_empty():
			route_agent_state(index, controller.agent_activity)


func show_turn_done(index: int) -> void:
	_play_brief_moment(index, TURN_DONE_LINES, "!", "턴 완료 한 박자 (게임 연출)")


func tap_agent(index: int) -> bool:
	if index < 0 or index >= world.agents.size():
		return false
	var actor: CharacterBody2D = world.agents[index]
	if not actor.visible or actor.sleeping:
		return false
	if world.world_events != null and not world.world_events.active.is_empty():
		for participant in world.world_events.active.get("participants", []):
			if participant.actor == actor:
				return false
	actor.face_toward(actor.global_position + Vector2(0, 32))
	if actor.task_state != "idle":
		world.debug_overlay.log_staged(world.actor_keys[index], "캐릭터 터치 시선 반응 (게임 연출)")
		return true
	return _play_brief_moment(index, TAP_REACT_LINES, "!", "캐릭터 터치 반응 (게임 연출)")


func _play_brief_moment(index: int, lines: Dictionary, default_line: String, staged_note: String) -> bool:
	if index < 0 or index >= world.agents.size() or index >= world.social_effects.size():
		return false
	var actor: CharacterBody2D = world.agents[index]
	if not actor.visible or actor.sleeping or not world.social_effects[index].text.is_empty():
		return false
	if world.world_events != null and not world.world_events.active.is_empty():
		for participant in world.world_events.active.get("participants", []):
			if participant.actor == actor:
				return false
	var character_id := String(actor.behavior_profile.character_id) if actor.behavior_profile != null else ""
	var line := String(lines.get(character_id, default_line))
	world.social_effects[index].text = line
	var style: String = world.controllers[index].style
	var tween: Tween = world.create_tween()
	tween.tween_property(actor, "social_lift", float(BehaviorStyles.value(style, "social_lift")), float(BehaviorStyles.value(style, "social_lift_seconds")))
	tween.tween_property(actor, "social_lift", 0.0, 0.25)
	tween.tween_interval(1.0)
	tween.tween_callback(func() -> void:
		if is_instance_valid(world) and index < world.social_effects.size() and world.social_effects[index].text == line:
			world.social_effects[index].text = "")
	world.debug_overlay.log_staged(world.actor_keys[index], staged_note)
	return true
