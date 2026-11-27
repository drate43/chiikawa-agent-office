extends Node2D

# Visual actor for the independent idle village. Game decisions and rewards live in idle_village.gd.
const ActionClips := preload("res://scripts/action_clips.gd")
const CastArt := preload("res://scripts/cast_art.gd")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const LIVE_ACTIVITY_CLIPS := {
	"coding": "grass_pull", "researching": "gathering", "planning": "studying",
	"reviewing": "sticker_work", "testing": "qualification_exam",
	"debugging": "hunting", "waiting_approval": "waiting", "waiting": "waiting"
}

var character_id := ""
var display_name := ""
var sprite := AnimatedSprite2D.new()
var carried_material := Sprite2D.new()
var name_label := Label.new()
var session_badge_label := Label.new()
var cue_label := Label.new()
var clips: RefCounted
var current_action := ""
var walking_speed := 0.0
var action_clock := 0.0
var cue_remaining := 0.0
var standing_scale := 1.0
var body_bounds := Rect2()
var walking_lane_offset := Vector2.ZERO
var pair_label_side := 0
var safe_label_offset := 0
var safe_label_vertical := 0
var carrying_material := false


func _ready() -> void:
	add_child(sprite)
	carried_material.position = Vector2(27, -38)
	carried_material.z_index = 2
	carried_material.visible = false
	add_child(carried_material)
	name_label.position = Vector2(-58, -120)
	name_label.size = Vector2(116, 25)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", Color("#45383e"))
	name_label.add_theme_color_override("font_outline_color", Color("#fff8e9"))
	name_label.add_theme_constant_override("outline_size", 3)
	name_label.z_index = 10
	add_child(name_label)
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("#fff4d9")
	badge_style.border_color = Color("#ad8a67")
	badge_style.set_border_width_all(1)
	badge_style.set_corner_radius_all(7)
	badge_style.content_margin_left = 8.0
	badge_style.content_margin_right = 8.0
	badge_style.content_margin_top = 2.0
	badge_style.content_margin_bottom = 2.0
	session_badge_label.add_theme_stylebox_override("normal", badge_style)
	session_badge_label.add_theme_font_size_override("font_size", 14)
	session_badge_label.add_theme_color_override("font_color", Color("#463928"))
	session_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	session_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	session_badge_label.z_index = 10
	session_badge_label.hide()
	add_child(session_badge_label)
	cue_label.position = Vector2(-120, -151)
	cue_label.size = Vector2(240, 26)
	cue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cue_label.add_theme_font_size_override("font_size", 15)
	cue_label.add_theme_color_override("font_color", Color("#523b49"))
	cue_label.add_theme_color_override("font_outline_color", Color("#fff8e9"))
	cue_label.add_theme_constant_override("outline_size", 3)
	cue_label.z_index = 10
	cue_label.visible = false
	add_child(cue_label)


func configure(id: String, label: String, frames_path: String, clip_ids: Array, side_walk: Dictionary = {}, material_texture: Texture2D = null) -> void:
	character_id = id
	display_name = label
	name_label.text = label
	name_label.size = name_label.get_combined_minimum_size()
	carried_material.texture = material_texture
	if material_texture != null:
		carried_material.scale = Vector2(27.0, 30.0) / material_texture.get_size()
	var source: SpriteFrames = load(frames_path)
	if source == null:
		return
	var frames := source.duplicate(true) as SpriteFrames
	if not side_walk.is_empty():
		_apply_side_walk(frames, side_walk)
	clips = ActionClips.new(id, clip_ids)
	clips.merge_into(frames)
	for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		var idle_name: String = "idle_" + direction
		var walk_name: String = "walk_" + direction
		if not frames.has_animation(idle_name) and frames.has_animation(walk_name):
			frames.add_animation(idle_name)
			frames.add_frame(idle_name, frames.get_frame_texture(walk_name, 0))
	sprite.sprite_frames = frames
	standing_scale = CastArt.fit(frames, id) if id == "momonga" else FrameGeometry.fit_scale(frames)
	play_action("rest", Vector2.DOWN)


func _apply_side_walk(frames: SpriteFrames, side_walk: Dictionary) -> void:
	for side in ["right", "left"]:
		if not side_walk.has(side):
			continue
		var strip: Texture2D = load(String(side_walk[side]))
		if strip == null or strip.get_height() != FrameGeometry.FRAME_SIZE \
				or strip.get_width() != FrameGeometry.FRAME_SIZE * 8:
			continue
		var directions: Array = ["E", "NE", "SE"] if side == "right" else ["W", "NW", "SW"]
		for direction in directions:
			var animation: String = "walk_" + direction
			if frames.has_animation(animation):
				frames.remove_animation(animation)
			frames.add_animation(animation)
			frames.set_animation_speed(animation, 8.0)
			frames.set_animation_loop(animation, true)
			for index in range(8):
				var atlas := AtlasTexture.new()
				atlas.atlas = strip
				atlas.region = Rect2(index * FrameGeometry.FRAME_SIZE, 0,
					FrameGeometry.FRAME_SIZE, FrameGeometry.FRAME_SIZE)
				frames.add_frame(animation, atlas)


func play_live_state(state: Dictionary, at_activity_station: bool = false) -> void:
	var status := String(state.get("status", ""))
	var activity := String(state.get("activity", ""))
	var test_result := String(state.get("test_result", ""))
	if status == "working" and test_result in ["passed", "failed"]:
		play_action("live_test_" + test_result, Vector2.DOWN)
	elif status == "working":
		if at_activity_station and LIVE_ACTIVITY_CLIPS.has(activity):
			play_action("live_" + activity, Vector2.RIGHT if activity == "debugging" else Vector2.DOWN)
		else:
			play_action("live_work", Vector2.DOWN)
	elif status in ["approval", "input"]:
		play_action("live_waiting", Vector2.DOWN)
	elif status in ["failed", "interrupted"]:
		play_action("live_" + status, Vector2.DOWN)
	else:
		play_action("home", Vector2.DOWN)


# Short strides at departure and arrival keep the feet in time with translation.
func walking_step(waypoint: Vector2, destination: Vector2, top_speed: float, delta: float) -> Dictionary:
	var arrival_scale := clampf(position.distance_to(destination) / 28.0, 0.44, 1.0)
	var desired_speed := top_speed * arrival_scale
	var speed := move_toward(walking_speed, desired_speed, top_speed * 3.5 * delta)
	return {"position": position.move_toward(waypoint, speed * delta), "speed": speed}


func walk_toward_waypoint(waypoint: Vector2, destination: Vector2, top_speed: float, normal_speed: float, delta: float) -> void:
	var step := walking_step(waypoint, destination, top_speed, delta)
	walking_speed = step.speed
	sprite.speed_scale = clampf(walking_speed / normal_speed, 0.36, 1.0)
	position = step.position


func play_action(action: String, direction: Vector2) -> void:
	sprite.speed_scale = 1.0
	if action != "walk" or current_action != "walk":
		walking_speed = 0.0
	if action != "walk":
		set_walking_lane(Vector2.ZERO)
	current_action = action
	carried_material.visible = carrying_material and action == "walk" and carried_material.texture != null
	carried_material.position.x = -27 if direction.x < -0.25 else 27
	action_clock = 0.0
	pair_label_side = 0
	safe_label_offset = 0
	_apply_label_positions()
	if sprite.sprite_frames == null:
		return
	var facing := "S"
	if absf(direction.x) > absf(direction.y) * 1.5:
		facing = "E" if direction.x >= 0.0 else "W"
	elif direction.y < -0.25:
		facing = "N"
	var animation := "walk_" + facing if action == "walk" else ""
	if animation.is_empty() and clips != null:
		if action == "cushion":
			animation = clips.animation_for("sleeping", "S", "context_sleeping")
		elif action == "wake":
			animation = clips.animation_for("waking_up", "S", "waking_up")
		elif action == "work":
			animation = clips.animation_for("grass_pull", facing)
		elif action == "work_hard":
			animation = clips.animation_for("grass_pull_hard", "S", "grass_pull_hard")
		elif action == "work_unique":
			animation = clips.animation_for(character_id + "_unique_01", "S", character_id + "_unique_01")
		elif action == "work_hard":
			animation = clips.animation_for("grass_pull_hard", "S", "grass_pull_hard")
		elif action == "work_unique":
			animation = clips.animation_for(character_id + "_unique_01", "S", character_id + "_unique_01")
		elif action == "live_work":
			animation = clips.animation_for("idle", "S", "codex_idle")
		elif action == "live_failed":
			animation = clips.animation_for("disappointed", "S", "codex_disappointed")
		elif action == "live_interrupted":
			animation = clips.animation_for("surprised", "S", "codex_surprised")
		elif action == "live_test_passed":
			animation = clips.animation_for(character_id + "_unique_03", "S", character_id + "_unique_03")
		elif action == "live_test_failed":
			animation = clips.animation_for("surprised", "S", "codex_surprised")
		elif action == "live_unique_02":
			animation = clips.animation_for(character_id + "_unique_02", "S", character_id + "_unique_02")
		elif action.begins_with("live_"):
			var live_activity := action.trim_prefix("live_")
			if LIVE_ACTIVITY_CLIPS.has(live_activity):
				animation = clips.animation_for(String(LIVE_ACTIVITY_CLIPS[live_activity]),
					"E" if live_activity == "debugging" else "S")
		elif action == "live_failed":
			animation = clips.animation_for("disappointed", "S", "codex_disappointed")
		elif action == "live_interrupted":
			animation = clips.animation_for("surprised", "S", "codex_surprised")
		elif action.begins_with("live_"):
			var live_activity := action.trim_prefix("live_")
			if LIVE_ACTIVITY_CLIPS.has(live_activity):
				animation = clips.animation_for(String(LIVE_ACTIVITY_CLIPS[live_activity]),
					"E" if live_activity == "debugging" else "S")
		elif action == "shade":
			animation = clips.animation_for("resting", "S", "shade_seat_local")
		elif action == "labor_collect":
			animation = clips.animation_for("gathering", facing)
		elif action == "labor_stickers":
			animation = clips.animation_for("sticker_work", facing)
		elif action == "labor_scout":
			animation = clips.animation_for("hunting", "E")
		elif action == "garden_tend":
			animation = clips.animation_for("gathering", "S", "garden_look_local")
		elif action == "look":
			animation = clips.animation_for("gathering", "S", "garden_look_local")
		elif action == "tidy":
			animation = clips.animation_for("gathering", facing)
		elif action == "garden_flower":
			animation = clips.animation_for("surprised", facing, "surprised")
		elif action == "garden_receive":
			animation = clips.animation_for("receive_reward", facing)
		elif action == "study":
			animation = clips.animation_for("studying", facing)
		elif action == "bookbrowse":
			animation = clips.animation_for("kani_v1_book", "S", "kani_v1_book") if character_id == "kani" else clips.animation_for("studying", facing)
		elif action == "eat":
			animation = clips.animation_for("eating", facing)
		elif action in ["share", "friend", "explore_look"]:
			animation = "idle_" + facing
	if animation.is_empty() or not sprite.sprite_frames.has_animation(animation):
		animation = "idle_" + facing if sprite.sprite_frames.has_animation("idle_" + facing) else "idle_S"
	var scale_factor := standing_scale
	if clips != null and clips.display_scales.has(animation):
		scale_factor = float(clips.display_scales[animation])
	elif clips != null and clips.body_heights.has(animation):
		scale_factor = FrameGeometry.TARGET_BODY_HEIGHT / float(clips.body_heights[animation])
	var frame: Texture2D = sprite.sprite_frames.get_frame_texture(animation, 0)
	var pivot := FrameGeometry.RUNTIME_FOOT_PIVOT if frame.get_size() == Vector2(FrameGeometry.RUNTIME_FRAME_SIZE, FrameGeometry.RUNTIME_FRAME_SIZE) else FrameGeometry.FOOT_PIVOT
	sprite.scale = Vector2.ONE * scale_factor
	sprite.position = (frame.get_size() * 0.5 - pivot) * scale_factor + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
	var used: Rect2i = frame.get_image().get_used_rect()
	body_bounds = Rect2(sprite.position + (Vector2(used.position) - frame.get_size() * 0.5) * scale_factor,
		Vector2(used.size) * scale_factor)
	if sprite.sprite_frames.has_animation(animation) and (sprite.animation != animation or not sprite.is_playing()):
		sprite.play(animation)
	sprite.position += walking_lane_offset


func set_material_carry(active: bool) -> void:
	carrying_material = active
	carried_material.visible = active and current_action == "walk" and carried_material.texture != null


func place_pair_labels(side: int) -> void:
	pair_label_side = side
	_apply_label_positions()


func place_safe_labels(horizontal_offset: int, vertical_offset := 0) -> void:
	safe_label_offset = horizontal_offset
	safe_label_vertical = vertical_offset
	_apply_label_positions()


func set_walking_lane(offset: Vector2) -> void:
	sprite.position += offset - walking_lane_offset
	walking_lane_offset = offset


func set_session_badge(badge: String) -> void:
	if session_badge_label.text == badge:
		return
	session_badge_label.text = badge
	session_badge_label.visible = not badge.is_empty()
	session_badge_label.size = session_badge_label.get_combined_minimum_size()
	_apply_label_positions()


func set_label_density(reduced: bool, hidden := false, keep_name := false) -> void:
	name_label.self_modulate.a = 0.0 if hidden or (reduced and session_badge_label.visible and not keep_name) else 1.0
	session_badge_label.self_modulate.a = 0.0 if hidden else 1.0
	cue_label.self_modulate.a = 0.0 if hidden or reduced else 1.0


func label_rects() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for label: Label in [name_label, session_badge_label, cue_label]:
		if label.visible and label.self_modulate.a > 0.0 and not label.text.is_empty():
			result.append(Rect2(global_position + label.position, label.size).grow(2.0))
	return result


func sprite_bounds() -> Rect2:
	return Rect2(global_position + body_bounds.position + walking_lane_offset, body_bounds.size)


func _apply_label_positions() -> void:
	var name_x := -name_label.size.x if pair_label_side < 0 else 0.0 if pair_label_side > 0 else -name_label.size.x / 2.0
	var cue_x := -cue_label.size.x if pair_label_side < 0 else 0.0 if pair_label_side > 0 else -cue_label.size.x / 2.0
	var horizontal_shift := safe_label_offset
	var vertical_shift := safe_label_vertical - (16 if safe_label_offset != 0 else 0)
	name_label.position = Vector2(name_x + horizontal_shift, -120 + vertical_shift)
	var badge_x := -session_badge_label.size.x if pair_label_side < 0 else 0.0 if pair_label_side > 0 else -session_badge_label.size.x * 0.5
	session_badge_label.position = Vector2(badge_x + horizontal_shift, -147 + vertical_shift)
	var cue_y := -177 if session_badge_label.visible else -151
	cue_label.position = Vector2(cue_x + horizontal_shift, cue_y + vertical_shift)


func show_cue(message: String, seconds: float = 2.0) -> void:
	cue_label.text = message
	cue_label.size = cue_label.get_combined_minimum_size()
	_apply_label_positions()
	cue_label.visible = not message.is_empty()
	cue_remaining = seconds


func _process(delta: float) -> void:
	cue_remaining = maxf(0.0, cue_remaining - delta)
	if cue_remaining == 0.0:
		cue_label.visible = false
	if current_action in ["work", "tidy", "share", "friend"]:
		action_clock += delta
		sprite.rotation = sin(action_clock * 6.0) * 0.035
	else:
		sprite.rotation = 0.0
