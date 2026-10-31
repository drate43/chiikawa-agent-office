extends Node2D

signal passage_finished(phase: String)
signal ground_motion(actor: Node2D, before: Vector2, after: Vector2, delta: float)

var passage_phase := ""
var passage_route := PackedVector2Array()
var passage_paused := false

# Local child-worker visitor; independent of the three canon actor slots.
const PAJAMA_RESIDENT_PATHS := [
	"res://assets/candidates/resident_mouse_poc/resident_pajama_lavender_v1.png",
	"res://assets/candidates/resident_mouse_poc/resident_pajama_lime_v1.png",
	"res://assets/candidates/resident_mouse_poc/resident_pajama_pink_v1.png",
	"res://assets/candidates/resident_mouse_poc/resident_pajama_white_v1.png",
]
const GRAY_MOB_WALK_PATHS := [
	"res://assets/candidates/gray_mob_gpt_v2_runtime/walk_s_00.png",
	"res://assets/candidates/gray_mob_gpt_v2_runtime/walk_s_01.png",
	"res://assets/candidates/gray_mob_gpt_v2_runtime/walk_s_02.png",
	"res://assets/candidates/gray_mob_gpt_v2_runtime/walk_s_03.png",
]
var candidate_texture: Texture2D
var walk_preview_textures: Array[Texture2D] = []
var walk_preview_elapsed := 0.0
var route := PackedVector2Array()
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
var pause_remaining := 0.0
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
				route = foraging_graph.get_point_path(foraging_graph.get_closest_point(position), forest_zone_id)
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
	candidate_texture = _load_candidate(PAJAMA_RESIDENT_PATHS[placement_index % PAJAMA_RESIDENT_PATHS.size()])
	if placement_index == 0 and OS.get_environment("CHIIKAWA_GRAY_MOB_PREVIEW") == "1":
		for path in GRAY_MOB_WALK_PATHS:
			var frame := _load_candidate(path)
			if frame == null:
				walk_preview_textures.clear()
				break
			walk_preview_textures.append(frame)
		if walk_preview_textures.size() == GRAY_MOB_WALK_PATHS.size():
			candidate_texture = walk_preview_textures[0]
	stroll_random.randomize()
	status_label = Label.new()
	status_label.position = Vector2(-90, -64)
	status_label.size = Vector2(180, 24)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", Color("#304e35"))
	status_label.add_theme_color_override("font_shadow_color", Color("#f8f4dd"))
	status_label.add_theme_constant_override("shadow_offset_x", 1)
	status_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(status_label)
	greeting_label = Label.new()
	greeting_label.position = Vector2(-90, -86)
	greeting_label.size.x = 180.0
	greeting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	greeting_label.add_theme_font_size_override("font_size", 13)
	greeting_label.add_theme_color_override("font_color", Color("#714d83"))
	add_child(greeting_label)


func _load_candidate(path: String) -> Texture2D:
	# Raw local PNG in a .gdignore folder: excluded from imported release assets.
	var candidate_file := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(candidate_file):
		var image := Image.load_from_file(candidate_file)
		if image != null and not image.is_empty():
			return ImageTexture.create_from_image(image)
	return null


func set_strolling(enabled: bool) -> void:
	stroll_when_arrived = enabled
	if strolling == enabled:
		return
	strolling = enabled
	route.clear()
	pause_remaining = stroll_random.randf_range(2.0, 4.0) if enabled else 0.0


func _process(delta: float) -> void:
	var ground_before := global_position
	_advance_movement(delta)
	if not walk_preview_textures.is_empty():
		var movement := global_position - ground_before
		if movement.y > 0.1 and movement.y >= absf(movement.x):
			walk_preview_elapsed += delta
		else:
			walk_preview_elapsed = 0.0
		var frame_index := int(walk_preview_elapsed * 4.0) % walk_preview_textures.size()
		if candidate_texture != walk_preview_textures[frame_index]:
			candidate_texture = walk_preview_textures[frame_index]
			queue_redraw()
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
	if strolling and route.is_empty():
		pause_remaining = maxf(0.0, pause_remaining - delta)
		if pause_remaining > 0.0:
			return
		var direction := Vector2.RIGHT.rotated(stroll_random.randf_range(0.0, TAU))
		var destination := position + direction * stroll_random.randf_range(24.0, 60.0)
		destination = stroll_anchor + (destination - stroll_anchor).limit_length(70.0)
		destination = destination.clamp(stroll_bounds.position, stroll_bounds.end)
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


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 17, Color(0.2, 0.3, 0.2, 0.2))
	draw_set_transform(body_offset)
	if candidate_texture != null:
		draw_texture(candidate_texture, Vector2(-64, -112))
		return
	draw_rect(Rect2(-13, -32, 26, 29), Color("#82999f"))
	draw_circle(Vector2(0, -37), 11, Color("#b4c2c6"))
	draw_circle(Vector2(-4, -38), 1.5, Color("#405359"))
	draw_circle(Vector2(4, -38), 1.5, Color("#405359"))
	draw_line(Vector2(-7, -4), Vector2(-7, 0), Color("#647b83"), 5)
	draw_line(Vector2(7, -4), Vector2(7, 0), Color("#647b83"), 5)

