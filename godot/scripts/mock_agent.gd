extends CharacterBody2D

signal arrived(new_state: String)
signal navigation_failed
signal ground_motion(actor: Node2D, before: Vector2, after: Vector2, delta: float)

const DIRECTIONS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const ActionClips := preload("res://scripts/action_clips.gd")
const BASE_SPRITE_POSITION := FrameGeometry.SPRITE_OFFSET + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
const IDLE_ASSET_DIR := "res://assets/candidates/chiikawa_user_sheet/"
const GRASS_PULL_PREVIEW := "grass_pull_N_preview"
const GRASS_PULL_FINAL := "grass_pull_N"
const ACTION_MARKERS := {
	"hunting": ["prepare", "attack", "react"],
	"studying": ["open_book", "page_turn", "think"],
	"exam": ["exam_start", "writing", "waiting"],
}

@export var move_speed := 125.0
@export var action_manifest: Resource
@export var behavior_profile: Resource

var display_scale := 1.0 # set from CHARACTER_CAST before _ready
var controlled := false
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
var last_action_marker := ""
var grass_animation := GRASS_PULL_PREVIEW
var social_destination := Vector2.INF
var social_lift := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var action_motion: AnimationPlayer = $ActionMotion
@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D


func _ready() -> void:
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
	sprite.position = _base_sprite_position()
	sprite.play("idle_" + facing)


func bind_action_point(point: Node2D, action_type: String = "") -> void:
	_stop_action_motion()
	if String(sprite.animation).begins_with("clip_"):
		sprite.play("idle_" + facing) # a finished once-clip must restart on the next visit
	if active_action_point != null and active_action_point.action_marker.is_connected(_on_action_marker):
		active_action_point.action_marker.disconnect(_on_action_marker)
	active_action_point = point
	active_action_type = action_type if point != null else ""
	last_action_marker = ""
	if active_action_point != null:
		active_action_point.action_marker.connect(_on_action_marker)
	elif sprite.animation == grass_animation:
		sprite.play("idle_" + facing)
		sprite.position = _base_sprite_position()
	queue_redraw()


func action_animation_for(action_type: String, direction: String) -> String:
	var clip: String = clips.animation_for(action_type, direction)
	if not clip.is_empty():
		return clip
	if action_manifest == null:
		return ""
	var variant := action_type
	if behavior_profile != null:
		if behavior_profile.character_id != action_manifest.character_id:
			return ""
		variant = String(behavior_profile.behavior_variants.get(action_type, action_type))
	var animation_name: String = action_manifest.animation_for(variant, direction)
	if behavior_profile != null and not behavior_profile.available_animations.has(animation_name):
		return ""
	return animation_name


# Playing clip for the debug overlay: contract clips are named clip_<behavior>_<DIR> (action_clips.gd).
func clip_status() -> Dictionary:
	var id := String(sprite.animation)
	var contract := id.begins_with("clip_")
	if not contract and action_motion.is_playing():
		id += " + " + String(action_motion.current_animation)
	return {"id": id, "contract": contract}


func clip_minimum_duration(animation: String) -> float:
	return clips.minimum_duration(animation)


func _on_action_marker(interaction_id: String, marker: String) -> void:
	if active_action_point != null and active_action_point.interaction_id == interaction_id:
		last_action_marker = marker
		if active_action_point.animation_state == "working" and active_action_type in ["hunting", "studying", "exam"] and velocity.length_squared() <= 1.0:
			_play_action_motion()
		queue_redraw()


func assign_task(new_state: String, new_route: PackedVector2Array) -> void:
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
	var manual_direction := Vector2.ZERO
	if controlled:
		manual_direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if manual_direction != Vector2.ZERO:
		social_destination = Vector2.INF
		route.clear()
		route_index = 0
		task_state = "idle"
		velocity = manual_direction * move_speed
	elif route_index < route.size():
		var waypoint: Vector2 = route[route_index]
		if global_position.distance_to(waypoint) <= (48.0 if route_index < route.size() - 1 else 12.0):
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
			if yield_target != Vector2.INF:
				velocity = global_position.direction_to(yield_target) * move_speed
			else:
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
			yield_target = global_position + side_offset
			yield_pass_target = other.global_position + direction * 72.0 + side_offset
			yield_seconds = 0.0
			velocity = global_position.direction_to(yield_target) * move_speed
			break

	var ground_before := global_position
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
				yield_target = global_position + side_offset
				yield_pass_target = blocking_agent.global_position + direction * 72.0 + side_offset
				yield_seconds = 0.0
			if repath_attempts <= 12:
				navigation_agent.target_position = route[route_index]
			else:
				route.clear()
				yield_target = Vector2.INF
				yield_pass_target = Vector2.INF
				task_state = "idle"
				velocity = Vector2.ZERO
				navigation_failed.emit()
	if velocity.length_squared() > 1.0:
		_stop_action_motion()
		sprite.position = _base_sprite_position()
		sprite.scale = _base_sprite_scale()
		sprite.rotation = 0.0
		var octant := posmod(roundi(wrapf(velocity.angle(), 0.0, TAU) / (PI / 4.0)), 8)
		facing = DIRECTIONS[octant]
		var animation := "walk_" + facing
		if sprite.sprite_frames.has_animation(animation):
			if sprite.animation != animation or not sprite.is_playing():
				sprite.play(animation)
		else:
			sprite.play("idle_" + facing if sprite.sprite_frames.has_animation("idle_" + facing) else "idle_S")
	else:
		if reaction_clip != "":
			_stop_action_motion()
			if sprite.animation != reaction_clip:
				sprite.play(reaction_clip)
			sprite.position = _base_sprite_position()
			sprite.scale = _base_sprite_scale()
			sprite.rotation = 0.0
		elif task_state == "unknown" and not clips.animation_for("idle", facing).is_empty():
			_stop_action_motion()
			var neutral_clip: String = clips.animation_for("idle", facing)
			if sprite.animation != neutral_clip or (not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(neutral_clip)):
				sprite.play(neutral_clip)
			sprite.position = _base_sprite_position()
			sprite.scale = _base_sprite_scale()
			sprite.rotation = 0.0
		elif task_state == "coding" and clips.animation_for("grass_pull", facing).is_empty() and active_action_point != null and active_action_point.kind == "Weed" and active_action_point.animation_state == "working" and facing == "N":
			_stop_action_motion()
			_play_grass_pull_preview()
		else:
			var action_animation := action_animation_for(active_action_type, facing)
			var working: bool = active_action_point != null and active_action_point.animation_state == "working"
			if working and not action_animation.is_empty() and sprite.sprite_frames.has_animation(action_animation):
				if active_action_type == "grass_pull" and facing == "S":
					_play_action_motion()
				else:
					_stop_action_motion()
				if sprite.animation != action_animation or (not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(action_animation)):
					sprite.play(action_animation)
				if active_action_type != "grass_pull" or facing != "S":
					sprite.position = _base_sprite_position()
					sprite.scale = _base_sprite_scale()
					sprite.rotation = 0.0
			else:
				var idle_animation := "idle_" + facing
				if sprite.animation != idle_animation or not sprite.is_playing():
					sprite.play(idle_animation if sprite.sprite_frames.has_animation(idle_animation) else "idle_S")
				if working and active_action_type in ["hunting", "studying", "exam"]:
					_play_action_motion()
				else:
					_stop_action_motion()
					_play_placeholder_action(delta)


func _play_grass_pull_preview() -> void:
	var phase: float = active_action_point.motion_phase
	var frame_index := 0 if phase < 0.12 else 1 if phase < 0.32 else 2 if phase < 0.8 else 3
	if sprite.animation != grass_animation:
		sprite.play(grass_animation, 0.0)
	sprite.set_frame_and_progress(frame_index, 0.0)
	var offset_y := 1.0 if frame_index == 1 else -4.0 if frame_index == 2 else -2.0 if frame_index == 3 else 0.0
	if behavior_style == "cheerful":
		offset_y += 2.0 if frame_index == 1 else -4.0 if frame_index == 3 else 0.0
	elif behavior_style == "energetic":
		offset_y += -11.0 if frame_index in [2, 3] else 0.0
	sprite.position = _base_sprite_position() + Vector2(0, offset_y)
	sprite.scale = _base_sprite_scale()
	sprite.rotation = -0.06 if behavior_style == "energetic" and frame_index == 2 else 0.0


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
	queue_redraw()


func clear_reaction() -> void:
	reaction_kind = ""
	if reaction_clip != "":
		reaction_clip = ""
		sprite.play("idle_" + facing)
	queue_redraw()


func _draw() -> void:
	if active_action_type == "hunting" and active_action_point != null and active_action_point.animation_state == "working":
		var attacking: bool = active_action_point.motion_phase > 0.32 and active_action_point.motion_phase < 0.9
		var end := Vector2(20 if attacking else 40, 66 if attacking else 27)
		var weapon_color := Color("#e7aab6") if behavior_style == "cautious" else Color("#80b9dc") if behavior_style == "cheerful" else Color("#bcab73")
		draw_line(Vector2(34, -38), end, weapon_color, 5.0)
		if behavior_style != "energetic":
			draw_arc(end + Vector2(0, -5), 9.0, 0.0, PI, 9, weapon_color, 4.0)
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
	draw_circle(Vector2(35, -92), 9.0, color)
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
		"planning":
			sprite.position.y += sin(action_clock * 3.0)
		"testing":
			sprite.rotation = sin(action_clock * 5.0) * 0.025
		"debugging":
			sprite.position.x = sin(action_clock * 12.0) * 3.0
		"completed":
			var jump_height := 4.0 if behavior_style == "cautious" else 8.0 if behavior_style == "cheerful" else 14.0
			sprite.position.y -= abs(sin(action_clock * (5.0 if behavior_style == "cautious" else 7.0))) * jump_height
		"idle":
			var sway := 0.015 if behavior_style == "cautious" else 0.025 if behavior_style == "cheerful" else 0.05
			sprite.rotation = sin(action_clock * 2.0) * sway
			sprite.position.y += sin(action_clock * 2.0) * (2.0 if behavior_style == "energetic" else 1.0)
			sprite.position.y += social_lift
	if behavior_style == "energetic" and task_state in ["coding", "researching", "debugging"]:
		sprite.position.y -= abs(sin(action_clock * 5.0)) * 3.0
	elif behavior_style == "cheerful" and task_state in ["researching", "planning"]:
		sprite.position.y -= abs(sin(action_clock * 3.5)) * 1.5
	elif behavior_style == "cautious":
		sprite.position.x *= 0.6


func _base_sprite_scale() -> Vector2:
	return Vector2.ONE * display_scale


func _base_sprite_position() -> Vector2:
	# Scaling a centered sprite moves the foot pivot; scale the pivot offset so feet stay on the ground at any size.
	return FrameGeometry.SPRITE_OFFSET * display_scale + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)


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
		var poses := [Vector2.ZERO, Vector2(-2, 2), Vector2(1, -2), Vector2.ZERO]
		var tilts := [0.0, -0.04, 0.04, 0.0]
		if action == "grass_pull":
			poses = [Vector2.ZERO, Vector2(0, 2), Vector2(0, -3), Vector2.ZERO] if style == "cautious" else [Vector2.ZERO, Vector2(-2, 3), Vector2(1, -5), Vector2.ZERO] if style == "cheerful" else [Vector2.ZERO, Vector2(-4, 3), Vector2(4, -8), Vector2.ZERO]
			tilts = [0.0, 0.025, -0.035, 0.0] if style == "cautious" else [0.0, -0.05, 0.07, 0.0] if style == "cheerful" else [0.0, -0.14, 0.17, 0.0]
		elif action == "hunting":
			poses = [Vector2.ZERO, Vector2(1, -4), Vector2(2, 8), Vector2.ZERO] if style == "cautious" else [Vector2.ZERO, Vector2(-2, -6), Vector2(2, 13), Vector2.ZERO] if style == "cheerful" else [Vector2.ZERO, Vector2(-5, -11), Vector2(4, 20), Vector2.ZERO]
			tilts = [0.0, -0.09, 0.11, 0.0] if style == "cautious" else [0.0, -0.16, 0.2, 0.0] if style == "cheerful" else [0.0, -0.28, 0.35, 0.0]
		elif action == "studying":
			poses = [Vector2.ZERO, Vector2(0, 3), Vector2(0, 1), Vector2.ZERO] if style == "cautious" else [Vector2.ZERO, Vector2(1, -2), Vector2(-1, 2), Vector2.ZERO] if style == "cheerful" else [Vector2.ZERO, Vector2(-5, -8), Vector2(5, 1), Vector2.ZERO]
			tilts = [0.0, 0.06, -0.02, 0.0] if style == "cautious" else [0.0, -0.07, 0.05, 0.0] if style == "cheerful" else [0.0, -0.16, 0.14, 0.0]
		elif action == "exam":
			poses = [Vector2.ZERO, Vector2(0, 2), Vector2(1, 2), Vector2.ZERO] if style == "cautious" else [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2.ZERO] if style == "cheerful" else [Vector2.ZERO, Vector2(-3, -2), Vector2(4, 2), Vector2.ZERO]
			tilts = [0.0, 0.025, -0.02, 0.0] if style == "cautious" else [0.0, -0.045, 0.045, 0.0] if style == "cheerful" else [0.0, -0.11, 0.1, 0.0]
		for index in range(4):
			var at := animation.length * float(index) / 3.0
			animation.track_insert_key(position_track, at, _base_sprite_position() + poses[index])
			animation.track_insert_key(rotation_track, at, tilts[index])
			animation.track_insert_key(scale_track, at, _base_sprite_scale())
		library.add_animation(style + "_" + action, animation)
		if ACTION_MARKERS.has(action):
			for index in range(3):
				_add_stage_motion(library, style + "_" + action + "_" + ACTION_MARKERS[action][index], poses[index], poses[index + 1], tilts[index], tilts[index + 1])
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
