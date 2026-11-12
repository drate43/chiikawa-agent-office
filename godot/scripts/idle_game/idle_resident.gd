extends Node2D

# Visual actor for the independent idle village. Game decisions and rewards live in idle_village.gd.
const ActionClips := preload("res://scripts/action_clips.gd")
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
var cue_label := Label.new()
var clips: RefCounted
var current_action := ""
var action_clock := 0.0
var cue_remaining := 0.0
var standing_scale := 1.0
var body_bounds := Rect2()
var pair_label_side := 0
var safe_label_offset := 0
var carrying_material := false


func _ready() -> void:
	add_child(sprite)
	carried_material.position = Vector2(27, -38)
	carried_material.scale = Vector2.ONE * 0.16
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
	carried_material.texture = material_texture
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
	standing_scale = FrameGeometry.fit_scale(frames)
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


func play_live_state(state: Dictionary) -> void:
	var status := String(state.get("status", ""))
	var activity := String(state.get("activity", ""))
	if status == "working":
		play_action("live_" + activity if LIVE_ACTIVITY_CLIPS.has(activity) else "live_work",
			Vector2.RIGHT if activity == "debugging" else Vector2.DOWN)
	elif status in ["approval", "input"]:
		play_action("live_waiting", Vector2.DOWN)
	elif status in ["failed", "interrupted"]:
		play_action("live_" + status, Vector2.DOWN)
	else:
		play_action("home", Vector2.DOWN)


func play_action(action: String, direction: Vector2) -> void:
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
		elif action == "work":
			animation = clips.animation_for("grass_pull", facing)
		elif action == "live_work":
			animation = clips.animation_for("idle", "S", "codex_idle")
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
		elif action == "eat":
			animation = clips.animation_for("eating", facing)
		elif action in ["share", "friend"]:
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


func set_material_carry(active: bool) -> void:
	carrying_material = active
	carried_material.visible = active and current_action == "walk" and carried_material.texture != null


func place_pair_labels(side: int) -> void:
	pair_label_side = side
	_apply_label_positions()


func place_safe_labels(horizontal_offset: int) -> void:
	safe_label_offset = horizontal_offset
	_apply_label_positions()


func label_bounds() -> Rect2:
	var bounds := Rect2(global_position + name_label.position, name_label.size)
	if cue_label.visible:
		bounds = bounds.merge(Rect2(global_position + cue_label.position, cue_label.size))
	return bounds


func sprite_bounds() -> Rect2:
	return Rect2(global_position + body_bounds.position, body_bounds.size)


func _apply_label_positions() -> void:
	var name_x := -116 if pair_label_side < 0 else 0 if pair_label_side > 0 else -58
	var cue_x := -240 if pair_label_side < 0 else 0 if pair_label_side > 0 else -120
	var horizontal_shift := safe_label_offset
	var vertical_shift := -16 if safe_label_offset != 0 else 0
	name_label.position = Vector2(name_x + horizontal_shift, -120 + vertical_shift)
	cue_label.position = Vector2(cue_x + horizontal_shift, -151 + vertical_shift)


func show_cue(message: String, seconds: float = 2.0) -> void:
	cue_label.text = message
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
