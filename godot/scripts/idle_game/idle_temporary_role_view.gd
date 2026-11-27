extends Node

const CharacterEngine := preload("res://scripts/idle_game/idle_character_engine.gd")
const TrafficRoutes := preload("res://scripts/rules/idle_event_traffic_routes.gd")
const Destinations := preload("res://scripts/idle_game/idle_actor_destinations.gd")
const Resident := preload("res://scripts/idle_game/idle_resident.gd")
const LiveRules := preload("res://scripts/rules/idle_live_session_rules.gd")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const HELPER_ART := "res://data/ambient_villagers.json"
const SPEED := 80.0
const ENTRANCE_CLEARANCE := 48.0
const WALK_CLEARANCE := 40.0
const REPLAN_DELAY := 0.4
const EXIT_MERGE_CLEARANCE := ENTRANCE_CLEARANCE + WALK_CLEARANCE
const CHARACTERS := [
	{"id": "momonga", "name": "모몽가 · 임시 배역", "walk": "res://assets/candidates/momonga_v1_walk_runtime/walk.res"},
	{"id": "shisa", "name": "시사 · 임시 배역", "walk": "res://assets/candidates/shisa_v1_walk_runtime/walk.res"},
]

var world: Node2D
var graph: AStar2D
var entrance_id := -1
var entrance_clearance := ENTRANCE_CLEARANCE
var destination_ids: Array[int] = []
var actors := {}
var clip_ids: Array = []
var helper_frames: SpriteFrames
var exit_leader := ""


func configure(parent: Node2D, path_graph: AStar2D, entry_id: int, destinations: Array[int], selected_clips: Array = [], spawn_clearance: float = ENTRANCE_CLEARANCE) -> void:
	world = parent
	graph = path_graph
	entrance_id = entry_id
	entrance_clearance = maxf(ENTRANCE_CLEARANCE, spawn_clearance)
	destination_ids = destinations.duplicate()
	clip_ids = selected_clips.duplicate()
	set_process(false)


func sync(policy: Dictionary, records: Dictionary, resident_keys: Array, occupied_character_ids: Array = [], occupied_destinations: Dictionary = {}, hidden_sessions: Dictionary = {}, residents: Array = []) -> void:
	var requested := {}
	for slot in policy.get("slots", {}):
		var entry: Dictionary = policy.slots[slot]
		var key := String(entry.get("key", ""))
		if key.is_empty() or key in resident_keys or not records.has(key) or slot not in [0, 1]:
			continue
		requested[key] = int(slot)
	for key in actors.keys():
		var item: Dictionary = actors[key]
		if key in resident_keys:
			_remove(key)
		elif not requested.has(key) and item.phase != "leaving":
			_begin_exit(item)
		elif requested.has(key) and item.phase != "leaving":
			var next_state := LiveRules.classify(records[key])
			item.actor.set_session_badge(CharacterEngine.session_badge(records, key, false, not hidden_sessions.get(key, false)))
			if item.state != next_state:
				item.state = next_state
				if item.phase == "active":
					item.actor.play_live_state(next_state)
					item.actor.show_cue(String(next_state.text), 3600.0)
	var taken := Destinations.occupied([], reserved_destination_ids())
	taken.merge(occupied_destinations)
	for key in requested:
		if actors.has(key) or actors.size() >= 2:
			continue
		var slot: int = requested[key]
		if slot >= destination_ids.size() or not graph.has_point(entrance_id):
			continue
		var entrance := graph.get_point_position(entrance_id)
		if not CharacterEngine.entrance_clear(entrance, residents, actors, entrance_clearance):
			break
		var destination := Destinations.first_free(graph, destination_ids, taken, slot)
		if destination < 0:
			continue
		var ids := graph.get_id_path(entrance_id, destination)
		if ids.is_empty():
			continue
		var character: Dictionary = CHARACTERS[slot]
		var actor := Resident.new()
		actor.position = entrance
		world.add_child(actor)
		var helper: bool = character.id in occupied_character_ids
		if helper and helper_frames == null:
			helper_frames = _load_helper_frames()
		actor.configure("session_helper_%d" % slot if helper else character.id,
			"임시 배역" if helper else character.name, character.walk, [] if helper else clip_ids)
		if helper and helper_frames != null:
			actor.sprite.sprite_frames = helper_frames
			actor.sprite.self_modulate = Color("#c5e7ee") if slot == 0 else Color("#ebd8f1")
			actor.standing_scale = FrameGeometry.fit_scale(helper_frames)
			actor.play_action("rest", Vector2.DOWN)
		actors[key] = {"actor": actor, "phase": "arriving", "ids": ids, "index": 1,
			"state": LiveRules.classify(records[key]), "destination": destination}
		actor.set_session_badge(CharacterEngine.session_badge(records, key, false, not hidden_sessions.get(key, false)))
		taken[destination] = true


func tick(delta: float, residents: Array = [], allows_detour := Callable()) -> void:
	var walkers := residents + walking_actors()
	_select_exit_leader()
	for key in actors.keys():
		var item: Dictionary = actors[key]
		if item.phase == "active":
			continue
		var actor: Node2D = item.actor
		var distance_left := maxf(delta, 0.0) * SPEED
		while distance_left > 0.0 and item.index < item.ids.size():
			var detouring: bool = not item.get("detour_points", PackedVector2Array()).is_empty()
			var target: Vector2 = item.detour_points[0] if detouring else graph.get_point_position(item.ids[item.index])
			var offset := target - actor.position
			var distance := offset.length()
			if distance > 0.0:
				var stride := minf(distance, distance_left)
				var next := actor.position.move_toward(target, stride)
				if item.phase == "leaving" and key != exit_leader and _hold_exit_merge(item, next, stride, walkers, allows_detour):
					break
				if not CharacterEngine.step_clear(actor.position, next, walkers, actor, WALK_CLEARANCE) \
						or ((detouring or item.get("off_graph", false)) and (not allows_detour.is_valid() or not allows_detour.call(actor.position, next))):
					item.blocked_seconds = float(item.get("blocked_seconds", 0.0)) + maxf(delta, 0.0)
					if float(item.blocked_seconds) >= REPLAN_DELAY:
						_plan_detour(item, walkers, allows_detour)
						item.blocked_seconds = 0.0
					if actor.current_action != "look":
						actor.play_action("look", offset)
					break
				if actor.current_action != "walk":
					actor.play_action("walk", offset)
				item.blocked_seconds = 0.0
				actor.position += offset.normalized() * minf(distance, distance_left)
			distance_left -= minf(distance, distance_left)
			if distance > 0.0 and actor.position.distance_to(target) > 0.01:
				break
			actor.position = target
			if detouring:
				item.detour_points.remove_at(0)
				if item.detour_points.is_empty():
					item.index = item.detour_resume_index
					if item.get("detour_rejoins", false):
						item.off_graph = false
			else:
				item.off_graph = false
				item.index += 1
		if item.index >= item.ids.size():
			if item.phase == "leaving":
				_remove(key)
			else:
				item.phase = "active"
				actor.play_live_state(item.state)
				actor.show_cue(String(item.state.text), 3600.0)


# Commit a complete, validated local bypass rather than choosing a new side each
# frame. Only an occupied intermediate node may be skipped; its successor and
# the actual reserved destination remain mandatory (TrafficRoutes contract).
func _plan_detour(item: Dictionary, walkers: Array, allows_detour: Callable) -> void:
	if not allows_detour.is_valid():
		return
	var actor: Node2D = item.actor
	var occupants: Array = []
	for other in walkers:
		if is_instance_valid(other) and other != actor and other.visible:
			occupants.append({"position": CharacterEngine.foot_position(other), "radius": WALK_CLEARANCE})
	# An existing overlap may leave only the direction away from its centre open.
	# Keep the same clearance and validate the whole escape, never cross a centre.
	for occupant: Dictionary in occupants:
		var away: Vector2 = actor.position - occupant.position
		if away.length() >= WALK_CLEARANCE:
			continue
		if away.is_zero_approx():
			away = actor.position - graph.get_point_position(item.ids[item.index])
		if away.is_zero_approx():
			away = Vector2.LEFT
		var escape: Vector2 = occupant.position + away.normalized() * (WALK_CLEARANCE + TrafficRoutes.DETOUR_MARGIN)
		if allows_detour.call(actor.position, escape) and CharacterEngine.step_clear(actor.position, escape, walkers, actor, WALK_CLEARANCE):
			item.detour_points = PackedVector2Array([escape])
			item.detour_resume_index = item.index
			item.detour_rejoins = false
			item.off_graph = true
			return
	var pending: PackedVector2Array = item.get("detour_points", PackedVector2Array())
	var rejoins: bool = pending.is_empty() or item.get("detour_rejoins", false)
	var points := PackedVector2Array()
	var resume := mini(int(item.index) + 2, item.ids.size())
	for index in range(item.index, resume):
		points.append(graph.get_point_position(item.ids[index]))
	if not pending.is_empty():
		points = pending
		resume = item.detour_resume_index
	var direct_clear := func(from: Vector2, to: Vector2) -> bool:
		return CharacterEngine.step_clear(from, to, walkers, actor, WALK_CLEARANCE) and (not item.get("off_graph", false) or allows_detour.call(from, to))
	var route := TrafficRoutes.plan(actor.position, points, occupants, direct_clear, allows_detour)
	if route == points:
		return
	item.detour_points = route
	item.detour_resume_index = resume
	item.detour_rejoins = rejoins
	item.off_graph = true


# Serialize only the final doorway merge, not the entire departure route.
func _select_exit_leader() -> void:
	if actors.has(exit_leader) and actors[exit_leader].phase == "leaving":
		return
	exit_leader = ""
	var nearest := INF
	var entrance := graph.get_point_position(entrance_id)
	for key in actors:
		var item: Dictionary = actors[key]
		if item.phase == "leaving":
			var distance: float = item.actor.position.distance_squared_to(entrance)
			if distance < nearest:
				nearest = distance
				exit_leader = key


func _hold_exit_merge(item: Dictionary, next: Vector2, stride: float, walkers: Array, allows_detour: Callable) -> bool:
	var actor: Node2D = item.actor
	var entrance := graph.get_point_position(entrance_id)
	if next.distance_to(entrance) >= EXIT_MERGE_CLEARANCE:
		return false
	# If already inside the merge, allow a validated outward yield instead of
	# holding a stationary body in the leading assistant's exit path.
	var away := actor.position - entrance
	if away.length() < EXIT_MERGE_CLEARANCE and allows_detour.is_valid() and not away.is_zero_approx():
		var yield_to := actor.position + away.normalized() * stride
		if allows_detour.call(actor.position, yield_to) and CharacterEngine.step_clear(actor.position, yield_to, walkers, actor, WALK_CLEARANCE):
			actor.play_action("walk", away)
			actor.position = yield_to
			item.off_graph = true
			return true
	if actor.current_action != "look":
		actor.play_action("look", entrance - actor.position)
	return true


func walking_actors() -> Array:
	var result := []
	for item: Dictionary in actors.values():
		result.append(item.actor)
	return result


func reserved_destination_ids() -> Array:
	var result := []
	for item: Dictionary in actors.values():
		if item.phase != "leaving":
			result.append(item.destination)
	return result


func snapshot() -> Dictionary:
	var result := {}
	for key in actors:
		result[key] = {"actor": actors[key].actor, "phase": actors[key].phase}
	return result


func _begin_exit(item: Dictionary) -> void:
	item.actor.set_session_badge("")
	item.erase("detour_points")
	item.erase("detour_resume_index")
	item.erase("detour_rejoins")
	item.blocked_seconds = 0.0
	var last_index := clampi(int(item.index) - 1, 0, item.ids.size() - 1)
	var previous_id: int = item.ids[last_index]
	var exit_ids := graph.get_id_path(previous_id, entrance_id)
	item.ids = exit_ids
	item.index = 0
	item.phase = "leaving"


func _remove(key: String) -> void:
	var actor: Node = actors[key].actor
	actor.visible = false
	actor.queue_free()
	actors.erase(key)


func _load_helper_frames() -> SpriteFrames:
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(HELPER_ART))
	if not source is Dictionary or not source.get("art", {}) is Dictionary:
		return null
	var animations: Dictionary = source.art.get("animations", {})
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		for prefix in ["idle", "walk"]:
			var name := "%s_%s" % [prefix, direction]
			var paths: Variant = animations.get(name, [])
			if not paths is Array or paths.is_empty():
				return null
			frames.add_animation(name)
			frames.set_animation_speed(name, 5.0)
			for path in paths:
				var image := Image.load_from_file(ProjectSettings.globalize_path(String(path)))
				if image == null or image.is_empty():
					return null
				frames.add_frame(name, ImageTexture.create_from_image(image))
	return frames
