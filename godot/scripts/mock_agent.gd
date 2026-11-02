extends CharacterBody2D

signal arrived(new_state: String)
signal navigation_failed
signal ground_motion(actor: Node2D, before: Vector2, after: Vector2, delta: float)
signal delivery_reached

const DIRECTIONS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const ActionClips := preload("res://scripts/action_clips.gd")
const BehaviorStyles := preload("res://scripts/behavior_styles.gd")
const REWARD_BASKET_TEXTURE := preload("res://assets/candidates/village_pantry_basket_20261030/basket.png")
const BASE_SPRITE_POSITION := FrameGeometry.SPRITE_OFFSET + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
const IDLE_ASSET_DIR := "res://assets/candidates/chiikawa_user_sheet/"
const GRASS_PULL_PREVIEW := "grass_pull_N_preview"
const GRASS_PULL_FINAL := "grass_pull_N"
const ACTION_MARKERS := {
	"hunting": ["prepare", "attack", "react"],
	"studying": ["open_book", "page_turn", "think"],
	"exam": ["exam_start", "writing", "waiting"],
}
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
@export var action_manifest: Resource
@export var behavior_profile: Resource

var display_scale := 1.0 # set from CHARACTER_CAST before _ready
var direction_scale := {} # walk/idle only: direction suffix -> factor from data/walk_direction_scale.json
var controlled := false
var manual_input_suspended := false
var task_state := "idle"
var route := PackedVector2Array()
var route_index := 0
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
	hunting_weapon_visual.draw.connect(_draw_hunting_weapon)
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


func _physics_process(delta: float) -> void:
	delivery_pause_remaining = maxf(0.0, delivery_pause_remaining - delta)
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
		var waypoint_radius := 12.0 if waypoint == delivery_waypoint else 48.0 if route_index < route.size() - 1 else 12.0
		if global_position.distance_to(waypoint) <= waypoint_radius:
			if waypoint == delivery_waypoint:
				delivery_waypoint = Vector2.INF
				delivery_pause_remaining = 0.4
				delivery_reached.emit()
			route_index += 1
			if route_index >= route.size():
				_arrive()
			else:
				navigation_agent.target_position = route[route_index]
		if route_index < route.size():
			if yield_target != Vector2.INF and global_position.distance_to(yield_target) < 8.0:
				yield_target = yield_pass_target
				yield_pass_target = Vector2.INF
				yield_seconds = 0.0
				navigation_agent.target_position = yield_target if yield_target != Vector2.INF else route[route_index]
			var next_position := navigation_agent.get_next_path_position()
			velocity = global_position.direction_to(next_position) * move_speed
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
	if delivery_pause_remaining > 0.0:
		velocity = Vector2.ZERO

	if route_index < route.size() and yield_target == Vector2.INF and velocity.length_squared() > 1.0:
		for other in get_tree().get_nodes_in_group("village_agents"):
			if other == self or other.route.is_empty() or other.get_instance_id() >= get_instance_id():
				continue
			var toward_other: Vector2 = other.global_position - global_position
			var distance_to_other := toward_other.length()
			if distance_to_other >= 116.0 or distance_to_other <= 65.0:
				continue
			if velocity.dot(toward_other) <= 0.0 or other.velocity.dot(toward_other) >= 0.0:
				continue
			if velocity.normalized().dot(other.velocity.normalized()) >= 0.25:
				continue
			var direction := velocity.normalized()
			var side_offset := direction.rotated(PI / 2.0) * 64.0
			if side_offset.dot(toward_other) > 0.0:
				side_offset = -side_offset
			if _begin_yield(other, direction, side_offset):
				velocity = global_position.direction_to(navigation_agent.get_next_path_position()) * move_speed
				break

	var ground_before := global_position
	if velocity != Vector2.ZERO:
		move_and_slide()
	ground_motion.emit(self, ground_before, global_position, delta)
	if route_index < route.size() and manual_direction == Vector2.ZERO:
		var waypoint: Vector2 = route[route_index]
		var distance := global_position.distance_to(waypoint)
		if yield_target != Vector2.INF:
			yield_seconds += delta
			if yield_seconds > 1.2:
				yield_target = Vector2.INF
				yield_pass_target = Vector2.INF
				navigation_agent.target_position = waypoint
				progress_distance = distance
				stalled_seconds = 0.0
		elif waypoint != progress_waypoint or distance < progress_distance - 2.0:
			progress_waypoint = waypoint
			progress_distance = distance
			stalled_seconds = 0.0
		else:
			stalled_seconds += delta
		if stalled_seconds > 1.2:
			stalled_seconds = 0.0
			progress_distance = distance
			repath_attempts += 1
			var blocking_agent: CharacterBody2D
			var direction := global_position.direction_to(waypoint)
			for other in get_tree().get_nodes_in_group("village_agents"):
				if other == self or (not other.route.is_empty() and other.get_instance_id() >= get_instance_id()):
					continue
				var toward_other: Vector2 = other.global_position - global_position
				if toward_other.length() < 80.0 and toward_other.dot(direction) > 0.0:
					blocking_agent = other
					break
			if blocking_agent != null:
				var side := 1.0 if repath_attempts % 2 == 1 else -1.0
				var side_offset := direction.rotated(PI / 2.0) * 64.0 * side
				_begin_yield(blocking_agent, direction, side_offset)
			if repath_attempts <= 12:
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
		var octant := posmod(roundi(wrapf(velocity.angle(), 0.0, TAU) / (PI / 4.0)), 8)
		facing = DIRECTIONS[octant]
		var animation := "walk_" + facing
		if sprite.sprite_frames.has_animation(animation):
			if sprite.animation != animation or not sprite.is_playing():
				sprite.play(animation)
		else:
			sprite.play("idle_" + facing if sprite.sprite_frames.has_animation("idle_" + facing) else "idle_S")
		sprite.position = _base_sprite_position()
		sprite.scale = _base_sprite_scale()
	else:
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
						var gathering_phase := fmod(action_clock, 2.4) / 2.4
						var direction := signf(active_action_point.global_position.x - global_position.x)
						if direction == 0.0:
							direction = 1.0
						var lean := sin(clampf(gathering_phase / 0.5, 0.0, 1.0) * PI)
						sprite.position.x += direction * lean * 3.0
						sprite.rotation = direction * lean * 0.035
					elif active_action_type in ["hunting", "exam", "receive_reward"]:
						var staged := two_pose_action_motion(action_animation, active_action_point.motion_phase)
						if not staged.is_empty():
							sprite.position += staged.position
							sprite.rotation = staged.rotation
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
		if candidate.distance_to(global_position + offset) > 8.0:
			continue
		var pass_target := NavigationServer2D.map_get_closest_point(map, other.global_position + direction * 72.0 + offset)
		# The mesh runs under a shop booth's art in front of its counter: a sidestep that ends there or cuts
		# across its corner reads as walking into the shop (docs/AMBIENT_MOTION_AUDIT_2026-10-31.md, 3차 수정).
		var ambient = get_parent().get("ambient_villagers") if get_parent() != null else null
		if ambient != null and (ambient.in_booth(candidate, 20.0) or ambient.in_booth(pass_target, 20.0) or range(1, 10).any(func(step): return ambient.in_booth(global_position.lerp(candidate, step / 10.0), 0.0) or ambient.in_booth(candidate.lerp(pass_target, step / 10.0), 0.0))):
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
	var character := String(behavior_profile.character_id) if behavior_profile != null else ""
	var supported := active_action_type == "hunting" and character in ["chiikawa", "hachiware", "usagi"] and sprite.sprite_frames.get_frame_count(animation) == 2
	supported = supported or (active_action_type == "exam" and character == "hachiware" and sprite.sprite_frames.get_frame_count(animation) == 2)
	supported = supported or (active_action_type == "receive_reward" and character in ["hachiware", "usagi", "momonga", "kurimanju", "rakko"])
	if not supported:
		return {}
	var points: Array[Vector2]
	var angles: Array[float]
	if active_action_type == "hunting":
		var direction := signf(active_action_point.global_position.x - global_position.x)
		if direction == 0.0:
			direction = 1.0
		points = [Vector2.ZERO, Vector2(-direction * 2.0, 0), Vector2(direction * 5.0, 0), Vector2.ZERO]
		angles = [0.0, -direction * 0.025, direction * 0.05, 0.0]
	elif active_action_type == "exam":
		points = [Vector2.ZERO, Vector2(1.5, 1.0), Vector2(-1.5, 1.0), Vector2.ZERO]
		angles = [0.0, 0.018, -0.018, 0.0]
	else:
		points = [Vector2.ZERO, Vector2(0, 2.0), Vector2(0, -3.0), Vector2.ZERO]
		angles = [0.0, 0.035, -0.025, 0.0]
	var progress := clampf(phase, 0.0, 1.0) * 3.0
	var index := mini(floori(progress), 2)
	var weight := progress - float(index)
	return {"position": points[index].lerp(points[index + 1], weight), "rotation": lerpf(angles[index], angles[index + 1], weight)}


func _arrive() -> void:
	route.clear()
	route_index = 0
	velocity = Vector2.ZERO
	action_clock = 0.0
	arrived.emit(task_state)


func face_toward(target: Vector2) -> void:
	var direction := global_position.direction_to(target)
	if direction.length_squared() < 0.001:
		return
	var octant := posmod(roundi(wrapf(direction.angle(), 0.0, TAU) / (PI / 4.0)), 8)
	facing = DIRECTIONS[octant]


func show_reaction(kind: String) -> void:
	reaction_kind = kind
	reaction_clip = clips.reaction_animation(kind, facing)
	reaction_clip_minimum = clips.minimum_duration(reaction_clip)
	action_clock = 0.0
	queue_redraw()


func two_pose_reaction_motion(animation: String, kind: String, elapsed: float) -> Dictionary:
	var character := String(behavior_profile.character_id) if behavior_profile != null else ""
	var waiting := kind == "approval_wait" and character == "hachiware" and animation.begins_with("clip_waiting_")
	var idle := kind == "idle" and character in ["kurimanju", "rakko"] and animation.begins_with("clip_codex_idle_")
	var failed := kind in ["startled", "test_failed"] and character in ["kurimanju", "rakko"] and (animation.begins_with("clip_codex_surprised_") or animation.begins_with("clip_codex_disappointed_"))
	var passed := kind == "test_passed" and character == "hachiware" and animation.begins_with("clip_celebrating_")
	if waiting or idle:
		var sway := sin(elapsed * TAU / 2.4)
		return {"position": Vector2(0, -1.5 * (sway + 1.0) * 0.5), "rotation": sway * 0.02}
	if failed or passed:
		var t := clampf(elapsed / 0.9, 0.0, 1.0)
		var pulse := sin(t * PI)
		return {"position": Vector2(0, (-3.5 if passed else 2.5) * pulse), "rotation": (-0.045 if failed else 0.035) * pulse}
	return {}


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
		sprite.position = _base_sprite_position()
		sprite.scale = _base_sprite_scale()
		sprite.rotation = 0.0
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
	var hand := Vector2(34, -38)
	var target: Vector2 = active_action_point.global_position - global_position
	var direction := (target - hand).normalized()
	var side := Vector2(-direction.y, direction.x)
	var phase: float = clampf((active_action_point.motion_phase - 0.25) / 0.65, 0.0, 1.0)
	var thrust := sin(phase * PI)
	var distance := hand.distance_to(target)
	var reach := lerpf(maxf(28.0, distance * 0.35), maxf(28.0, distance - 14.0), thrust)
	var junction := hand + direction * reach
	var fork := PackedVector2Array()
	if bool(BehaviorStyles.value(behavior_style, "hunts_with_weapon_sweep")):
		# The V1 sasumata opens toward the target, rather than a circle around its face.
		for point in [Vector2(-10, 16), Vector2(-10, 7), Vector2(-6, 0), Vector2(6, 0), Vector2(10, 7), Vector2(10, 16)]:
			fork.append(junction + side * point.x + direction * point.y)
	return {"start": hand - direction * 18.0, "end": junction, "fork": fork, "color": BehaviorStyles.color(behavior_style, "weapon_color")}


func _draw_hunting_weapon() -> void:
	var pose := hunting_weapon_pose()
	if pose.is_empty():
		return
	var ink := Color("#514335")
	hunting_weapon_visual.draw_line(pose.start, pose.end, ink, 6.0, true)
	hunting_weapon_visual.draw_line(pose.start, pose.end, pose.color, 3.5, true)
	if not pose.fork.is_empty():
		hunting_weapon_visual.draw_polyline(pose.fork, ink, 6.0, true)
		hunting_weapon_visual.draw_polyline(pose.fork, pose.color, 3.5, true)


func gathering_effect_pose() -> Dictionary:
	if active_action_type != "gathering" or active_action_point == null or active_action_point.animation_state != "working" or velocity.length_squared() > 1.0 or unique_action != "" or sleeping:
		return {}
	var phase := fmod(action_clock, 2.4) / 2.4
	var direction := signf(active_action_point.global_position.x - global_position.x)
	if direction == 0.0:
		direction = 1.0
	var reach := Vector2(direction * 35.0, -26.0)
	var hand := Vector2(direction * 27.0, -27.0)
	var inspect := Vector2(direction * 31.0, -27.0)
	var basket := Vector2(direction * 31.0, -17.0)
	if phase < 0.25:
		return {"stage": "reach", "position": reach}
	if phase < 0.5:
		return {"stage": "pick", "position": reach.lerp(hand, (phase - 0.25) * 4.0)}
	if phase < 0.75:
		return {"stage": "inspect", "position": hand.lerp(inspect, (phase - 0.5) * 4.0)}
	return {"stage": "deposit", "position": inspect.lerp(basket, (phase - 0.75) * 4.0)}


func _draw_gathering_visual() -> void:
	var pose := gathering_effect_pose()
	if pose.is_empty() or pose.stage == "reach":
		return
	var at: Vector2 = pose.position
	gathering_visual.draw_circle(at, 2.8, Color("#75413a"))
	gathering_visual.draw_circle(at, 2.0, Color("#d85e58"))
	gathering_visual.draw_circle(at + Vector2(-0.6, -0.7), 0.6, Color("#ffe8cc"))


func _draw_travel_prop() -> void:
	if active_action_point != null and active_action_point.animation_state == "working" and carry_transfer_remaining == 0.0:
		return
	var kind := carry_kind
	if kind.is_empty():
		return
	var side := -1.0 if facing in ["W", "NW", "SW", "N", "NE"] else 1.0
	var bob := sin(Time.get_ticks_msec() * 0.008) * 1.5 if velocity.length_squared() > 1.0 else 0.0
	var pos := Vector2(side * 27.0, -20.0 + bob)
	var scale_value := maxf(0.2, carry_transfer_remaining / 0.4) if carry_transfer_remaining > 0.0 else 1.0
	carry_visual.draw_set_transform(pos + Vector2(0, 10.0 * (1.0 - scale_value)), 0.0, Vector2.ONE * scale_value)
	var ink := Color("#6c543e")
	if kind == "berries":
		var wrap := PackedVector2Array([Vector2(-10, -1), Vector2(-6, 8), Vector2(6, 8), Vector2(10, -1), Vector2(3, 2), Vector2(-3, 2)])
		carry_visual.draw_colored_polygon(wrap, Color("#f4e7bf"))
		carry_visual.draw_polyline(wrap + PackedVector2Array([wrap[0]]), ink, 1.5)
		for berry in [Vector2(-5, -3), Vector2(1, -5), Vector2(6, -2)]:
			carry_visual.draw_circle(berry, 3.0, Color("#d97670"))
	elif kind == "reward":
		carry_visual.draw_circle(Vector2(0, -3), 6.0, Color("#efc774"))
		carry_visual.draw_texture_rect(REWARD_BASKET_TEXTURE, Rect2(-15, -12, 30, 23), false)
	elif kind in ["weed", "weed_tool"]:
		for tip in [Vector2(-7, -12), Vector2(0, -15), Vector2(7, -11)]:
			carry_visual.draw_line(Vector2(0, 7), tip, Color("#5e985e"), 2.0)
		if kind == "weed":
			carry_visual.draw_line(Vector2(-5, 2), Vector2(5, 2), Color("#b58c5d"), 3.0)
	else:
		carry_visual.draw_rect(Rect2(-10, -9, 20, 17), Color("#fff5db"))
		carry_visual.draw_rect(Rect2(-10, -9, 20, 17), ink, false, 1.5)
		match kind:
			"book":
				carry_visual.draw_line(Vector2(0, -7), Vector2(0, 7), ink, 1.0)
				carry_visual.draw_line(Vector2(-7, -3), Vector2(-2, -3), Color("#78a778"), 1.2)
			"paper":
				for y in [-4, 0, 4]:
					carry_visual.draw_line(Vector2(-6, y), Vector2(6, y), Color("#8a9ba2"), 1.0)
			"sticker":
				carry_visual.draw_circle(Vector2.ZERO, 5.0, Color("#eaa86b"))
			"staff":
				carry_visual.draw_line(Vector2(-7, 6), Vector2(7, -7), Color("#7796bd"), 2.5)
	carry_visual.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if hunting_weapon_visual != null:
		hunting_weapon_visual.queue_redraw()
	if reaction_kind.is_empty():
		return
	var color := Color("#f2d872")
	if reaction_kind == "test_passed":
		color = Color("#71bd78")
	elif reaction_kind == "test_failed":
		color = Color("#d77770")
	elif reaction_kind == "thought":
		color = Color("#b9cceb")
	elif reaction_kind == "notice":
		color = Color("#f6e8a7")
	elif reaction_kind == "approval_wait":
		color = Color("#9cc3e8")
	elif reaction_kind == "startled":
		color = Color("#e58f6a")
	elif reaction_kind == "nap":
		color = Color("#d9d2ef")
	draw_circle(Vector2(35, -92), 9.0, color)
	if reaction_kind == "nap":
		draw_string(ThemeDB.fallback_font, Vector2(30, -87), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#5b4f86"))
	draw_circle(Vector2(24, -82), 3.0, color)
	if reaction_kind == "approval_wait":
		for dot in [-5, 0, 5]:
			draw_circle(Vector2(35 + dot, -92), 1.4, Color("#3f5f86"))
	elif reaction_kind == "startled":
		draw_line(Vector2(35, -98), Vector2(35, -92), Color("#7a3a22"), 2.0)
		draw_circle(Vector2(35, -88), 1.3, Color("#7a3a22"))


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
	var library := AnimationLibrary.new()
	var style := String(behavior_profile.personality) if behavior_profile != null else "cautious"
	for action in ["grass_pull", "hunting", "studying", "exam"]:
		var animation := Animation.new()
		animation.length = 1.25
		animation.loop_mode = Animation.LOOP_LINEAR
		var position_track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(position_track, NodePath("Sprite:position"))
		var rotation_track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(rotation_track, NodePath("Sprite:rotation"))
		var scale_track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(scale_track, NodePath("Sprite:scale"))
		var poses: Array[Vector2] = BehaviorStyles.vectors(style, action + "_poses")
		var tilts: Array = BehaviorStyles.value(style, action + "_tilts")
		for index in range(4):
			var at := animation.length * float(index) / 3.0
			animation.track_insert_key(position_track, at, _base_sprite_position() + poses[index])
			animation.track_insert_key(rotation_track, at, float(tilts[index]))
			animation.track_insert_key(scale_track, at, _base_sprite_scale())
		library.add_animation(style + "_" + action, animation)
		if ACTION_MARKERS.has(action):
			for index in range(3):
				_add_stage_motion(library, style + "_" + action + "_" + ACTION_MARKERS[action][index], poses[index], poses[index + 1], float(tilts[index]), float(tilts[index + 1]))
		if action == "exam":
			_add_stage_motion(library, style + "_exam_pass", Vector2.ZERO, Vector2(0, -8), 0.0, -0.06)
			_add_stage_motion(library, style + "_exam_fail", Vector2.ZERO, Vector2(0, 4), 0.0, 0.08)
	action_motion.add_animation_library("actions", library)


func _add_stage_motion(library: AnimationLibrary, name: String, from_pos: Vector2, to_pos: Vector2, from_tilt: float, to_tilt: float) -> void:
	var animation := Animation.new()
	animation.length = 0.6
	animation.loop_mode = Animation.LOOP_LINEAR
	var position_track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(position_track, NodePath("Sprite:position"))
	var rotation_track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(rotation_track, NodePath("Sprite:rotation"))
	var scale_track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(scale_track, NodePath("Sprite:scale"))
	for index in range(4):
		var at := animation.length * float(index) / 3.0
		var end_pose := index in [1, 2]
		animation.track_insert_key(position_track, at, _base_sprite_position() + (to_pos if end_pose else from_pos))
		animation.track_insert_key(rotation_track, at, to_tilt if end_pose else from_tilt)
		animation.track_insert_key(scale_track, at, _base_sprite_scale())
	library.add_animation(name, animation)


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
