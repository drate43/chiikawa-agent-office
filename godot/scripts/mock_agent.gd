extends CharacterBody2D

signal arrived(new_state: String)
signal navigation_failed
signal ground_motion(actor: Node2D, before: Vector2, after: Vector2, delta: float)
signal delivery_reached

# Cast actor node: route following and sidestepping, clip choice and sprite poses, action point binding.
# Decisions live in rules/steering_rules.gd and rules/actor_pose_rules.gd; overlays and fallback motion
# tracks are drawn and built by agent_art.gd. The public names below stay here for callers and tests.
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const ActionClips := preload("res://scripts/action_clips.gd")
const BehaviorStyles := preload("res://scripts/behavior_styles.gd")
const SteeringRules := preload("res://scripts/rules/steering_rules.gd")
const ActorPoseRules := preload("res://scripts/rules/actor_pose_rules.gd")
const AgentArt := preload("res://scripts/agent_art.gd")
const GatheringVarietyRules := preload("res://scripts/rules/gathering_variety_rules.gd")
const RestVarietyRules := preload("res://scripts/rules/rest_variety_rules.gd")
const DIRECTIONS := SteeringRules.DIRECTIONS
const BASE_SPRITE_POSITION := FrameGeometry.SPRITE_OFFSET + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
const IDLE_ASSET_DIR := "res://assets/candidates/chiikawa_user_sheet/"
const GRASS_PULL_PREVIEW := "grass_pull_N_preview"
const GRASS_PULL_FINAL := "grass_pull_N"
const RAKKO_REST_COFFEE := "rakko_rest_coffee"
const ACTION_MARKERS := AgentArt.ACTION_MARKERS
const UNIQUE_POSES := {
	"grass_pull_hard": [Vector2(0, -12), -0.17, 0.11],
	"waking_up": [Vector2(0, -11), 0.09, 0.08],
	"chiikawa_unique_01": [Vector2(-3, 3), -0.07, 0.04],
	"chiikawa_unique_02": [Vector2(-8, 2), -0.10, 0.03],
	"chiikawa_unique_03": [Vector2(0, -7), -0.03, 0.02],
	"hachiware_unique_01": [Vector2(5, -5), 0.10, 0.05],
	"hachiware_unique_02": [Vector2(8, -4), 0.16, 0.03],
	"hachiware_unique_03": [Vector2(0, -16), 0.08, 0.07],
	"usagi_unique_01": [Vector2(7, -13), -0.14, 0.07],
	"usagi_unique_02": [Vector2(18, -8), 0.20, 0.06],
	"usagi_unique_03": [Vector2(0, -25), -0.12, 0.10],
}
const UNIQUE_SECONDS := 0.7

@export var move_speed := 125.0
var pace := 1.0 # per-trip stroll speed factor (0.92-1.08); work trips stay 1.0
@export var action_manifest: Resource
@export var behavior_profile: Resource

var display_scale := 1.0 # set from CHARACTER_CAST before _ready
var direction_scale := {} # walk/idle only: direction suffix -> factor from data/walk_direction_scale.json
var controlled := false
var manual_input_suspended := false
var task_state := "idle"
var route := PackedVector2Array()
var route_index := 0
var booth_safe_stroll := false # only CastDirector waiting-roam routes use painted-booth avoidance
var facing := "S"
var action_clock := 0.0
var behavior_style := "cautious"
var reaction_kind := ""
var clips # ActionClips of this character (contract clips); empty when none are delivered
var reaction_clip := ""
var reaction_clip_minimum := 0.0
var stalled_seconds := 0.0
var repath_attempts := 0
var progress_waypoint := Vector2.INF
var progress_distance := INF
var yield_target := Vector2.INF
var yield_pass_target := Vector2.INF
var yield_seconds := 0.0
var active_action_point: Node2D
var active_action_type := ""
var hunting_weapon_visual: Node2D
var gathering_visual: Node2D
var last_action_marker := ""
var grass_animation := GRASS_PULL_PREVIEW
var social_destination := Vector2.INF
var social_lift := 0.0
var unique_action := ""
var unique_action_remaining := 0.0
var unique_action_duration := UNIQUE_SECONDS
var last_unique_action := ""
var sleeping := false
var grass_work_visits := 0
var carry_kind := ""
var carry_transfer_remaining := 0.0
var carry_visual: Node2D
var delivery_waypoint := Vector2.INF
var delivery_pause_remaining := 0.0
var look_index := -1 # stroll only (look_around): stop and look aside on reaching this waypoint; assign_task clears it
var look_seconds := 0.0
var look_remaining := 0.0
var gather_plan := {} # forest bush visit only (vary_gathering): one optional gesture; bind_action_point clears it
var gather_clock := 0.0
var gather_gesture := {}
var rest_plan := {} # idle RestSpot visit only (vary_resting): one optional gesture; bind_action_point clears it
var rest_clock := 0.0
var rest_gesture := {}
var rest_partner: Node2D
var rest_mark := ""
var rest_used := false # this visit's one gesture (own or a hum reply) has played

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var action_motion: AnimationPlayer = $ActionMotion
@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D


func _ready() -> void:
	# Top-down contacts are walls, never moving platforms that carry other actors.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("village_agents")
	_build_action_motions()
	sprite.sprite_frames = sprite.sprite_frames.duplicate(true)
	var character_id: String = behavior_profile.character_id if behavior_profile != null else action_manifest.character_id if action_manifest != null else ""
	clips = ActionClips.new(character_id)
	clips.merge_into(sprite.sprite_frames)
	if character_id == "rakko":
		# Reuse the existing 160 px local candidate without altering its source frames.
		var coffee_sheet: Texture2D = load("res://assets/candidates/ambient_rakko_coffee_20261029/sheet.png")
		if coffee_sheet != null:
			clips.display_scales[RAKKO_REST_COFFEE] = 1.05
			sprite.sprite_frames.add_animation(RAKKO_REST_COFFEE)
			sprite.sprite_frames.set_animation_speed(RAKKO_REST_COFFEE, 2.5)
			sprite.sprite_frames.set_animation_loop(RAKKO_REST_COFFEE, true)
			for frame in range(4):
				var frame_texture := AtlasTexture.new()
				frame_texture.atlas = coffee_sheet
				frame_texture.region = Rect2(frame * 160, 0, 160, 160)
				sprite.sprite_frames.add_frame(RAKKO_REST_COFFEE, frame_texture)
	for direction in DIRECTIONS:
		var animation: String = "idle_" + direction
		if sprite.sprite_frames.has_animation(animation):
			continue
		var texture: Texture2D = load(IDLE_ASSET_DIR + animation + ".png")
		sprite.sprite_frames.add_animation(animation)
		sprite.sprite_frames.add_frame(animation, texture)
	var loaded_grass := false
	if action_manifest != null and action_manifest.action_frames != null:
		var loaded_animations := {}
		for action_key in action_manifest.animations:
			var animation_name: String = String(action_manifest.animations[action_key])
			if loaded_animations.has(animation_name) or not action_manifest.action_frames.has_animation(animation_name):
				continue
			loaded_animations[animation_name] = true
			if not sprite.sprite_frames.has_animation(animation_name):
				sprite.sprite_frames.add_animation(animation_name)
			for frame in range(action_manifest.action_frames.get_frame_count(animation_name)):
				sprite.sprite_frames.add_frame(animation_name, action_manifest.action_frames.get_frame_texture(animation_name, frame))
		var candidate_grass := action_animation_for("grass_pull", "N")
		if not candidate_grass.is_empty() and sprite.sprite_frames.has_animation(candidate_grass) and sprite.sprite_frames.get_frame_count(candidate_grass) >= 4:
			grass_animation = candidate_grass
			loaded_grass = true
	if not loaded_grass:
		# Temporary motion uses the existing rear pose until reviewed action art is supplied.
		sprite.sprite_frames.add_animation(GRASS_PULL_PREVIEW)
		var rear_pose: Texture2D = sprite.sprite_frames.get_frame_texture("idle_N", 0)
		for _frame in range(4):
			sprite.sprite_frames.add_frame(GRASS_PULL_PREVIEW, rear_pose)
	sprite.animation_changed.connect(_on_sprite_animation_changed)
	sprite.position = _base_sprite_position()
	sprite.scale = _base_sprite_scale()
	sprite.play("idle_" + facing)
	hunting_weapon_visual = Node2D.new()
	hunting_weapon_visual.name = "HuntingWeapon"
	hunting_weapon_visual.z_index = 1
	add_child(hunting_weapon_visual)
	hunting_weapon_visual.draw.connect(func() -> void: AgentArt.draw_weapon(hunting_weapon_visual, hunting_weapon_pose()))
	gathering_visual = Node2D.new()
	gathering_visual.name = "GatheringVisual"
	gathering_visual.z_index = 2
	add_child(gathering_visual)
	gathering_visual.draw.connect(_draw_gathering_visual)
	carry_visual = Node2D.new()
	carry_visual.name = "TravelProp"
	carry_visual.z_index = 0
	add_child(carry_visual)
	carry_visual.draw.connect(_draw_travel_prop)


func set_carry_kind(kind: String) -> void:
	if carry_transfer_remaining > 0.0 and kind.is_empty():
		return
	if carry_kind == kind:
		return
	carry_kind = kind
	carry_visual.queue_redraw()


func begin_carry_transfer() -> void:
	if carry_kind.is_empty():
		return
	carry_transfer_remaining = 0.4
	carry_visual.queue_redraw()


func bind_action_point(point: Node2D, action_type: String = "") -> void:
	_stop_action_motion()
	if point != null and point != active_action_point and action_type == "grass_pull" and point.kind == "Weed":
		grass_work_visits += 1
	if point == null:
		sleeping = false
	unique_action = ""
	unique_action_remaining = 0.0
	if String(sprite.animation).begins_with("clip_"):
		sprite.play("idle_" + facing) # a finished once-clip must restart on the next visit
	if active_action_point != null and active_action_point.action_marker.is_connected(_on_action_marker):
		active_action_point.action_marker.disconnect(_on_action_marker)
	if active_action_point != null:
		if active_action_point.has_method("has_embedded_furniture"):
			active_action_point.furniture_actor = null
		active_action_point.queue_redraw()
	active_action_point = point
	active_action_type = action_type if point != null else ""
	gather_plan = {}
	gather_clock = 0.0
	gather_gesture = {}
	rest_plan = {}
	rest_clock = 0.0
	rest_gesture = {}
	rest_partner = null
	rest_used = false
	last_action_marker = ""
	if active_action_point != null:
		if active_action_point.has_method("has_embedded_furniture"):
			active_action_point.furniture_actor = self
		active_action_point.action_marker.connect(_on_action_marker)
		active_action_point.queue_redraw()
	elif sprite.animation == grass_animation:
		sprite.play("idle_" + facing)
		sprite.position = _base_sprite_position()
	queue_redraw()


func _on_sprite_animation_changed() -> void:
	if is_instance_valid(active_action_point):
		active_action_point.queue_redraw()


func action_animation_for(action_type: String, direction: String) -> String:
	if action_type == "resting" and behavior_profile != null and behavior_profile.character_id == "rakko" and sprite.sprite_frames.has_animation(RAKKO_REST_COFFEE):
		return RAKKO_REST_COFFEE
	if action_type == "gathering" and active_action_point != null and active_action_point.kind == "MarronPatch":
		# Existing gathering clips depict berries. Until a sourced marron pose exists, use a neutral body and the game-drawn pickup prop.
		return "idle_E" if sprite.sprite_frames.has_animation("idle_E") else "idle_S"
	var variant := String(behavior_profile.behavior_variants.get(action_type, "")) if behavior_profile != null else ""
	var props: Array[String] = []
	if active_action_point != null:
		props.append(String(active_action_point.kind))
	var clip: String = clips.animation_for(action_type, direction, variant, props)
	if not clip.is_empty():
		return clip
	if action_manifest == null:
		return ""
	variant = action_type
	if behavior_profile != null:
		if behavior_profile.character_id != action_manifest.character_id:
			return ""
		variant = String(behavior_profile.behavior_variants.get(action_type, action_type))
	var animation_name: String = action_manifest.animation_for(variant, direction)
	if behavior_profile != null and not behavior_profile.available_animations.has(animation_name):
		return ""
	return animation_name


# Playing clip for the debug overlay: only animations loaded from a manifest count as contract clips.
func clip_status() -> Dictionary:
	var id := String(sprite.animation)
	var contract: bool = clips.has_animation(id)
	var provenance: Dictionary = clips.clip_provenance(id)
	if not contract and action_motion.is_playing():
		id += " + " + String(action_motion.current_animation)
	return {"id": id, "contract": contract, "canon_status": provenance.canon_status,
		"approval_status": provenance.approval_status}


func clip_minimum_duration(animation: String) -> float:
	return clips.minimum_duration(animation)


func clip_interrupt_priority(animation: String) -> int:
	return clips.interrupt_priority(animation)


func _on_action_marker(interaction_id: String, marker: String) -> void:
	if active_action_point != null and active_action_point.interaction_id == interaction_id:
		last_action_marker = marker
		if marker == "contact" and active_action_type == "grass_pull" and active_action_point.kind == "Weed" and behavior_profile != null:
			play_unique_action("grass_pull_hard" if grass_work_visits % 2 == 0 else String(behavior_profile.character_id) + "_unique_01")
		if unique_action == "" and active_action_point.animation_state == "working" and active_action_type in ["hunting", "studying", "exam"] and velocity.length_squared() <= 1.0:
			_play_action_motion()
		queue_redraw()


func assign_task(new_state: String, new_route: PackedVector2Array) -> void:
	delivery_waypoint = Vector2.INF
	delivery_pause_remaining = 0.0
	social_destination = Vector2.INF
	task_state = new_state
	route = new_route
	route_index = 0
	booth_safe_stroll = false
	pace = 1.0
	look_index = -1
	look_remaining = 0.0
	stalled_seconds = 0.0
	repath_attempts = 0
	progress_waypoint = Vector2.INF
	progress_distance = INF
	yield_target = Vector2.INF
	yield_pass_target = Vector2.INF
	yield_seconds = 0.0
	if route.is_empty():
		_arrive()
	else:
		navigation_agent.target_position = route[0]



# Opt-in for strolls and walks home only; scripted walks (event steps, guests, venues) keep the speed their own timeouts were tuned for.
func vary_pace() -> void:
	var trips := int(get_meta("pace_trips", 0))
	set_meta("pace_trips", trips + 1)
	pace = 1.0 + float((hash([String(name), trips]) & 0x7fffffff) % 17 - 8) / 100.0

# Opt-in for strolls only: StrollVarietyRules.look_pause ({"index", "seconds"} or {}). Call after assign_task.
func look_around(look: Dictionary) -> void:
	look_index = int(look.get("index", -1))
	look_seconds = float(look.get("seconds", 0.0))


# Opt-in for forest gathering only: GatheringVarietyRules.plan ({"kind", "start", "seconds"} or {}). Call after bind_action_point.
func vary_gathering(visit_plan: Dictionary) -> void:
	gather_plan = visit_plan
	gather_clock = 0.0


# Opt-in for idle rest only: RestVarietyRules.plan ({"kind", "start", "seconds"} or {}). Call after bind_action_point.
func vary_resting(visit_plan: Dictionary) -> void:
	rest_plan = visit_plan
	rest_clock = 0.0


func _physics_process(delta: float) -> void:
	delivery_pause_remaining = maxf(0.0, delivery_pause_remaining - delta)
	look_remaining = maxf(0.0, look_remaining - delta)
	if carry_transfer_remaining > 0.0:
		carry_transfer_remaining = maxf(0.0, carry_transfer_remaining - delta)
		if carry_transfer_remaining == 0.0:
			carry_kind = ""
		carry_visual.queue_redraw()
	if unique_action_remaining > 0.0:
		unique_action_remaining = maxf(0.0, unique_action_remaining - delta)
		if unique_action_remaining == 0.0:
			unique_action = ""
	var manual_direction := Vector2.ZERO
	if controlled and not manual_input_suspended:
		manual_direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if manual_direction != Vector2.ZERO:
		social_destination = Vector2.INF
		route.clear()
		route_index = 0
		task_state = "idle"
		velocity = manual_direction * move_speed
	elif route_index < route.size():
		var waypoint: Vector2 = route[route_index]
		var reach_radius := SteeringRules.waypoint_radius(waypoint == delivery_waypoint, route_index >= route.size() - 1)
		var ambient = get_parent().get("ambient_villagers") if booth_safe_stroll and get_parent() != null else null
		if ambient != null and route_index < route.size() - 1 and ambient.in_booth(waypoint, SteeringRules.PASS_RADIUS):
			reach_radius = SteeringRules.BOOTH_PASS_RADIUS
		if global_position.distance_to(waypoint) <= reach_radius:
			if waypoint == delivery_waypoint:
				delivery_waypoint = Vector2.INF
				delivery_pause_remaining = 0.4
				delivery_reached.emit()
			if route_index == look_index and route_index < route.size() - 1:
				look_index = -1
				look_remaining = look_seconds
				var aside := global_position.direction_to(route[route_index + 1]).orthogonal()
				facing = SteeringRules.facing_for(aside if int(look_seconds * 10.0) % 2 == 0 else -aside)
			route_index += 1
			if route_index >= route.size():
				_arrive()
			else:
				navigation_agent.target_position = route[route_index]
		if route_index < route.size():
			if yield_target != Vector2.INF and global_position.distance_to(yield_target) < SteeringRules.YIELD_REACHED:
				yield_target = yield_pass_target
				yield_pass_target = Vector2.INF
				yield_seconds = 0.0
				navigation_agent.target_position = yield_target if yield_target != Vector2.INF else route[route_index]
			var next_position := navigation_agent.get_next_path_position()
			velocity = global_position.direction_to(next_position) * move_speed * pace
		else:
			velocity = Vector2.ZERO
	elif social_destination != Vector2.INF and task_state == "idle":
		if global_position.distance_to(social_destination) > 8.0:
			velocity = global_position.direction_to(social_destination) * move_speed * 0.65
		else:
			social_destination = Vector2.INF
			velocity = Vector2.ZERO
	else:
		velocity = Vector2.ZERO
	if delivery_pause_remaining > 0.0 or (look_remaining > 0.0 and route_index < route.size()):
		velocity = Vector2.ZERO

	if route_index < route.size() and yield_target == Vector2.INF and velocity.length_squared() > 1.0:
		for other in get_tree().get_nodes_in_group("village_agents"):
			if other == self or other.route.is_empty() or other.get_instance_id() >= get_instance_id():
				continue
			var side_offset := SteeringRules.head_on_offset(velocity, other.velocity, other.global_position - global_position)
			if side_offset == Vector2.ZERO:
				continue
			if _begin_yield(other, velocity.normalized(), side_offset):
				velocity = global_position.direction_to(navigation_agent.get_next_path_position()) * move_speed
				break

	var ground_before := global_position
	if velocity != Vector2.ZERO:
		# The navigation mesh runs beneath painted shop booths; a crowded stroll can
		# resume its route from a sidestep and cut a booth corner between waypoints.
		var booth_guard = get_parent().get("ambient_villagers") if booth_safe_stroll and route_index < route.size() and get_parent() != null else null
		if booth_guard != null and booth_guard.in_booth(global_position + velocity * delta, 0.0):
			velocity = Vector2.ZERO
		else:
			move_and_slide()
			if booth_guard != null and booth_guard.in_booth(global_position, 0.0):
				global_position = ground_before
				velocity = Vector2.ZERO
	ground_motion.emit(self, ground_before, global_position, delta)
	if route_index < route.size() and manual_direction == Vector2.ZERO:
		var waypoint: Vector2 = route[route_index]
		var distance := global_position.distance_to(waypoint)
		if yield_target != Vector2.INF:
			yield_seconds += delta
			if yield_seconds > SteeringRules.YIELD_TIMEOUT:
				yield_target = Vector2.INF
				yield_pass_target = Vector2.INF
				navigation_agent.target_position = waypoint
				progress_distance = distance
				stalled_seconds = 0.0
		elif look_remaining > 0.0:
			stalled_seconds = 0.0 # a chosen look-around stop is not a stall
		elif SteeringRules.made_progress(waypoint, distance, progress_waypoint, progress_distance):
			progress_waypoint = waypoint
			progress_distance = distance
			stalled_seconds = 0.0
		else:
			stalled_seconds += delta
		if stalled_seconds > SteeringRules.STALL_SECONDS:
			stalled_seconds = 0.0
			progress_distance = distance
			repath_attempts += 1
			var blocking_agent: CharacterBody2D
			var direction := global_position.direction_to(waypoint)
			for other in get_tree().get_nodes_in_group("village_agents"):
				if other == self or (not other.route.is_empty() and other.get_instance_id() >= get_instance_id()):
					continue
				if SteeringRules.blocks_path(other.global_position - global_position, direction):
					blocking_agent = other
					break
			if blocking_agent != null:
				_begin_yield(blocking_agent, direction, SteeringRules.stall_offset(direction, repath_attempts))
			if repath_attempts <= SteeringRules.MAX_REPATHS:
				navigation_agent.target_position = yield_target if yield_target != Vector2.INF else route[route_index]
			else:
				route.clear()
				yield_target = Vector2.INF
				yield_pass_target = Vector2.INF
				task_state = "idle"
				velocity = Vector2.ZERO
				navigation_failed.emit()
	if velocity.length_squared() > 1.0:
		_stop_action_motion()
		sprite.rotation = 0.0
		facing = SteeringRules.facing_for(velocity)
		var animation := "walk_" + facing
		if sprite.sprite_frames.has_animation(animation):
			if sprite.animation != animation or not sprite.is_playing():
				sprite.play(animation)
			sprite.speed_scale = pace
		else:
			sprite.play("idle_" + facing if sprite.sprite_frames.has_animation("idle_" + facing) else "idle_S")
		sprite.position = _base_sprite_position()
		sprite.scale = _base_sprite_scale()
	else:
		sprite.speed_scale = 1.0 # the stroll pace only applies to the walk clip
		gather_gesture = _gathering_gesture(delta)
		rest_gesture = _rest_gesture(delta)
		var mark := RestVarietyRules.mark(rest_gesture.get("kind", ""), rest_gesture.get("t", 0.0))
		if mark != rest_mark:
			rest_mark = mark
			queue_redraw()
		if unique_action != "":
			_play_unique_action_pose()
		elif sleeping:
			_play_sleep_pose()
		elif reaction_clip != "":
			_stop_action_motion()
			if sprite.animation != reaction_clip:
				sprite.play(reaction_clip)
			sprite.position = _base_sprite_position()
			sprite.scale = _base_sprite_scale()
			sprite.rotation = 0.0
			action_clock += delta
			var response := two_pose_reaction_motion(reaction_clip, reaction_kind, action_clock)
			if not response.is_empty():
				sprite.position += response.position
				sprite.rotation = response.rotation
		elif not gather_gesture.is_empty():
			_play_gathering_gesture()
		elif not rest_gesture.is_empty():
			_play_rest_gesture()
		elif task_state == "unknown" and not clips.animation_for("idle", facing).is_empty():
			_stop_action_motion()
			var neutral_clip: String = clips.animation_for("idle", facing)
			if sprite.animation != neutral_clip or (not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(neutral_clip)):
				sprite.play(neutral_clip)
			sprite.position = _base_sprite_position()
			sprite.scale = _base_sprite_scale()
			sprite.rotation = 0.0
			action_clock += delta
			var neutral_motion := two_pose_reaction_motion(neutral_clip, "idle", action_clock)
			if not neutral_motion.is_empty():
				sprite.position += neutral_motion.position
				sprite.rotation = neutral_motion.rotation
		elif task_state == "coding" and clips.animation_for("grass_pull", facing).is_empty() and active_action_point != null and active_action_point.kind == "Weed" and active_action_point.animation_state == "working" and facing == "N":
			_stop_action_motion()
			_play_grass_pull_preview()
		else:
			var action_animation := action_animation_for(active_action_type, facing)
			var working: bool = active_action_point != null and active_action_point.animation_state == "working"
			if working and not action_animation.is_empty() and sprite.sprite_frames.has_animation(action_animation):
				# Authored clips carry their own motion and scale. The fallback tracks were
				# built before clips loaded and would overwrite their scale and foot pivot.
				var fallback_pull: bool = active_action_type == "grass_pull" and facing == "S" and not clips.frames.has_animation(action_animation)
				if fallback_pull:
					_play_action_motion()
				else:
					_stop_action_motion()
				if sprite.animation != action_animation or (not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(action_animation)):
					sprite.play(action_animation)
				if not fallback_pull:
					sprite.position = _base_sprite_position()
					sprite.scale = _base_sprite_scale()
					sprite.rotation = 0.0
					if active_action_type == "gathering":
						action_clock += delta
						var gathering_phase := fmod(action_clock, ActorPoseRules.GATHER_CYCLE) / ActorPoseRules.GATHER_CYCLE
						var direction := ActorPoseRules.side_toward(active_action_point.global_position.x - global_position.x)
						var lean := sin(clampf(gathering_phase / 0.5, 0.0, 1.0) * PI)
						sprite.position.x += direction * lean * 3.0
						sprite.rotation = direction * lean * 0.035
					elif active_action_type in ["hunting", "exam", "receive_reward"]:
						var staged := two_pose_action_motion(action_animation, active_action_point.motion_phase)
						if not staged.is_empty():
							sprite.position += staged.position
							sprite.rotation = staged.rotation
					elif active_action_type == "sticker_work" and behavior_profile != null and behavior_profile.character_id == "rakko":
						# The temporary mentor picture also serves review. A separate reach-and-place
						# beat follows the desk's sticker cycle until a reviewed pose exists.
						var reach := sin(active_action_point.motion_phase * PI)
						sprite.position += Vector2(4.0 * reach, 2.0 * reach)
						sprite.rotation = -0.07 * reach
			else:
				var idle_animation := "idle_" + facing
				if sprite.animation != idle_animation or not sprite.is_playing():
					sprite.play(idle_animation if sprite.sprite_frames.has_animation(idle_animation) else "idle_S")
				if working and active_action_type in ["hunting", "studying", "exam"]:
					_play_action_motion()
				else:
					_stop_action_motion()
					_play_placeholder_action(delta)
			if working and task_state == "idle" and active_action_type == "resting" and active_action_point.kind == "RestSpot" and not active_action_point.food_visible:
				var breath := sin(active_action_point.motion_phase * TAU)
				sprite.position = _base_sprite_position() + Vector2(0, -2.5 * (breath + 1.0) * 0.5)
				sprite.rotation = breath * 0.025
	if not carry_kind.is_empty():
		carry_visual.queue_redraw()
	gathering_visual.queue_redraw()


func _begin_yield(other: CharacterBody2D, direction: Vector2, side_offset: Vector2) -> bool:
	# A lateral escape must fit the physical body; follow the navigation mesh
	# for the passing leg instead of driving straight through static props.
	for offset in [side_offset, -side_offset]:
		var original_mask := collision_mask
		collision_mask &= ~2 # Only static props constrain the escape corridor; actors can move away.
		var blocked := test_move(global_transform, offset)
		collision_mask = original_mask
		if blocked:
			continue
		var map := navigation_agent.get_navigation_map()
		var candidate := NavigationServer2D.map_get_closest_point(map, global_position + offset)
		if candidate.distance_to(global_position + offset) > SteeringRules.SNAP_TOLERANCE:
			continue
		var pass_target := NavigationServer2D.map_get_closest_point(map, other.global_position + direction * SteeringRules.PASS_AHEAD + offset)
		var ambient = get_parent().get("ambient_villagers") if get_parent() != null else null
		if ambient != null and SteeringRules.sidestep_enters_booth(global_position, candidate, pass_target, Callable(ambient, "in_booth"), route[route_index] if booth_safe_stroll and route_index < route.size() else Vector2.INF):
			continue
		yield_target = candidate
		yield_pass_target = pass_target
		yield_seconds = 0.0
		navigation_agent.target_position = yield_target
		return true
	return false


func _play_grass_pull_preview() -> void:
	var phase: float = active_action_point.motion_phase
	var frame_index := 0 if phase < 0.12 else 1 if phase < 0.32 else 2 if phase < 0.8 else 3
	if sprite.animation != grass_animation:
		sprite.play(grass_animation, 0.0)
	sprite.set_frame_and_progress(frame_index, 0.0)
	var offset_y := (1.0 if frame_index == 1 else -4.0 if frame_index == 2 else -2.0 if frame_index == 3 else 0.0) + float(BehaviorStyles.value(behavior_style, "grass_pull_preview_offset_y")[frame_index])
	sprite.position = _base_sprite_position() + Vector2(0, offset_y)
	sprite.scale = _base_sprite_scale()
	sprite.rotation = float(BehaviorStyles.value(behavior_style, "grass_pull_preview_rotation")) if frame_index == 2 else 0.0


func two_pose_action_motion(animation: String, phase: float) -> Dictionary:
	var frame_count := sprite.sprite_frames.get_frame_count(animation) if sprite.sprite_frames.has_animation(animation) else 0
	var target_dx: float = active_action_point.global_position.x - global_position.x if active_action_point != null else 0.0
	return ActorPoseRules.action_motion(active_action_type, _character_id(), frame_count, target_dx, phase)


func _character_id() -> String:
	return String(behavior_profile.character_id) if behavior_profile != null else ""


func _arrive() -> void:
	route.clear()
	route_index = 0
	booth_safe_stroll = false
	velocity = Vector2.ZERO
	action_clock = 0.0
	arrived.emit(task_state)


func face_toward(target: Vector2) -> void:
	var direction := global_position.direction_to(target)
	if direction.length_squared() < 0.001:
		return
	facing = SteeringRules.facing_for(direction)


func show_reaction(kind: String) -> void:
	reaction_kind = kind
	reaction_clip = clips.reaction_animation(kind, facing)
	reaction_clip_minimum = clips.minimum_duration(reaction_clip)
	action_clock = 0.0
	queue_redraw()


func two_pose_reaction_motion(animation: String, kind: String, elapsed: float) -> Dictionary:
	return ActorPoseRules.reaction_motion(animation, kind, elapsed, _character_id())


func play_unique_action(action_id: String) -> void:
	if not UNIQUE_POSES.has(action_id) or behavior_profile == null:
		return
	if action_id not in ["grass_pull_hard", "waking_up"] and not action_id.begins_with(String(behavior_profile.character_id) + "_"):
		return
	if velocity.length_squared() > 1.0 or not route.is_empty():
		return
	var props: Array[String] = []
	if active_action_point != null:
		props.append(String(active_action_point.kind))
	var incoming_clip: String = clips.animation_for(action_id, facing, "", props)
	var current_clip: String = clips.animation_for(unique_action, facing, "", props) if unique_action != "" else ""
	if unique_action_remaining > 0.0 and clips.interrupt_priority(incoming_clip) < clips.interrupt_priority(current_clip):
		return
	unique_action = action_id
	last_unique_action = action_id
	var base_seconds := 0.4 if action_id == "grass_pull_hard" or action_id.ends_with("_unique_01") else UNIQUE_SECONDS
	unique_action_duration = maxf(base_seconds, clips.minimum_duration(incoming_clip))
	unique_action_remaining = unique_action_duration
	_stop_action_motion()


func set_sleeping(value: bool) -> void:
	sleeping = value
	if sleeping:
		unique_action = ""
		unique_action_remaining = 0.0
		_stop_action_motion()


func _play_sleep_pose() -> void:
	var clip: String = clips.animation_for("sleeping", facing)
	if not clip.is_empty() and sprite.sprite_frames.has_animation(clip):
		if sprite.animation != clip:
			sprite.play(clip)
		# 1-frame art: breathe by bobbing position only (test_sleep_context_art guards scale against stretching)
		var breath := sin(Time.get_ticks_msec() / 1000.0 * TAU / 4.0 + float(get_instance_id() % 7))
		sprite.position = _base_sprite_position() + Vector2(0, -0.6 * (breath + 1.0))
		sprite.scale = _base_sprite_scale()
		# Now and then (one second in every nine) turn over a little; looks only, the sleep state is unchanged.
		var turn := fposmod(Time.get_ticks_msec() / 1000.0 + float(get_instance_id() % 9), 9.0)
		sprite.rotation = sin(turn * PI) * 0.05 if turn < 1.0 else 0.0
		queue_redraw() # the z marks drift
		return
	var idle_animation := "idle_" + facing
	if not sprite.sprite_frames.has_animation(idle_animation):
		idle_animation = "idle_S"
	if sprite.animation != idle_animation:
		sprite.play(idle_animation)
	sprite.position = _base_sprite_position() + Vector2(0, 10)
	sprite.scale = _base_sprite_scale() * Vector2(1.08, 0.82)
	sprite.rotation = -0.55


func _play_unique_action_pose() -> void:
	var props: Array[String] = []
	if active_action_point != null:
		props.append(String(active_action_point.kind))
	var clip: String = clips.animation_for(unique_action, facing, "", props)
	if not clip.is_empty() and sprite.sprite_frames.has_animation(clip):
		if sprite.animation != clip:
			sprite.play(clip)
		sprite.position = _base_sprite_position()
		sprite.scale = _base_sprite_scale()
		sprite.rotation = 0.0
		return
	var idle_animation := "idle_" + facing
	if not sprite.sprite_frames.has_animation(idle_animation):
		idle_animation = "idle_S"
	if sprite.animation != idle_animation:
		sprite.play(idle_animation)
	var phase := 1.0 - unique_action_remaining / unique_action_duration
	var pulse := sin(phase * PI)
	var pose: Array = UNIQUE_POSES[unique_action]
	sprite.position = _base_sprite_position() + pose[0] * pulse
	sprite.rotation = float(pose[1]) * pulse
	sprite.scale = _base_sprite_scale() * (1.0 + float(pose[2]) * pulse)


func clear_reaction() -> void:
	reaction_kind = ""
	if reaction_clip != "":
		reaction_clip = ""
		sprite.play("idle_" + facing)
	queue_redraw()


func hunting_weapon_pose() -> Dictionary:
	if active_action_type != "hunting" or active_action_point == null or active_action_point.animation_state != "working" or bool(clips.weapon_animations.get(String(sprite.animation), false)):
		return {}
	var sweep := bool(BehaviorStyles.value(behavior_style, "hunts_with_weapon_sweep"))
	return ActorPoseRules.weapon_pose(active_action_point.global_position - global_position, active_action_point.motion_phase, sweep, BehaviorStyles.color(behavior_style, "weapon_color"))


func gathering_effect_pose() -> Dictionary:
	if active_action_type != "gathering" or active_action_point == null or active_action_point.animation_state != "working" or velocity.length_squared() > 1.0 or unique_action != "" or sleeping:
		return {}
	if not gather_gesture.is_empty():
		var dx: float = active_action_point.global_position.x - global_position.x
		if gather_gesture.kind == "admire": # the picked berry held still at the inspect point
			return ActorPoseRules.gathering_stage(ActorPoseRules.GATHER_CYCLE * 0.74, dx)
		if gather_gesture.kind == "basket":
			return {"stage": "basket", "facing": "E" if ActorPoseRules.side_toward(dx) > 0.0 else "W", "lift": GatheringVarietyRules.pose("basket", gather_gesture.t).lift}
		return {}
	return ActorPoseRules.gathering_stage(action_clock, active_action_point.global_position.x - global_position.x)


# The gesture playing now ({"kind", "t"}) or {}; its clock only runs while a gesture is allowed.
func _gathering_gesture(delta: float) -> Dictionary:
	if gather_plan.is_empty() or active_action_point == null:
		return {}
	var state := {"task_state": task_state, "action_type": active_action_type, "working": active_action_point.animation_state == "working",
		"moving": velocity.length_squared() > 1.0 or not route.is_empty(), "controlled": controlled, "sleeping": sleeping, "unique_action": unique_action}
	if not GatheringVarietyRules.allowed(state):
		return {}
	gather_clock += delta
	return GatheringVarietyRules.playing(gather_plan, gather_clock, gather_plan.kind == "glance" and _gathering_partner() != null)


func _draw_gathering_visual() -> void:
	if active_action_point != null and active_action_point.kind == "MarronPatch":
		AgentArt.draw_gathered_marron(gathering_visual, gathering_effect_pose())
	else:
		AgentArt.draw_gathered_berry(gathering_visual, gathering_effect_pose())


# Another actor working a bush in the same zone (interaction ids are "<zone>_<slot>"), or null.
func _gathering_partner() -> Node2D:
	var zone := String(active_action_point.interaction_id).get_slice("_", 0)
	for other in get_tree().get_nodes_in_group("village_agents"):
		if other != self and other.active_action_type == "gathering" and is_instance_valid(other.active_action_point) and String(other.active_action_point.interaction_id).get_slice("_", 0) == zone:
			return other
	return null


# Pose only: facing, the action point and the controller state stay as they are, so work resumes unchanged.
func _play_gathering_gesture() -> void:
	_stop_action_motion()
	var side := ActorPoseRules.side_toward(active_action_point.global_position.x - global_position.x)
	var look := Vector2.ZERO
	if gather_gesture.kind == "look":
		look = Vector2(-side, 0.5) # over the shoulder, away from the bush
	elif gather_gesture.kind == "glance":
		var partner := _gathering_partner()
		look = partner.global_position - global_position if partner != null else Vector2(-side, 0.5)
	elif gather_gesture.kind == "basket":
		look = Vector2.DOWN # front pose: the clip's own basket art would double the drawn bundle
	if look != Vector2.ZERO:
		var idle_animation := "idle_" + SteeringRules.facing_for(look)
		sprite.play(idle_animation if sprite.sprite_frames.has_animation(idle_animation) else "idle_S")
	else:
		sprite.speed_scale = 0.0 # admire holds the current frame; the next stationary frame resets it to 1
	var gesture_pose := GatheringVarietyRules.pose(gather_gesture.kind, gather_gesture.t)
	sprite.scale = _base_sprite_scale()
	sprite.position = _base_sprite_position() + gesture_pose.position
	sprite.rotation = gesture_pose.rotation


# Rest state for RestVarietyRules.allowed. Outside the village world (actor-only tests) nothing is staged.
func _rest_state() -> Dictionary:
	var world := get_parent()
	var index: int = world.agents.find(self) if world != null and world.get("agents") != null else -1
	var controller = world.controllers[index] if index >= 0 and world.get("controllers") != null and index < world.controllers.size() else null
	var greeting = world.get("cast_greeting") if world != null else null
	var staged: bool = social_destination != Vector2.INF or (greeting != null and index >= 0 and not greeting.greeter_free(index)) \
		or (greeting != null and index >= 0 and greeting.reward_greeting.get("index", -1) == index)
	return {"activity": controller.agent_activity if controller != null else "", "task_state": task_state, "action_type": active_action_type,
		"point_kind": String(active_action_point.kind), "working": active_action_point.animation_state == "working", "food_visible": active_action_point.food_visible,
		"moving": velocity.length_squared() > 1.0 or not route.is_empty(), "controlled": controlled, "sleeping": sleeping,
		"unique_action": unique_action, "reacting": reaction_clip != "" or not reaction_kind.is_empty(), "staged": staged}


# The rest gesture playing now ({"kind", "t"}) or {}; a planned hum toward this actor is answered as "hum_reply".
func _rest_gesture(delta: float) -> Dictionary:
	if active_action_point == null or active_action_type != "resting":
		return {}
	if rest_plan.is_empty() and _rest_caller() == null:
		return {}
	if not RestVarietyRules.allowed(_rest_state()):
		return {}
	var caller := _rest_caller()
	if caller != null and (not rest_used or rest_partner == caller):
		rest_partner = caller
		rest_used = true
		rest_plan = {} # the reply is this visit's gesture
		return {"kind": "hum_reply", "t": caller.rest_gesture.t}
	if rest_plan.is_empty():
		return {}
	rest_clock += delta
	if rest_clock < rest_plan.start or rest_clock >= rest_plan.start + rest_plan.seconds:
		return {}
	if rest_plan.kind == "hum" and not is_instance_valid(rest_partner):
		rest_partner = _rest_partner() # kept for the whole hum: the answering partner is marked used from its first reply
	rest_used = true
	return RestVarietyRules.playing(rest_plan, rest_clock, rest_partner != null, clips != null and clips.by_behavior.has("eating"))


# Another actor resting at a RestSpot of the same zone (interaction ids are "<zone>_<slot>") that may answer, or null.
func _rest_partner() -> Node2D:
	var zone := String(active_action_point.interaction_id).get_slice("_", 0)
	for other in get_tree().get_nodes_in_group("village_agents"):
		if other != self and not other.rest_used and other.active_action_type == "resting" and is_instance_valid(other.active_action_point) \
				and String(other.active_action_point.interaction_id).get_slice("_", 0) == zone and RestVarietyRules.allowed(other._rest_state()):
			return other
	return null


# The actor humming toward this one right now, or null.
func _rest_caller() -> Node2D:
	for other in get_tree().get_nodes_in_group("village_agents"):
		if other != self and other.rest_partner == self and other.rest_gesture.get("kind", "") == "hum":
			return other
	return null


# Pose only: facing, the rest point, the sleep timer and the controller state stay as they are.
func _play_rest_gesture() -> void:
	_stop_action_motion()
	var kind: String = rest_gesture.kind
	if kind == "snack":
		var clip: String = clips.animation_for("eating", facing)
		if sprite.animation != clip:
			sprite.play(clip)
	elif kind in ["hum", "hum_reply"] and is_instance_valid(rest_partner):
		var toward := "idle_" + SteeringRules.facing_for(rest_partner.global_position - global_position)
		sprite.play(toward if sprite.sprite_frames.has_animation(toward) else "idle_S")
	# yawn and sky keep the resting clip already showing and only stretch or tilt it.
	var gesture_pose := RestVarietyRules.pose(kind, rest_gesture.t)
	sprite.scale = _base_sprite_scale() * gesture_pose.stretch
	sprite.position = _base_sprite_position() + gesture_pose.position
	sprite.rotation = gesture_pose.rotation


func _draw_travel_prop() -> void:
	if active_action_point != null and active_action_point.animation_state == "working" and carry_transfer_remaining == 0.0:
		return
	AgentArt.draw_travel_prop(carry_visual, carry_kind, facing, velocity.length_squared() > 1.0, carry_transfer_remaining)


func _draw() -> void:
	if hunting_weapon_visual != null:
		hunting_weapon_visual.queue_redraw()
	AgentArt.draw_reaction_bubble(self, reaction_kind)
	if reaction_kind.is_empty():
		AgentArt.draw_rest_mark(self, rest_mark)
		if sleeping and sprite.visible:
			AgentArt.draw_sleep_mark(self, Time.get_ticks_msec() / 1000.0 + float(get_instance_id() % 5))


func _play_placeholder_action(delta: float) -> void:
	action_clock += delta
	sprite.position = _base_sprite_position()
	sprite.scale = _base_sprite_scale()
	sprite.rotation = 0.0
	match task_state:
		"coding":
			sprite.position.x = sin(action_clock * 8.0) * 2.0
		"researching":
			sprite.position.y -= abs(sin(action_clock * 4.0)) * 3.0
		"reviewing":
			sprite.position.x += sin(action_clock * 7.0) * 3.0
			sprite.rotation = sin(action_clock * 7.0) * 0.04
		"planning":
			sprite.position.y += sin(action_clock * 3.0)
		"testing":
			sprite.rotation = sin(action_clock * 5.0) * 0.025
		"debugging":
			sprite.position.x = sin(action_clock * 12.0) * 3.0
		"completed":
			var jump_height := float(BehaviorStyles.value(behavior_style, "jump_height"))
			sprite.position.y -= abs(sin(action_clock * float(BehaviorStyles.value(behavior_style, "jump_speed")))) * jump_height
		"idle":
			var sway := float(BehaviorStyles.value(behavior_style, "sway"))
			sprite.rotation = sin(action_clock * 2.0) * sway
			sprite.position.y += sin(action_clock * 2.0) * float(BehaviorStyles.value(behavior_style, "idle_bob"))
			sprite.position.y += social_lift
	if task_state in BehaviorStyles.value(behavior_style, "work_bounce_tasks"):
		sprite.position.y -= abs(sin(action_clock * float(BehaviorStyles.value(behavior_style, "work_bounce_speed")))) * float(BehaviorStyles.value(behavior_style, "work_bounce_height"))
	sprite.position.x *= float(BehaviorStyles.value(behavior_style, "placeholder_x_scale"))


func _base_sprite_scale() -> Vector2:
	if clips != null and clips.display_scales.has(String(sprite.animation)):
		return Vector2.ONE * float(clips.display_scales[String(sprite.animation)])
	if clips != null and clips.body_heights.has(String(sprite.animation)):
		return Vector2.ONE * FrameGeometry.TARGET_BODY_HEIGHT / float(clips.body_heights[String(sprite.animation)])
	var animation := String(sprite.animation)
	if animation.begins_with("walk_") or animation.begins_with("idle_"):
		return Vector2.ONE * display_scale * float(direction_scale.get(animation.get_slice("_", 1), 1.0))
	return Vector2.ONE * display_scale


func _base_sprite_position() -> Vector2:
	# Scaling a centered sprite moves the foot pivot; scale the pivot offset so feet stay on the ground at any size.
	return FrameGeometry.SPRITE_OFFSET * _base_sprite_scale() + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)


func _build_action_motions() -> void:
	var style := String(behavior_profile.personality) if behavior_profile != null else "cautious"
	action_motion.add_animation_library("actions", AgentArt.build_action_library(style, _base_sprite_position(), _base_sprite_scale()))


func _play_action_motion() -> void:
	var style := String(behavior_profile.personality) if behavior_profile != null else "cautious"
	var animation_name := "actions/" + style + "_" + active_action_type
	if ACTION_MARKERS.has(active_action_type) and ACTION_MARKERS[active_action_type].has(last_action_marker):
		animation_name += "_" + last_action_marker
	if active_action_type == "exam" and reaction_kind in ["test_passed", "test_failed"]:
		animation_name = "actions/" + style + "_exam_" + ("pass" if reaction_kind == "test_passed" else "fail")
	if action_motion.current_animation != animation_name or not action_motion.is_playing():
		action_motion.play(animation_name)
	action_motion.speed_scale = float(behavior_profile.animation_speed) if behavior_profile != null else 1.0
	queue_redraw()


func _stop_action_motion() -> void:
	if action_motion.is_playing():
		action_motion.stop()
		sprite.position = _base_sprite_position()
		sprite.rotation = 0.0
		sprite.scale = _base_sprite_scale()
	queue_redraw()
