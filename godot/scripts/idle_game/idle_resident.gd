extends Node2D

# Visual actor for the independent idle village. Game decisions and rewards live in idle_village.gd.
const RamenRoom := preload("res://scripts/idle_game/idle_ramen_room.gd")
const ActionClips := preload("res://scripts/action_clips.gd")
const CastArt := preload("res://scripts/cast_art.gd")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const SteeringRules := preload("res://scripts/rules/steering_rules.gd")
const DIAGONAL_WALK_LEAN := 0.075
const REGISTERED_DIAGONAL_LEAN := 0.145
# The shallower cue keeps the existing scarf, cup and face readable.
const SHALLOW_DIAGONAL_LEAN := 0.11
const WALK_CONTACT_DIAGONAL_LEANS := {
	"shisa": {"NE": DIAGONAL_WALK_LEAN, "NW": DIAGONAL_WALK_LEAN, "SE": REGISTERED_DIAGONAL_LEAN, "SW": REGISTERED_DIAGONAL_LEAN},
	"kani": {"SE": REGISTERED_DIAGONAL_LEAN, "SW": REGISTERED_DIAGONAL_LEAN},
	"rakko": {"NW": REGISTERED_DIAGONAL_LEAN, "SE": SHALLOW_DIAGONAL_LEAN, "SW": REGISTERED_DIAGONAL_LEAN},
	"kurimanju": {"NW": REGISTERED_DIAGONAL_LEAN, "SE": SHALLOW_DIAGONAL_LEAN, "SW": SHALLOW_DIAGONAL_LEAN},
	"momonga": {"NE": DIAGONAL_WALK_LEAN, "NW": DIAGONAL_WALK_LEAN, "SE": REGISTERED_DIAGONAL_LEAN, "SW": REGISTERED_DIAGONAL_LEAN},
}
const LIVE_ACTIVITY_CLIPS := {
	"coding": "grass_pull", "researching": "gathering", "planning": "studying",
	"reviewing": "sticker_work", "testing": "qualification_exam",
	"debugging": "hunting", "waiting_approval": "waiting", "waiting": "waiting"
}

var character_id := ""
var display_name := ""
# The road anchor stays on the route. Sort the body and its parcel at the actual feet.
var _feet := Node2D.new()
var sprite := AnimatedSprite2D.new()
var _everyday_frames: SpriteFrames
var _hunt_frames: SpriteFrames
var carried_material := Sprite2D.new()
var name_label := Label.new()
var session_badge_label := Label.new()
var cue_label := Label.new()
var clips: RefCounted
var current_action := ""
var walking_speed := 0.0
var _passing_heading := Vector2.ZERO
var _step_hold := 0.0
var action_clock := 0.0
var cue_remaining := 0.0
var standing_scale := 1.0
var has_daily_poses := false
var side_walk_foot_pivots := {}
var diagonal_fallbacks: Dictionary[String, StringName] = {}
var profile_contact_x: Dictionary[StringName, float] = {}
var body_bounds := Rect2()
var walking_lane_offset := Vector2.ZERO
var pair_label_side := 0
var safe_label_offset := 0
var safe_label_vertical := 0
var carrying_material := false


func _ready() -> void:
	y_sort_enabled = true
	add_child(_feet)
	_feet.add_child(sprite)
	carried_material.position = Vector2(27, -38)
	carried_material.visible = false
	_feet.add_child(carried_material)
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
	var cue_style := StyleBoxFlat.new()
	cue_style.bg_color = Color("#fff9eae8")
	cue_style.set_corner_radius_all(6)
	cue_style.content_margin_left = 6
	cue_style.content_margin_right = 6
	cue_label.add_theme_stylebox_override("normal", cue_style)
	cue_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cue_label.z_index = 10
	cue_label.visible = false
	add_child(cue_label)


func configure(id: String, label: String, frames_path: String, clip_ids: Array, side_walk: Dictionary = {}, material_texture: Texture2D = null,
		action_index: String = "") -> void:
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
	side_walk_foot_pivots.clear()
	if not side_walk.is_empty():
		_apply_side_walk(frames, side_walk)
	if "_toon_v2/" in action_index:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_filter_walk(frames)
	clips = ActionClips.new(id, clip_ids, action_index)
	clips.merge_into(frames)
	has_daily_poses = frames.has_animation("clip_canon_friend_S")
	for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		var idle_name: String = "idle_" + direction
		var walk_name: String = "walk_" + direction
		if not frames.has_animation(idle_name) and frames.has_animation(walk_name):
			frames.add_animation(idle_name)
			frames.add_frame(idle_name, frames.get_frame_texture(walk_name, 0))
	_everyday_frames = frames
	_hunt_frames = null
	sprite.sprite_frames = frames
	standing_scale = FrameGeometry.fit_scale(frames)
	if id == "momonga" and action_index.is_empty():
		standing_scale = CastArt.fit(frames, id, CastArt.IDLE_ANIMATIONS + CastArt.WALK_ANIMATIONS, true)
	diagonal_fallbacks = CastArt.apply_village_diagonal_fallbacks(frames, id)
	profile_contact_x.clear()
	for direction in WALK_CONTACT_DIAGONAL_LEANS.get(id, {}):
		if diagonal_fallbacks.has(direction):
			var view := diagonal_fallbacks[direction]
			profile_contact_x[view] = CastArt.walk_contact_center_x(frames, view)
	if id == "momonga" and action_index.is_empty():
		for direction in ["E", "W"]:
			var walk := StringName("walk_" + direction)
			var contact_x := CastArt.walk_contact_center_x(frames, walk)
			profile_contact_x[walk] = contact_x
			profile_contact_x[StringName("idle_" + direction)] = contact_x
	if id == "kurimanju" and action_index.is_empty():
		preload("res://scripts/idle_game/idle_kurimanju_poses.gd").apply_standing(frames)
	play_action("rest", Vector2.DOWN)


# Walk resources predate the filtered room and personal animation sheets.
# Convert the local copy once at setup and preserve the original frame durations.
static func _filter_walk(frames: SpriteFrames) -> void:
	for anim: StringName in frames.get_animation_names():
		for i in frames.get_frame_count(anim):
			var texture := frames.get_frame_texture(anim, i)
			if texture == null or texture is AtlasTexture:
				continue
			var pixels := texture.get_image()
			if pixels == null or pixels.has_mipmaps():
				continue
			pixels.generate_mipmaps()
			frames.set_frame(anim, i, ImageTexture.create_from_image(pixels), frames.get_frame_duration(anim, i))


# Only the outfit changes. Keep animation names for event overlays and the
# current stride, pivot, playback rate and texture scale for the actor.
func set_hunt_cape(active: bool) -> void:
	if character_id != "hachiware" or _everyday_frames == null:
		return
	if active and _hunt_frames == null:
		const FOLDER := "res://assets/candidates/hachiware_hunt_v2/"
		var outfit := (load(FOLDER + "walk.res") as SpriteFrames).duplicate() as SpriteFrames
		_filter_walk(outfit)
		ActionClips.new(character_id, ["hunting"], FOLDER + "index.json").merge_into(outfit)
		# Leave other clips available while the scene controller hands the actor back.
		clips.merge_into(outfit)
		_hunt_frames = outfit
	var target := _hunt_frames if active else _everyday_frames
	if target == sprite.sprite_frames:
		return
	var animation := sprite.animation
	var frame := sprite.frame
	var progress := sprite.frame_progress
	var playing := sprite.is_playing()
	sprite.sprite_frames = target
	if not target.has_animation(animation):
		play_action("look", Vector2.DOWN)
		return
	sprite.animation = animation
	if playing:
		sprite.play()
	else:
		sprite.pause()
	sprite.set_frame_and_progress(frame, progress)


func _apply_side_walk(frames: SpriteFrames, side_walk: Dictionary) -> void:
	for side in ["right", "left"]:
		if not side_walk.has(side):
			continue
		var cardinal := "walk_E" if side == "right" else "walk_W"
		var animations: Array[String] = []
		# The resident resources have true profiles. The Usagi pet strips face the camera
		# at an angle, so they belong on the front diagonals.
		if character_id not in ["hachiware", "usagi"] or not frames.has_animation(cardinal) \
				or frames.get_frame_count(cardinal) < 2:
			animations.append(cardinal)
		if character_id == "usagi":
			animations.append("walk_SE" if side == "right" else "walk_SW")
		if animations.is_empty():
			continue
		var strip: Texture2D = load(String(side_walk[side]))
		if strip == null or strip.get_height() != FrameGeometry.FRAME_SIZE \
				or strip.get_width() != FrameGeometry.FRAME_SIZE * 8:
			continue
		var strip_image := strip.get_image()
		var lowest_foot := 0
		for index in range(8):
			var pose := strip_image.get_region(Rect2i(index * FrameGeometry.FRAME_SIZE, 0,
				FrameGeometry.FRAME_SIZE, FrameGeometry.FRAME_SIZE))
			lowest_foot = maxi(lowest_foot, pose.get_used_rect().end.y)
		for animation in animations:
			side_walk_foot_pivots[animation] = lowest_foot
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
	# The presentation can end while the underlying session is still working.
	# Do not replay the last status, prop or test result on the way back.
	if state.get("gesture") == "idle" or status == "disconnected":
		play_action("look", Vector2.DOWN)
	elif status == "working" and test_result in ["passed", "failed"]:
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


# After a sidestep, the next waypoint can be unchanged while the heading is new.
func face_walk(heading: Vector2, passing_delta := 0.0) -> void:
	# A sidestep alternates lateral and forward displacement. Only during
	# passing, aim at their resultant instead of flipping axes on every tick.
	if not heading.is_zero_approx():
		var next := heading.normalized()
		if passing_delta > 0.0 and not _passing_heading.is_zero_approx() and _passing_heading.normalized().dot(next) > -0.7:
			_passing_heading = _passing_heading.lerp(next, 1.0 - exp(-passing_delta / 0.13))
			heading = _passing_heading
			var octant := SteeringRules.DIRECTIONS.find(String(sprite.animation).get_slice("_", 1))
			if octant >= 0 and absf(heading.angle_to(Vector2.from_angle(octant * PI / 4))) < deg_to_rad(32):
				heading = Vector2.from_angle(octant * PI / 4)
		else:
			_passing_heading = next
	if current_action != "walk" or (not heading.is_zero_approx() and String(sprite.animation).get_slice("_", 1) != SteeringRules.facing_for(heading)):
		play_action("walk", heading)


# Short strides at departure and arrival keep the feet in time with translation.
func walking_step(waypoint: Vector2, destination: Vector2, top_speed: float, delta: float, lane_step := Vector2.ZERO) -> Dictionary:
	var arrival_scale := clampf(position.distance_to(destination) / 28.0, 0.44, 1.0)
	var desired_speed := top_speed * arrival_scale
	var speed := move_toward(walking_speed, desired_speed, top_speed * 3.5 * delta)
	var forward := position.move_toward(waypoint, speed * delta) - position
	# At a corner the old side offset can point straight down the new leg.
	# During acceleration, let the road anchor catch up without a backstep.
	var remaining := position.distance_to(waypoint)
	if remaining > walking_lane_offset.length() and forward.dot(forward + lane_step) < 0.0:
		var heading := forward.normalized()
		var recovery := maxf(0.0, walking_lane_offset.dot(heading)) * forward.length() / remaining
		lane_step -= heading * (lane_step.dot(heading) + recovery)
	# The visible foot travels both along the road and across it in the same frame.
	var distance := (forward + lane_step).length()
	if not lane_step.is_zero_approx() and distance > speed * delta:
		var ratio := speed * delta / distance
		forward *= ratio
		lane_step *= ratio
	return {"position": position + forward, "speed": speed, "lane": walking_lane_offset + lane_step,
		"motion": forward + lane_step}


func walk_toward_waypoint(waypoint: Vector2, destination: Vector2, top_speed: float, normal_speed: float, delta: float) -> void:
	apply_walking_step(walking_step(waypoint, destination, top_speed, delta), normal_speed, delta)


func apply_walking_step(step: Dictionary, normal_speed: float, delta: float) -> void:
	walking_speed = step.speed
	if current_action == "walk" and delta > 0.0:
		# A shortened step or a held position should advance only as far as the actor moved.
		sprite.speed_scale = clampf(Vector2(step.motion).length() / (normal_speed * delta), 0.0, 1.0)
	else:
		sprite.speed_scale = clampf(walking_speed / normal_speed, 0.36, 1.0)
	set_walking_lane(step.lane)
	position = step.position


func play_action(action: String, direction: Vector2) -> void:
	var continuing_walk := action == "walk" and (current_action == "walk" or _step_hold > 0.0)
	if _step_hold > 0.0:
		sprite.speed_scale = 1.0
		_step_hold = 0.0
	if action != "walk":
		_passing_heading = Vector2.ZERO
	if not continuing_walk:
		sprite.speed_scale = 1.0
		walking_speed = 0.0
	if action != "walk":
		set_walking_lane(Vector2.ZERO)
	current_action = action
	carried_material.visible = carrying_material and action == "walk" and carried_material.texture != null
	carried_material.position.x = -27 if direction.x < -0.25 else 27
	action_clock = 0.0
	pair_label_side = 0
	safe_label_offset = 0
	if sprite.sprite_frames == null:
		_apply_label_positions()
		return
	var facing := "S"
	if absf(direction.x) > absf(direction.y) * 1.5:
		facing = "E" if direction.x >= 0.0 else "W"
	elif direction.y < -0.25:
		facing = "N"
	var animation := ""
	if action == "walk":
		var walk_facing := SteeringRules.facing_for(direction) if not direction.is_zero_approx() else facing
		animation = diagonal_fallbacks.get(walk_facing, StringName("walk_" + walk_facing))
		if not sprite.sprite_frames.has_animation(animation):
			animation = "walk_" + facing
	# The old leisure strips contain food or a guitar. At an ordinary stop
	# keep hands empty; a contextual habit can briefly take over the sprite.
	if action == "leisure" or (action == "live_work" and character_id == "usagi"):
		animation = "idle_" + facing
	elif has_daily_poses and action in ["friend", "share"]:
		# Keep the snack consistent when the pudding gesture begins and ends.
		animation = "idle_" + facing if action == "share" and character_id == "usagi" else "clip_canon_" + action + "_S"
	if not has_daily_poses and clips != null:
		var choice := ""
		match action:
			"friend" when character_id in ["shisa", "kurimanju"]:
				# Their conversation supplies its own gestures at the speaker's turn.
				animation = "idle_" + facing
			"friend","live_test_passed":
				choice = "cute_pose" if character_id == "momonga" else "signature_reaction"
			"share","shared_meal":
				choice = {"kani":"rice_ball","rakko":"dessert"}.get(character_id,"")
				if character_id == "kurimanju" and action == "share":
					choice = "snack"
			"study":
				choice = {"kani":"book","rakko":"mentor","shisa":"study"}.get(character_id,"")
		var clip := "clip_%s_v1_%s_S" % [character_id,choice]
		if not choice.is_empty() and sprite.sprite_frames.has_animation(clip):
			animation = clip
	if animation.is_empty() and clips != null:
		if action == "cushion" or action == "sleep":
			animation = sleep_animation()
		elif action == "wake":
			animation = clips.animation_for("waking_up", "S", "waking_up")
		elif character_id == "rakko" and action in ["work", "work_hard", "work_unique", "live_coding"]:
			animation = clips.animation_for("grass_pull", "S", "rakko_dir05_grass_pull")
		elif action == "work":
			animation = clips.animation_for("grass_pull", facing)
		elif action == "work_hard":
			animation = clips.animation_for("grass_pull_hard", "S", "grass_pull_hard")
		elif action == "work_unique":
			animation = clips.animation_for(character_id + "_unique_01", "S", character_id + "_unique_01")
		elif action == "live_work" or (character_id == "shisa" and action in ["live_planning", "live_testing", "bookbrowse"]):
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
		elif action == "shade":
			# Only an authored seat pose applies here. With no seat clip, face
			# the other resident via the directional idle fallback below.
			animation = "clip_shade_seat_local_S"
		elif action == "labor_collect":
			animation = clips.animation_for("gathering", facing)
		elif action == "labor_stickers":
			animation = clips.animation_for("sticker_work", facing)
		elif action == "labor_scout":
			animation = clips.animation_for("hunting", "E")
		elif action == "garden_tend":
			animation = clips.animation_for("gathering", "S", "garden_look_local")
		elif action == "tidy":
			animation = clips.animation_for("gathering", facing)
		elif action == "garden_flower":
			animation = clips.animation_for("surprised", facing, "surprised")
		elif action == "garden_receive":
			animation = clips.animation_for("receive_reward", facing)
		elif action == "study":
			animation = clips.animation_for("studying", facing)
		elif action == "book_offer" and character_id == "kani":
			animation = "clip_kani_v1_offer_S"
		elif action == "bookseller" and character_id == "kani":
			animation = clips.animation_for("studying", "S", "kani_v1_sort_books")
		elif action == "bookbrowse":
			var reading: String = {"kani": "kani_v1_book", "rakko": "rakko_v1_read"}.get(character_id, "")
			animation = clips.animation_for("studying", "S" if not reading.is_empty() else facing, reading)
		elif action == "eat":
			animation = "clip_%s_S" % RamenRoom.meal_clip(character_id)
		elif action == "shared_meal":
			animation = clips.animation_for("eating", facing, "eating" if character_id == "kurimanju" else "")
		elif action in ["share", "friend", "look", "explore_look"]:
			animation = "idle_" + facing
	if animation.is_empty() or not sprite.sprite_frames.has_animation(animation):
		animation = "idle_" + facing if sprite.sprite_frames.has_animation("idle_" + facing) else "idle_S"
	var scale_factor := animation_scale(animation)
	var frame: Texture2D = sprite.sprite_frames.get_frame_texture(animation, 0)
	var pivot := FrameGeometry.RUNTIME_FOOT_PIVOT if frame.get_size() == Vector2(FrameGeometry.RUNTIME_FRAME_SIZE, FrameGeometry.RUNTIME_FRAME_SIZE) else FrameGeometry.FOOT_PIVOT
	pivot.y = float(side_walk_foot_pivots.get(animation, pivot.y))
	pivot.x = profile_contact_x.get(StringName(animation), pivot.x)
	var diagonal := animation.get_slice("_", 1) if action == "walk" else ""
	var lean := 0.0
	if diagonal in diagonal_fallbacks:
		var contact_leans: Dictionary = WALK_CONTACT_DIAGONAL_LEANS.get(character_id, {})
		lean = contact_leans.get(diagonal, DIAGONAL_WALK_LEAN)
		if diagonal.ends_with("W"):
			lean = -lean
	# Only reflect poses whose movable scarf or tail trails the turn. The front
	# Rakko scar and the everyday props keep their authored side.
	sprite.flip_h = diagonal in diagonal_fallbacks and (character_id == "momonga"
		and diagonal in ["NW", "SW"] or character_id == "rakko" and diagonal == "NW")
	if sprite.flip_h:
		pivot.x = frame.get_width() - pivot.x
	# Apply the direction cue around the contact point. Horizontal shear leaves
	# the feet at their original height and the actor's route position untouched.
	var pose := Transform2D(Vector2(scale_factor, 0.0), Vector2(-lean, 1.0) * scale_factor, Vector2.ZERO)
	pose.origin = pose.basis_xform(frame.get_size() * 0.5 - pivot) + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
	sprite.transform = pose
	var used: Rect2i = frame.get_image().get_used_rect()
	var used_position := Vector2(used.position)
	if sprite.flip_h:
		used_position.x = frame.get_width() - used.end.x
	body_bounds = pose * Rect2(used_position - frame.get_size() * 0.5, Vector2(used.size))
	_apply_label_positions()
	if sprite.sprite_frames.has_animation(animation) and (sprite.animation != animation or not sprite.is_playing()):
		var old_frame_count := sprite.sprite_frames.get_frame_count(sprite.animation) if continuing_walk and sprite.is_playing() else 0
		var cycle := (sprite.frame + sprite.frame_progress) / old_frame_count if old_frame_count > 0 else 0.0
		# The eight-cell pet strips show the same step pattern twice, at the base gait cadence.
		var old_cycles := 2 if side_walk_foot_pivots.has(sprite.animation) else 1
		var next_cycles := 2 if side_walk_foot_pivots.has(animation) else 1
		sprite.play(animation)
		if old_frame_count > 0 and animation.begins_with("walk_"):
			if old_cycles != next_cycles:
				cycle = fposmod(cycle * old_cycles, 1.0) / next_cycles
			var frame_phase := cycle * sprite.sprite_frames.get_frame_count(animation)
			sprite.set_frame_and_progress(floori(frame_phase), fposmod(frame_phase, 1.0))


func sleep_animation() -> String:
	return clips.animation_for("sleeping", "S", "context_sleeping") if clips != null else ""


func animation_scale(animation: String) -> float:
	if clips != null and clips.display_scales.has(animation):
		return float(clips.display_scales[animation])
	if clips != null and clips.body_heights.has(animation):
		return FrameGeometry.TARGET_BODY_HEIGHT / float(clips.body_heights[animation])
	return standing_scale


func pose_home_view(view: AnimatedSprite2D, contact: Vector2, room_scale: float,
		sleeping: bool, mirror_sleep: bool = false) -> void:
	view.hide()
	view.sprite_frames = sprite.sprite_frames
	var animation := sleep_animation() if sleeping else "idle_S"
	if animation.is_empty() or view.sprite_frames == null or not view.sprite_frames.has_animation(animation):
		return
	var frame := view.sprite_frames.get_frame_texture(animation, 0)
	var size := frame.get_size()
	var pivot := FrameGeometry.RUNTIME_FOOT_PIVOT if size.x == FrameGeometry.RUNTIME_FRAME_SIZE else FrameGeometry.FOOT_PIVOT
	view.scale = Vector2.ONE * animation_scale(animation) * room_scale
	view.flip_h = sleeping and mirror_sleep
	view.position = contact + (size * 0.5 - pivot) * view.scale
	view.show()
	view.play(animation)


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


# A brief stop on the road keeps the same visible feet. Actual arrivals
# still use play_action directly to stand on their assigned mark.
func pause_on_lane(action: String, direction: Vector2, passing_delta := 0.0) -> void:
	# Stop immediately in the simulation. A momentary yield freezes the
	# planted foot, while a sustained stop transitions into the idle pose.
	if passing_delta > 0 and (current_action == "walk" or _step_hold > 0.0) and _step_hold + passing_delta < 0.12:
		_step_hold += passing_delta
		current_action = action
		walking_speed = 0.0
		sprite.speed_scale = 0.0
		return
	if current_action == action and _step_hold == 0.0:
		return
	var lane := walking_lane_offset
	play_action(action, direction)
	set_walking_lane(lane)


func set_walking_lane(offset: Vector2) -> void:
	_feet.position = offset
	walking_lane_offset = offset
	_apply_label_positions()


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
			# A name already has the font's line spacing. Painted badges
			# and bubbles need a little extra room around their borders.
			var box := Rect2(global_position + label.position, label.size)
			result.append(box if label == name_label else box.grow(2.0))
	return result


func sprite_bounds() -> Rect2:
	return Rect2(global_position + body_bounds.position + walking_lane_offset, body_bounds.size)


func _apply_label_positions() -> void:
	var name_x := -name_label.size.x if pair_label_side < 0 else 0.0 if pair_label_side > 0 else -name_label.size.x / 2.0
	var cue_x := -cue_label.size.x if pair_label_side < 0 else 0.0 if pair_label_side > 0 else -cue_label.size.x / 2.0
	# During a pass the road anchor and the drawn resident can be a full
	# body width apart. Attach all three lines to the visible head.
	var head_y := body_bounds.position.y - name_label.size.y - 7.0 if body_bounds.has_area() else -120.0
	var origin := walking_lane_offset + Vector2(safe_label_offset, head_y + safe_label_vertical)
	name_label.position = origin + Vector2(name_x, 0)
	var badge_x := -session_badge_label.size.x if pair_label_side < 0 else 0.0 if pair_label_side > 0 else -session_badge_label.size.x * 0.5
	session_badge_label.position = origin + Vector2(badge_x, -29)
	cue_label.position = origin + Vector2(cue_x, -59 if session_badge_label.visible else -31)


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
	action_clock += delta
