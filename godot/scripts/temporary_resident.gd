extends "res://scripts/ambient_villager_actor.gd"

# Local child-worker visitor; independent of the three canon actor slots. It wears the background
# resident's eight-direction body (sprite, facing, prop poses, observer fields) but keeps its own
# verified graph routes, so `route`/`pause_remaining` come from the parent and tick() is never used.
signal passage_finished(phase: String)
signal ground_motion(actor: Node2D, before: Vector2, after: Vector2, delta: float)

var passage_phase := ""
var passage_route := PackedVector2Array()
var passage_paused := false

# Cool tints no background resident uses (data/ambient_villagers.json body_tint); the always-on
# status label is the session marker, the tint only keeps a crowd readable.
const RoutePlanner := preload("res://scripts/route_planner.gd")
const RESIDENT_TINTS := ["#cbb8ec", "#a9cdf0"]
# Interior room still (village_house_interior.gd) and other readers of the old single texture.
var candidate_texture: Texture2D
var ambient: Node2D # world.ambient_villagers: booth test, prop list, observer release
var zone_name := ""
var status_label: Label
var home_index := -1
var home_interior: Node2D
var placement_index := 0
var placement_offset := Vector2.ZERO
var stroll_bounds := Rect2()
var stroll_anchor := Vector2.ZERO
var strolling := false
var stroll_when_arrived := false
var stroll_random := RandomNumberGenerator.new()
var greeting_active := false
var greeting_route := PackedVector2Array()
var greeting_label: Label
var foraging_enabled := false
var resource_activity := "researching"
var foraging_point: Node2D
var foraging_points: Array = []
var foraging_graph: AStar2D
var forest_zone_id := 0
var forage_cooldown := 0.0
var forage_tween: Tween
var body_offset := Vector2.ZERO:
	set(value):
		body_offset = value
		queue_redraw()


func set_foraging(enabled: bool, points: Array = [], graph: AStar2D = null, zone_id: int = 0, activity: String = "researching") -> void:
	if foraging_enabled == enabled and (not enabled or resource_activity == activity):
		return
	_release_foraging()
	foraging_enabled = enabled
	resource_activity = activity
	forage_cooldown = 0.0
	status_label.position.y = -132.0 if enabled else -64.0
	if not enabled:
		route.clear()
		return
	set_strolling(false)
	stroll_when_arrived = false
	foraging_points = points
	foraging_graph = graph
	forest_zone_id = zone_id
	route.clear()
	if resource_activity in ["coding", "testing", "debugging", "planning"]:
		_tick_foraging(0.0)


func _release_foraging() -> void:
	if forage_tween != null:
		forage_tween.kill()
	forage_tween = null
	body_offset = Vector2.ZERO
	if is_instance_valid(foraging_point):
		foraging_point.cycle_completed.disconnect(_on_forage_cycle)
		foraging_point.release(get_instance_id())
	foraging_point = null


func _on_forage_cycle(_interaction_id: String) -> void:
	# Seated writing/reading repeats until observed activity changes.
	if resource_activity in ["testing", "planning"]:
		return
	# One bounded game cycle, with no registry/progress/reward mutation.
	_release_foraging()
	forage_cooldown = 3.0


func _exit_tree() -> void:
	_release_foraging()


func _tick_foraging(delta: float) -> void:
	forage_cooldown = maxf(0.0, forage_cooldown - delta)
	if not is_instance_valid(foraging_point):
		_release_foraging()
		route.clear()
	if foraging_point == null:
		if forage_cooldown > 0.0:
			return
		for point in foraging_points:
			# Only the existing reusable target has the hit/exit/three-second return cycle.
			# Static main-actor training points keep their existing behavior.
			if resource_activity == "debugging" and is_instance_valid(point) and point.regrow_seconds <= 0.0:
				continue
			if is_instance_valid(point) and point.reserve(get_instance_id(), resource_activity):
				foraging_point = point
				point.cycle_completed.connect(_on_forage_cycle)
				route = RoutePlanner.plan(foraging_graph, position, forest_zone_id)
				route.append(point.action_position)
				break
		if foraging_point == null:
			forage_cooldown = 1.0
		return
	# A completed shared position waits for its travelling partner without looping the body attack.
	if resource_activity == "debugging" and foraging_point.hunting_finished:
		if forage_tween != null:
			forage_tween.kill()
		forage_tween = null
		body_offset = Vector2.ZERO
		return
	if route.is_empty() and forage_tween == null:
		# The partner may already have restarted this position's prop timeline.
		if foraging_point.animation_state != "working":
			foraging_point.start_work(get_instance_id())
		forage_tween = create_tween().set_loops()
		var pulling := resource_activity == "coding"
		if resource_activity == "debugging":
			# Match the shared target's prepare, attack, and recoil timing on this body.
			forage_tween.tween_property(self, "body_offset", Vector2(-3, -2), 0.25).set_trans(Tween.TRANS_SINE)
			forage_tween.tween_property(self, "body_offset", Vector2(8, 8), 0.55).set_trans(Tween.TRANS_SINE)
			forage_tween.tween_property(self, "body_offset", Vector2.ZERO, 0.45).set_trans(Tween.TRANS_SINE)
			return
		forage_tween.tween_property(self, "body_offset", Vector2(0, 5) if pulling else Vector2(2, -2), 0.25).set_trans(Tween.TRANS_SINE)
		forage_tween.tween_property(self, "body_offset", Vector2(0, -8) if pulling else Vector2(-2, 1), 0.55).set_trans(Tween.TRANS_SINE)
		forage_tween.tween_property(self, "body_offset", Vector2.ZERO, 0.45).set_trans(Tween.TRANS_SINE)


func _ready() -> void:
	super._ready()
	collision_layer = 0 # walks verified graph routes kinematically; never a body others bump into
	set_process(true)
	stroll_random.randomize()
	status_label = Label.new()
	status_label.position = Vector2(-90, -100) # above the 78 px background-resident head
	status_label.size = Vector2(180, 24)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", Color("#304e35"))
	status_label.add_theme_color_override("font_shadow_color", Color("#f8f4dd"))
	status_label.add_theme_constant_override("shadow_offset_x", 1)
	status_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(status_label)
	greeting_label = Label.new()
	greeting_label.position = Vector2(-90, -122)
	greeting_label.size.x = 180.0
	greeting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	greeting_label.add_theme_font_size_override("font_size", 13)
	greeting_label.add_theme_color_override("font_color", Color("#714d83"))
	add_child(greeting_label)


# Called by resident_manager after add_child: the background resident's gray eight-direction art.
func configure_resident_art(art: Dictionary) -> void:
	configure_art(art)
	configure_visual_variant({"body_tint": RESIDENT_TINTS[placement_index % RESIDENT_TINTS.size()]})
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("idle_S"):
		candidate_texture = sprite.sprite_frames.get_frame_texture("idle_S", 0)


func update_visual() -> void:
	super.update_visual()
	sprite.position += body_offset # work/rest bobbing tweens body_offset, as before


func set_strolling(enabled: bool) -> void:
	stroll_when_arrived = enabled
	if not enabled:
		_end_stroll_extras()
	if strolling == enabled:
		return
	strolling = enabled
	route.clear()
	pause_remaining = stroll_random.randf_range(2.0, 4.0) if enabled else 0.0


# Real state (work, passage, greeting, disconnect) always wins over a prop pose or event audience.
func _end_stroll_extras() -> void:
	interacting = false
	interaction_target = Vector2.INF
	interaction_prop = null
	if observing and ambient != null:
		ambient.release_observer(self)
	observing = false


func _process(delta: float) -> void:
	var ground_before := global_position
	_advance_movement(delta)
	velocity = (global_position - ground_before) / delta if delta > 0.0 else Vector2.ZERO
	if velocity.length_squared() > 1.0 and not interacting: # the arrival step already turned to the prop
		face_toward(global_position + velocity)
	elif observing:
		face_toward(observer_origin)
	update_visual()
	ground_motion.emit(self, ground_before, global_position, delta)


func _advance_movement(delta: float) -> void:
	# Arrival/departure owns visual movement, without writing observed worker state.
	if not passage_phase.is_empty():
		if passage_paused:
			return
		var remaining := 105.0 * delta
		while not passage_route.is_empty() and remaining > 0.0:
			var distance := position.distance_to(passage_route[0])
			position = position.move_toward(passage_route[0], remaining)
			remaining -= distance
			if position.distance_to(passage_route[0]) < 0.1:
				passage_route.remove_at(0)
		if passage_route.is_empty():
			var finished := passage_phase
			passage_phase = ""
			passage_finished.emit(finished)
		return
	if home_interior != null and home_interior.try_enter(self):
		return
	if foraging_enabled:
		_tick_foraging(delta)
	# A game-only detour owns movement temporarily; the stroll clock stays intact.
	if greeting_active:
		var remaining := 55.0 * delta
		while not greeting_route.is_empty() and remaining > 0.0:
			var distance := position.distance_to(greeting_route[0])
			position = position.move_toward(greeting_route[0], remaining)
			remaining -= distance
			if position.distance_to(greeting_route[0]) < 0.1:
				greeting_route.remove_at(0)
		return
	if stroll_when_arrived and not strolling and route.is_empty():
		set_strolling(true)
	# An event audience stands still and watches (ambient_villagers.claim_observer).
	if strolling and observing:
		return
	if strolling and route.is_empty():
		pause_remaining = maxf(0.0, pause_remaining - delta)
		if pause_remaining > 0.0:
			return
		interacting = false
		var destination := _stroll_destination()
		if destination == Vector2.INF:
			pause_remaining = 1.0
			return
		route.append(destination)
	var remaining := (55.0 if strolling else 105.0) * delta
	while not route.is_empty() and remaining > 0.0:
		var distance := position.distance_to(route[0])
		position = position.move_toward(route[0], remaining)
		remaining -= distance
		if position.distance_to(route[0]) < 0.1:
			route.remove_at(0)
			if strolling and route.is_empty():
				pause_remaining = stroll_random.randf_range(2.0, 4.0)
				_react_to_prop()


# Short local legs as before, with the background residents' placement rules: never stop inside a
# shop booth (+20 px, ambient_villagers.in_booth), and now and then walk to a nearby prop to react.
func _stroll_destination() -> Vector2:
	interaction_target = Vector2.INF
	interaction_prop = null
	if ambient != null and stroll_random.randf() < 0.35:
		var props := []
		for approach: Vector2 in ambient.prop_targets:
			var leg := approach.distance_to(position)
			if approach.distance_to(stroll_anchor) <= 70.0 and leg <= 60.0 and leg > 12.0 and stroll_bounds.has_point(approach) and not ambient.in_booth(approach, 20.0):
				props.append(approach)
		if not props.is_empty():
			var approach: Vector2 = props[stroll_random.randi_range(0, props.size() - 1)]
			var prop: Dictionary = ambient.prop_targets[approach]
			interaction_target = prop.position
			interaction_kind = prop.kind
			interaction_prop = prop.get("node")
			return approach
	for _attempt in range(6):
		var direction := Vector2.RIGHT.rotated(stroll_random.randf_range(0.0, TAU))
		var destination := position + direction * stroll_random.randf_range(24.0, 60.0)
		destination = stroll_anchor + (destination - stroll_anchor).limit_length(70.0)
		destination = destination.clamp(stroll_bounds.position, stroll_bounds.end)
		if ambient == null or not ambient.in_booth(destination, 20.0):
			return destination
	return Vector2.INF


func _react_to_prop() -> void:
	if interaction_target == Vector2.INF or position.distance_to(interaction_target) > 105.0:
		interaction_target = Vector2.INF
		return
	interacting = true
	# Background residents linger 5-10 s; a resident on call keeps its usual 2-4 s stop.
	interaction_duration = pause_remaining
	face_toward(interaction_target)
	if is_instance_valid(interaction_prop) and interaction_prop.has_method("react_to_ambient"):
		interaction_prop.react_to_ambient()
	interaction_target = Vector2.INF
	interaction_prop = null
