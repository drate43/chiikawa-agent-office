extends "res://scripts/ambient_villager_actor.gd"

const CharacterEngine := preload("res://scripts/idle_game/idle_character_engine.gd")
const Resident := preload("res://scripts/idle_game/idle_resident.gd")
const WALK_CLEARANCE := 24.0
# Screen-plane spacing around a resident's feet. The taller axis protects the visible torso.
const RESIDENT_PASSING_RADIUS := Vector2(50.0, 73.0)
# From below, an upright resident's head and ears can still cover a small mob.
const RESIDENT_FRONT_PASSING_RADIUS := Vector2(50.0, 110.0)
const PATROL_WAIT_LIMIT := 2.0
const ART_PATH := "res://data/ambient_villagers.json"

var graph: AStar2D
var claimed := false
var cue := Label.new()
var cue_seconds := 0.0
var patrol_wait := 0.0


func configure(path_graph: AStar2D, start_node_id: int, variant: Dictionary = {}) -> bool:
	if path_graph == null or not path_graph.has_point(start_node_id):
		return false
	graph = path_graph
	position = graph.get_point_position(start_node_id)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(ART_PATH))
	if not data is Dictionary or not data.has("art"):
		return false
	configure_art(data.art)
	configure_visual_variant(variant)
	cue.position = Vector2(-55, -150)
	cue.size = Vector2(110, 28)
	cue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cue.add_theme_color_override("font_color", Color("#523b49"))
	cue.add_theme_color_override("font_outline_color", Color("#fff8e9"))
	cue.add_theme_constant_override("outline_size", 3)
	cue.visible = false
	add_child(cue)
	if not claimed:
		update_visual()
	return sprite.sprite_frames != null and sprite.visible


func walk_to(node_id: int) -> bool:
	if graph == null or not graph.has_point(node_id) or claimed or interacting:
		return false
	var from_id := graph.get_closest_point(position)
	var ids := graph.get_id_path(from_id, node_id)
	if ids.is_empty():
		return false
	route.clear()
	for id in ids:
		route.append(graph.get_point_position(id))
	route_index = 0
	patrol_wait = 0.0
	return true


func start_interaction(kind: String, seconds: float, target: Vector2) -> bool:
	if claimed or interacting or not route.is_empty() or kind not in ["bench", "tree", "flower_bush", "bush"] or seconds <= 0.0:
		return false
	interacting = true
	interaction_kind = kind
	interaction_duration = seconds
	pause_remaining = seconds
	velocity = Vector2.ZERO
	face_toward(target)
	update_visual()
	return true


func claim() -> bool:
	if claimed or interacting or not is_visible_in_tree():
		return false
	claimed = true
	observing = true
	route.clear()
	route_index = 0
	velocity = Vector2.ZERO
	update_visual()
	return true


func release() -> void:
	claimed = false
	observing = false
	velocity = Vector2.ZERO
	update_visual()


func say(line: String, seconds: float) -> void:
	cue.text = line
	cue_seconds = maxf(0.0, seconds)
	cue.visible = not line.is_empty() and cue_seconds > 0.0


func tick(delta: float, walkers: Array = [], allows_detour := Callable()) -> void:
	var step := maxf(delta, 0.0)
	if cue_seconds > 0.0:
		cue_seconds = maxf(0.0, cue_seconds - step)
		if cue_seconds == 0.0:
			cue.visible = false
	velocity = Vector2.ZERO
	if interacting:
		pause_remaining = maxf(0.0, pause_remaining - step)
		if pause_remaining == 0.0:
			interacting = false
			interaction_kind = ""
	elif not claimed:
		var distance_left := travel_speed * step
		while distance_left > 0.0 and route_index < route.size():
			var target := route[route_index]
			var offset := target - position
			var distance := offset.length()
			if distance > 0.0:
				var next := position.move_toward(target, distance_left)
				if not _step_clear(next, walkers):
					patrol_wait += step
					if patrol_wait >= PATROL_WAIT_LIMIT:
						route.clear()
						route_index = 0
					elif allows_detour.is_valid():
						var side := offset.normalized().orthogonal() * minf(distance_left * 0.55, 6.0)
						for shift: Vector2 in [side, -side]:
							if allows_detour.call(position, position + shift) \
									and _step_clear(position + shift, walkers):
								position += shift
								face_toward(global_position + shift)
								velocity = shift.normalized() * travel_speed
								break
					break
				patrol_wait = 0.0
				face_toward(global_position + offset)
				velocity = offset.normalized() * travel_speed
				position = next
			distance_left -= minf(distance, distance_left)
			if position.distance_to(target) > 0.01:
				break
			position = target
			route_index += 1
		if route_index >= route.size():
			route.clear()
			route_index = 0
			velocity = Vector2.ZERO
	if not claimed:
		update_visual()


# Standing and claimed mobs remain visible bodies even when their routine is paused.
func resident_step_clear(from: Vector2, to: Vector2, foot_clearance_only := false) -> bool:
	# A patrol in motion already yields to the resident in tick(). Assigning
	# both walkers the avoidance step can pin a resident to a narrow approach.
	if not is_visible_in_tree() or (not claimed and not interacting and not route.is_empty()):
		return true
	if foot_clearance_only:
		return CharacterEngine.clears_foot(from, to, position, WALK_CLEARANCE)
	var radius := RESIDENT_FRONT_PASSING_RADIUS if from.y > position.y else RESIDENT_PASSING_RADIUS
	return _clears_resident_spacing(from, to, position, radius)


static func _clears_resident_spacing(from: Vector2, to: Vector2, center: Vector2, radius: Vector2) -> bool:
	return CharacterEngine.clears_foot((from - center) / radius, (to - center) / radius, Vector2.ZERO, 1.0)


func _step_clear(destination: Vector2, walkers: Array) -> bool:
	if not CharacterEngine.step_clear(position, destination, walkers, self, WALK_CLEARANCE):
		return false
	for actor: Node2D in walkers:
		if actor is Resident and actor.is_visible_in_tree():
			var foot := CharacterEngine.foot_position(actor)
			if not _clears_resident_spacing(position, destination, foot, RESIDENT_PASSING_RADIUS):
				return false
	return true
