extends CharacterBody2D

# Anonymous background actor. It never joins village_agents or owns an interaction slot.
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const DIRECTIONS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
# Game-created wardrobe accents distinguish anonymous residents without changing
# the unapproved source frames, body scale, or eight-direction animation clips.
class Wardrobe extends Node2D:
	var variant := "plain"
	var accent := Color("#639b7e")
	var facing := "S"

	func _draw() -> void:
		var outline := Color("#514b43")
		var side := -1.0 if facing in ["W", "NW", "SW"] else 1.0
		match variant:
			"scarf":
				draw_line(Vector2(-19, 22), Vector2(18, 22), outline, 9.0, true)
				draw_line(Vector2(-19, 22), Vector2(18, 22), accent, 6.0, true)
				draw_line(Vector2(side * 12, 23), Vector2(side * 17, 39), outline, 9.0, true)
				draw_line(Vector2(side * 12, 23), Vector2(side * 17, 39), accent, 6.0, true)
			"satchel":
				draw_line(Vector2(-side * 18, 9), Vector2(side * 23, 34), outline, 5.0, true)
				draw_line(Vector2(-side * 18, 9), Vector2(side * 23, 34), accent.lightened(0.2), 3.0, true)
				var bag := Rect2(Vector2(side * 23 - 10, 28), Vector2(20, 18))
				draw_style_box(_bag_style(outline), bag.grow(1.0))
				draw_style_box(_bag_style(accent), bag)
				draw_line(bag.position + Vector2(2, 6), bag.position + Vector2(18, 6), outline, 1.5, true)
			"hat":
				draw_style_box(_bag_style(outline), Rect2(-19, -31, 38, 16))
				draw_style_box(_bag_style(accent), Rect2(-17, -30, 34, 14))
				draw_line(Vector2(-27, -15), Vector2(27, -15), outline, 8.0, true)
				draw_line(Vector2(-27, -15), Vector2(27, -15), accent, 5.0, true)
				draw_line(Vector2(-16, -18), Vector2(16, -18), Color("#906747"), 4.0, true)

	func _bag_style(color: Color) -> StyleBoxFlat:
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(4)
		return style

var wardrobe := Wardrobe.new()
var sprite := AnimatedSprite2D.new()
var navigation := NavigationAgent2D.new()
var route := PackedVector2Array()
var route_index := 0
var pause_remaining := 0.0
var look_index := -1 # stroll look-around stop (StrollVarietyRules.look_pause); assign_route clears it
var look_seconds := 0.0
var blocked_time := 0.0
var blocked_anchor := Vector2.ZERO
var observing := false
var observer_origin := Vector2.ZERO
var yield_target := Vector2.INF
var facing := "S"
var art_status := ""
var directional_frames_available := false
var unsupported_motion := false
var travel_speed := 44.0
var interaction_target := Vector2.INF
var interacting := false
var interaction_kind := ""
var interaction_prop: Node2D
var pose_animation := "" # venue_visits mob_clip (e.g. eat_S): played instead of idle while standing; cleared by ambient_villagers.release_from_visit
var interaction_duration := 0.0
var sprite_base_position := Vector2.ZERO
var sprite_base_scale := Vector2.ONE


func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	# Core cast never collides with or waits for background residents.
	collision_layer = 8
	collision_mask = 12
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 18.0
	collision.shape = circle
	add_child(collision)
	sprite.name = "Sprite"
	add_child(sprite)
	sprite.add_child(wardrobe)
	navigation.path_desired_distance = 8.0
	navigation.target_desired_distance = 6.0
	add_child(navigation)


func configure_art(art: Dictionary) -> void:
	art_status = String(art.get("status", ""))
	var frames: SpriteFrames = art.get("frames") # already decoded frames shared by temporary residents
	var resource_path := String(art.get("sprites_resource", ""))
	if frames == null and not resource_path.is_empty():
		frames = load(resource_path) as SpriteFrames
	elif frames == null:
		frames = SpriteFrames.new()
		frames.remove_animation("default")
		var animations: Dictionary = art.get("animations", {})
		for animation in animations:
			frames.add_animation(animation)
			frames.set_animation_speed(animation, float(art.get("fps", 5.0)))
			for path in animations[animation]:
				var image := Image.new()
				if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
					frames.add_frame(animation, ImageTexture.create_from_image(image))
	if frames == null or not frames.has_animation("idle_S") or frames.get_frame_count("idle_S") == 0:
		return
	sprite.sprite_frames = frames
	var texture := frames.get_frame_texture("idle_S", 0)
	# Candidate frames are normalized before import. One common runtime scalar preserves
	# clip sizes/pivots; do not fit the S body again or rescale individual directions.
	var scale_factor := float(art.get("display_scale", 1.0))
	var pivot: Array = art.get("foot_pivot", [80, 130])
	sprite.scale = Vector2.ONE * scale_factor
	sprite.position = (texture.get_size() * 0.5 - Vector2(pivot[0], pivot[1])) * scale_factor + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
	sprite_base_position = sprite.position
	sprite_base_scale = sprite.scale
	directional_frames_available = true
	for direction in DIRECTIONS:
		if not frames.has_animation("idle_" + direction) or not frames.has_animation("walk_" + direction) or frames.get_frame_count("walk_" + direction) < 2:
			directional_frames_available = false
	sprite.play("idle_S")


func configure_visual_variant(definition: Dictionary) -> void:
	# self_modulate colors only the body, keeping wardrobe accents readable.
	# Texture alpha, frame proportions, and the shared foot pivot stay unchanged.
	sprite.self_modulate = Color(String(definition.get("body_tint", "#ffffff")))
	wardrobe.variant = String(definition.get("visual_variant", "plain"))
	wardrobe.accent = Color(String(definition.get("accent_color", "#639b7e")))
	wardrobe.queue_redraw()


func assign_route(points: PackedVector2Array) -> void:
	route = points
	route_index = 0
	look_index = -1
	if not route.is_empty():
		navigation.target_position = route[0]


# Call after assign_route: {"index", "seconds"} from StrollVarietyRules.look_pause, or {} for none.
func look_around(look: Dictionary) -> void:
	look_index = int(look.get("index", -1))
	look_seconds = float(look.get("seconds", 0.0))


func tick(delta: float) -> void:
	velocity = Vector2.ZERO
	if observing:
		face_toward(observer_origin)
		update_visual()
		return
	if yield_target != Vector2.INF:
		interacting = false
		navigation.target_position = yield_target
		var next := navigation.get_next_path_position()
		if global_position.distance_to(yield_target) > 6.0 and not navigation.is_navigation_finished():
			velocity = global_position.direction_to(next) * travel_speed
		else:
			# A reached side-step is spent; keeping it froze clustered residents forever.
			yield_target = Vector2.INF
	elif pause_remaining > 0.0:
		pause_remaining = maxf(0.0, pause_remaining - delta)
		if pause_remaining == 0.0:
			interacting = false
	elif route_index < route.size():
		navigation.target_position = route[route_index]
		navigation.get_next_path_position()
		# Graph points under booths/props sit off the navigation mesh; the closest reachable spot counts as arrival.
		if global_position.distance_to(route[route_index]) <= 10.0 or navigation.is_navigation_finished():
			route_index += 1
			if route_index >= route.size():
				route.clear()
				pause_remaining = randf_range(5.0, 10.0) # varied stops keep residents out of step
				if interaction_target != Vector2.INF and global_position.distance_to(interaction_target) <= 105.0:
					interacting = true
					interaction_duration = 10.0 if interaction_kind == "bench" else 5.0 if interaction_kind == "tree" else 6.0
					pause_remaining = interaction_duration
					face_toward(interaction_target)
					if is_instance_valid(interaction_prop) and interaction_prop.has_method("react_to_ambient"):
						interaction_prop.react_to_ambient()
				interaction_target = Vector2.INF
				interaction_prop = null
			elif route_index - 1 == look_index:
				look_index = -1
				pause_remaining = look_seconds
				face_toward(global_position + global_position.direction_to(route[route_index]).orthogonal())
		if route_index < route.size() and pause_remaining <= 0.0:
			navigation.target_position = route[route_index]
			velocity = global_position.direction_to(navigation.get_next_path_position()) * travel_speed
	if velocity.length_squared() > 1.0:
		face_toward(global_position + velocity)
		if blocked_time == 0.0:
			blocked_anchor = global_position
		move_and_collide(velocity * delta)
		# Pressed against another body (head-on residents jitter in place): if 1.5 s of walking
		# gained under 8 px, give up this leg so the manager picks a new one.
		blocked_time += delta
		if blocked_time >= 1.5:
			if global_position.distance_to(blocked_anchor) < 8.0:
				yield_target = Vector2.INF
				route.clear()
				pause_remaining = 0.5
				velocity = Vector2.ZERO
			blocked_time = 0.0
	else:
		blocked_time = 0.0
	update_visual()


func face_toward(point: Vector2) -> void:
	var direction := point - global_position
	if direction.length_squared() > 1.0:
		facing = DIRECTIONS[posmod(roundi(direction.angle() / (PI / 4.0)), 8)]


func update_visual() -> void:
	var animation := ("walk_" if velocity.length_squared() > 1.0 else "idle_") + facing
	if not pose_animation.is_empty() and velocity.length_squared() <= 1.0 and not observing:
		animation = pose_animation
	var available := sprite.sprite_frames != null and sprite.sprite_frames.has_animation(animation) and sprite.sprite_frames.get_frame_count(animation) > 0
	unsupported_motion = not available
	# Never slide a front still sideways or count it as directional walking. Until the
	# missing art arrives, unsupported directions show only a technical footprint.
	sprite.visible = available
	if available and sprite.animation != animation:
		sprite.play(animation)
	# Poses transform the temporary still; the source frames remain untouched.
	sprite.position = sprite_base_position
	sprite.scale = sprite_base_scale
	sprite.rotation = 0.0
	if interacting and not observing:
		var amount := sin((interaction_duration - pause_remaining) * 3.0)
		match interaction_kind:
			"bench":
				sprite.scale.y *= 0.78
				sprite.position.y += 10.0
				sprite.rotation = amount * 0.015
			"tree":
				sprite.position.y -= 3.0
				sprite.rotation = -0.12 + amount * 0.02
			"flower_bush", "bush":
				sprite.scale.y *= 0.88
				sprite.position.y += 6.0
				sprite.rotation = 0.10 + amount * 0.02
			_:
				sprite.rotation = amount * 0.06
	wardrobe.facing = facing
	wardrobe.queue_redraw()
	queue_redraw()


func _draw() -> void:
	if not sprite.visible:
		draw_set_transform(Vector2(0, -4), 0.0, Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, 12.0, Color("#75816e", 0.65))
		draw_set_transform(Vector2.ZERO)
	if interacting:
		draw_circle(Vector2(0, -100), 3.0, Color("#e9dcaa"))
	if observing:
		draw_circle(Vector2(0, -100), 3.0, Color("#e9dcaa"))
