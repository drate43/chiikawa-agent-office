extends Node

# Character creation (cast, labels, badges, behavior controller) and activity assignment: state -> zone ->
# reserved action point -> route. The per-actor arrays (agents, controllers, actor_keys, agent_labels,
# agent_badges, social_effects) stay on the world because most modules share them.
const AGENT_SCENE := preload("res://scenes/mock_agent.tscn")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const BEHAVIOR_CONTROLLER := preload("res://scripts/behavior_controller.gd")
const BehaviorStyles := preload("res://scripts/behavior_styles.gd")
const AssignmentRules := preload("res://scripts/rules/assignment_rules.gd")
var world


func setup_agents() -> void:
	for index in range(world.CHARACTER_CAST.size()):
		spawn_agent(index)


func spawn_agent(index: int) -> void:
	var agent: CharacterBody2D = AGENT_SCENE.instantiate()
	var character: Dictionary = world.CHARACTER_CAST[index % world.CHARACTER_CAST.size()]
	agent.action_manifest = character.manifest
	agent.behavior_profile = character.profile
	agent.get_node("Sprite").sprite_frames = character.walk
	agent.display_scale = float(character.display_scale) if character.has("display_scale") else FrameGeometry.fit_scale(character.walk)
	agent.name = "Agent%d" % (index + 1)
	agent.position = world.ZONES["central"] + Vector2(((index % 3) - 1) * 140, 36 + floori(float(index) / 3.0) * 96)
	agent.controlled = index == 0
	world.add_child(agent)
	agent.ground_motion.connect(world.movement_dust.record_motion)
	var name_label := Label.new()
	name_label.text = String(agent.behavior_profile.display_name)
	name_label.position = Vector2(-64, -158 if agent.behavior_profile.character_id == "usagi" else -125)
	name_label.size.x = 128.0
	# Project/task titles can be long; keep the label one centered line and trim the tail.
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color("#2e4935"))
	name_label.add_theme_color_override("font_shadow_color", Color("#fff9e6"))
	name_label.add_theme_constant_override("shadow_offset_x", 1)
	name_label.add_theme_constant_override("shadow_offset_y", 1)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agent.add_child(name_label)
	world.agent_labels.append(name_label)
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
	world.agent_badges.append(badge)
	var social_effect := Label.new()
	social_effect.name = "SocialEffect"
	social_effect.position = badge.position + Vector2(0, -29)
	social_effect.size.x = 104.0
	social_effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	social_effect.add_theme_font_size_override("font_size", 15)
	social_effect.add_theme_color_override("font_color", Color("#714d83"))
	social_effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agent.add_child(social_effect)
	world.social_effects.append(social_effect)
	world.agents.append(agent)
	world.actor_keys.append(world.registry.upsert_mock(index))
	world.registry.records[world.actor_keys[-1]]["characterName"] = "%s Agent %d" % [name_label.text, index + 1]
	name_label.text = AssignmentRules.label(name_label.text, {})
	var controller = BEHAVIOR_CONTROLLER.new()
	controller.name = "BehaviorController"
	agent.add_child(controller)
	controller.setup(index, agent)
	agent.behavior_style = controller.style
	agent.move_speed = float(character.speed)
	controller.transition_requested.connect(func(activity: String) -> void: route_agent_state(index, activity))
	controller.next_action_requested.connect(func(activity: String) -> void: route_agent_state(index, activity, true))
	controller.activity_started.connect(func(activity: String, zone: String) -> void: world.staff_npcs.on_arrival(activity, zone, world.actor_keys[index]))
	controller.staged_event.connect(func(text: String) -> void: world.debug_overlay.log_staged(world.actor_keys[index], text))
	world.controllers.append(controller)


func assign_agent_state(agent_index: int, new_state: String) -> void:
	if agent_index < 0 or agent_index >= world.agents.size() or not world.STATE_ZONES.has(new_state):
		return
	if new_state not in ["idle", "unknown"] and world.social_director.social_scene.get("indices", []).has(agent_index):
		world.social_director.end_social()
	if world.guest_visitors.momonga_encounter.get("index", -1) == agent_index and new_state not in ["idle", "unknown"]:
		world.guest_visitors.end_momonga_encounter()
	if new_state != "idle":
		world.riverside.cancel_key(world.actor_keys[agent_index])
		world.district_rest.cancel_key(world.actor_keys[agent_index])
	world.controllers[agent_index].request_activity(new_state, true)


func route_agent_state(agent_index: int, new_state: String, next_point: bool = false) -> void:
	if agent_index < 0 or agent_index >= world.agents.size() or not world.STATE_ZONES.has(new_state):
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
		if zone_name in ["forest", "meadow", "battle"]:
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
	var from_id: int = world.path_graph.get_closest_point(agent.position)
	var target_id: int = world.zone_ids[zone_name]
	var route: PackedVector2Array = world.path_graph.get_point_path(from_id, target_id)
	while not route.is_empty() and route[-1].distance_to(world.ZONES[zone_name]) <= 80.0:
		route.remove_at(route.size() - 1)
	if zone_name == "meadow":
		# Enter each work row from its outer edge so occupied slots do not block the shared center path.
		var bounds: Rect2 = world.ZONE_INFO[zone_name]["bounds"]
		var lane_y: float = bounds.position.y - 20.0 if action_point.action_position.y < world.ZONES[zone_name].y else bounds.end.y + 20.0
		route = PackedVector2Array([Vector2(bounds.end.x - 15.0, lane_y), Vector2(action_point.action_position.x, lane_y)])
	route.append(action_point.action_position)
	world.controllers[agent_index].begin_navigation(new_state, zone_name, action_point, route)
	if world.mock_demo.mock_demo_phase.is_empty():
		world.status_label.text = "F1: 조작 안내 · H: 마을 보기 · 0: 배율 초기화\nAgent %d: %s → %s" % [agent_index + 1, new_state, world.ZONE_NAMES[zone_name]]


func find_action_point(zone_name: String, agent_index: int, activity: String, exclude_current: bool = false):
	var slots: Array = world.interactions[zone_name]
	if activity == "waiting_approval":
		# Request-board spots first (layout data), then any other slot of the zone.
		var board_slots: Array = []
		for slot_index in world.ZONE_INFO[zone_name].get("requestBoard", {}).get("waitSlots", []):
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
		var slot = slots[offset if (zone_name == "battle" and not exclude_current) or activity == "waiting_approval" else (agent_index + offset) % slots.size()]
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
