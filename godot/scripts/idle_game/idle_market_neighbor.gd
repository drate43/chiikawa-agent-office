extends Node2D

# Unnamed passers use the actual road network, without leasing a resident or session.
const EngineRules := preload("res://scripts/idle_game/idle_character_engine.gd")
const Steering := preload("res://scripts/rules/steering_rules.gd")
# A row is a single camera direction in the render, independent of steering octant order.
const ROWS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const CELL := 256
const PIVOT := Vector2(128, 228)
const STEPS := 8
const Geometry := preload("res://scripts/frame_geometry.gd")
# Each model has its own idle and walk sheets. A cycle covers two footfalls.
const MODELS := [
	{"id": "round", "style": "A quiet reader. Look for the bookstall, study yard or a shady lane.", "speed": 40.0, "stride": 85.44},
	{"id": "point", "style": "A sociable shopper. Visit the square, market, ramen shop and pochette stall.", "speed": 42.0, "stride": 110.36},
	{"id": "long", "style": "An energetic explorer. Explore the field edges and the longer east and west paths.", "speed": 45.0, "stride": 76.54},
]
const FOLDER := "res://assets/candidates/v2_gray_passers/"
# Plan around the full body. At a tight corner, leave room to escape a
# turning resident even if they have already entered the wider margin.
const BODY_CLEARANCE := Geometry.TARGET_BODY_HEIGHT
const CLEARANCE := 44.0
const YIELD_SPEED := 64.0
const MAX_LEAD_SPEED := 96.0
const SPAWNS := [Vector2(379, 370), Vector2(789, 374), Vector2(1045, 714)]
const WAIT_FOR_WORKER := 1.5
const WAIT_FOR_CHOICE := 1.6
# Common, walkable road junctions. The IDs come from the current village graph.
const PLACES := {
	5102: "cave approach", 4: "west crossroads", 95: "shade path", 84: "study yard",
	11: "market lane", 5404: "bookstall lane", 14: "pochette stall lane", 20: "east bend",
	52: "square", 56: "ramen shop approach", 5212: "south field lane", 5215: "field corner",
}
const ROAD_AREA := Rect2(150, 175, 1130, 650)
const ENTRY := 0

var model: Dictionary
var stride: float
var _body_bounds: Rect2
var _foot_edge: Vector2
var _idle_sheet: Texture2D
var _walk_sheet: Texture2D
var sprite := Sprite2D.new()
var role := ""
var destination := -1
var path := PackedVector2Array()
var visits := 0
var recent: Array[int] = []
var _avoid := -1
var _waiting := 0.0
var _retry := 0.0
var _pending: Array = []
var _distance := 0.0
var _blocked := 0.0
var _detour := Vector2.INF
var _detour_speed := YIELD_SPEED
var facing := "S"


func configure(index: int, field_radius := 8.0) -> void:
	model = MODELS[index]
	_idle_sheet = load(FOLDER + model.id + "_idle.png")
	_walk_sheet = load(FOLDER + model.id + ".png")
	role = "mob/%d" % (index + 1)
	position = SPAWNS[index]
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.offset = -PIVOT
	sprite.region_enabled = true
	sprite.region_filter_clip_enabled = true
	var idle := _idle_sheet.get_image()
	var front := idle.get_region(Rect2i(0, 0, CELL, CELL))
	var height := Geometry.body_height(front)
	var ratio := Geometry.TARGET_BODY_HEIGHT / float(height) if height > 0 else 1.0
	sprite.scale = Vector2.ONE * ratio
	stride = model.stride * ratio
	# Use all eight silhouettes for stable label placement. The walk cycle
	# lifts the ears up to 3 display pixels above the standing pose.
	var box := front.get_used_rect()
	for row in range(1, ROWS.size()):
		box = box.merge(idle.get_region(Rect2i(0, row * CELL, CELL, CELL)).get_used_rect())
	_body_bounds = Rect2((Vector2(box.position) - PIVOT) * ratio, Vector2(box.size) * ratio).grow_side(SIDE_TOP, 3.0)
	_foot_edge = Vector2(maxf(0.0, _body_bounds.size.x * 0.5 - field_radius), 0.0)
	add_child(sprite)
	_stand()


func _walk(step: Vector2, distance: float) -> void:
	if not step.is_zero_approx():
		facing = Steering.facing_for(step)
	# Advance by distance rather than time, including during an evasive sidestep.
	_distance = fposmod(_distance + distance, stride)
	var column := mini(STEPS - 1, int(_distance * STEPS / stride))
	_show_frame(_walk_sheet, column)


func _stand() -> void:
	_show_frame(_idle_sheet, 0)


func _show_frame(sheet: Texture2D, column: int) -> void:
	sprite.texture = sheet
	sprite.region_rect = Rect2(column * CELL, ROWS.find(facing) * CELL, CELL, CELL)


# Build a private A* view of actual roads at the decision point. Props, disabled
# junctions and feet can change; never edit the graph shared by residents.
func _roads(world: Node, walkers: Array) -> AStar2D:
	var graph := AStar2D.new()
	graph.add_point(ENTRY, position)
	var roads: AStar2D = world.path_graph
	# The village already expands blockers by its shared field radius.
	var blocks: Array = world._exploration_blockers().map(func(rect: Rect2):
		return rect.grow_individual(_foot_edge.x, 0.0, _foot_edge.x, 0.0))
	for id in roads.get_point_ids():
		var point := roads.get_point_position(id)
		if id == ENTRY or not ROAD_AREA.has_point(point) or roads.is_point_disabled(id):
			continue
		if not EngineRules.step_clear(point, point, walkers, self, BODY_CLEARANCE):
			continue
		graph.add_point(id, point)
		if point.distance_to(position) <= 155.0 and world._field_segment_clear(position, point, blocks) \
				and EngineRules.step_clear(position, point, walkers, self, BODY_CLEARANCE):
			graph.connect_points(ENTRY, id)
		for other in roads.get_point_connections(id):
			if other == ENTRY or not graph.has_point(other):
				continue
			var end := graph.get_point_position(other)
			if world._field_segment_clear(point, end, blocks) \
					and EngineRules.step_clear(point, end, walkers, self, BODY_CLEARANCE):
				graph.connect_points(id, other)
	return graph


func _choices(world: Node, walkers: Array, sky: Dictionary) -> Array[Dictionary]:
	var graph := _roads(world, walkers)
	var options: Array[Dictionary] = []
	var returns: Array[Dictionary] = []
	for id: int in PLACES:
		if not graph.has_point(id) or id == _avoid:
			continue
		if world.gray_passers.any(func(other): return other != self and other.visible and other.destination == id):
			continue
		var end := graph.get_point_position(id)
		if position.distance_to(end) < 115.0:
			continue
		var points := graph.get_point_path(ENTRY, id)
		if points.is_empty():
			continue
		var distance := 0.0
		for i in range(1, points.size()):
			distance += points[i - 1].distance_to(points[i])
		var nearby := 0
		for actor: Node2D in walkers:
			if actor != self and actor.visible and EngineRules.foot_position(actor).distance_to(end) < 130.0:
				nearby += 1
		points.remove_at(0)
		# Favor shorter trips in rain. On dry days prefer open, less crowded lanes.
		var score := distance + nearby * (38.0 if sky.raining else 105.0)
		var option := {"id": id, "path": points, "distance": distance, "nearby": nearby, "score": score}
		if id in recent:
			returns.append(option)
		else:
			options.append(option)
	options.sort_custom(func(a, b): return a.score < b.score)
	# A blocked junction can leave only the way back. Preserve visit history.
	if options.size() < 2:
		returns.sort_custom(func(a, b): return recent.find(a.id) < recent.find(b.id))
		options.append_array(returns.slice(0, 2 - options.size()))
	if options.size() > 5:
		options.resize(5)
	return options


func _prompt(options: Array[Dictionary], sky: Dictionary, walkers: Array) -> String:
	var nearby := walkers.filter(func(other):
		return other != self and other.visible and EngineRules.foot_position(other).distance_to(position) < 130.0).size()
	var history := recent.map(func(id: int): return PLACES[id])
	var prompt := "Gray passer %s. %s, %s. Last stops: %s. %d nearby now. Pick one free destination. " % [
		role, sky.period, "rain" if sky.raining else "clear", ", ".join(history) if not history.is_empty() else "none", nearby]
	prompt += String(model.style) + " In rain prefer a short walk. Avoid crowded paths.\n"
	for i in options.size():
		var option := options[i]
		prompt += "%s. %s, %ds walk, %d nearby\n" % ["ABCDE"[i], PLACES[option.id], ceili(option.distance / model.speed), option.nearby]
	return prompt


func cancel_choice(qwen: RefCounted) -> void:
	if not _pending.is_empty():
		qwen.take(role)
	_pending = []
	_waiting = 0.0


func _choose(delta: float, walkers: Array, sky: Dictionary, world: Node) -> void:
	var qwen = world.resident_qwen
	var enabled: bool = world.settings.resident_qwen and qwen.ready
	var context := [world.path_graph.get_instance_id(), sky.period, sky.raining, visits, position]
	var reply := {}
	_waiting += delta
	if not _pending.is_empty():
		var valid := enabled and context == _pending and _waiting <= WAIT_FOR_CHOICE
		if valid and not qwen.has_reply(role):
			return
		reply = qwen.take(role)
		if not valid or reply.get("context", []) != context:
			reply.clear()
	elif enabled and not qwen.available(role) and _waiting < WAIT_FOR_WORKER:
		return
	# Recompute after inference: a free lane can fill while the worker is busy.
	var options := _choices(world, walkers, sky)
	if options.is_empty():
		cancel_choice(qwen)
		_avoid = -1
		_retry = 0.35
		return
	if enabled and _pending.is_empty() and qwen.available(role) and options.size() >= 2:
		# Keep the rule's cost ordering private. Rotate the same options together
		# with their labels so rank A is not always the shortest route.
		var offset := (visits + int(role.get_slice("/", 1))) % options.size()
		var offered := options.slice(offset)
		offered.append_array(options.slice(0, offset))
		var actions: Array[String] = []
		for option in offered:
			actions.append(str(option.id))
		_pending = context
		_waiting = 0.0
		qwen.submit(role, context, actions, "", _prompt(offered, sky, walkers))
		return
	var selected := options[0]
	for option in options:
		if reply.get("action") == str(option.id) and str(option.id) in reply.get("actions", []):
			selected = option
			qwen.mob_accepted += 1
			print_verbose("Mob Qwen selected %s / %s (rule: %s)" % [role, PLACES[selected.id], PLACES[options[0].id]])
			break
	destination = selected.id
	path = selected.path
	_avoid = -1
	_pending = []
	_waiting = 0.0


func _abandon() -> void:
	_avoid = destination
	destination = -1
	path.clear()
	_detour = Vector2.INF
	_blocked = 0.0
	_stand()


# Reserve the visible body for label placement, not the transparent cell.
func bounds() -> Rect2:
	return Rect2(position + _body_bounds.position, _body_bounds.size)


# A sidestep can leave the center line. Check both edges of the feet
# against the same walkable land and props as a planned journey.
func _fits_verge(from: Vector2, to: Vector2, allowed: Callable) -> bool:
	if not ROAD_AREA.has_point(to) or not allowed.call(from, to):
		return false
	return allowed.call(from - _foot_edge, to - _foot_edge) and allowed.call(from + _foot_edge, to + _foot_edge)


# Yield to all active actors. Only choose a shortcut if the land, facilities
# and next interval are all clear. Never reserve the path for a background visit.
func _yield_path(goal: Vector2, walkers: Array, allowed: Callable) -> void:
	if _blocked >= 1.5:
		_abandon()
		return
	var normal := position.direction_to(goal).orthogonal()
	for sign_value in [1.0, -1.0]:
		var side := position + normal * float(sign_value) * (BODY_CLEARANCE + 6.0)
		if not EngineRules.step_clear(position, side, walkers, self, BODY_CLEARANCE) \
				or not EngineRules.step_clear(side, goal, walkers, self, BODY_CLEARANCE):
			continue
		if _fits_verge(position, side, allowed) and _fits_verge(side, goal, allowed):
			_detour = side
			_detour_speed = YIELD_SPEED
			return


# Move to the nearer verge before an approaching resident reaches our feet.
# Keep a chosen side until another walker blocks it.
func give_way(foot: Vector2, motion: Vector2, walkers: Array, allowed: Callable) -> void:
	if position.distance_squared_to(foot) > 200.0 * 200.0:
		return
	var offset := position - foot
	if offset.dot(motion) <= 0.0 or offset.length() > motion.length() * 1.6 + BODY_CLEARANCE:
		return
	var normal := motion.normalized().orthogonal()
	var lateral := offset.dot(normal)
	var gap := CLEARANCE if offset.length() < BODY_CLEARANCE else BODY_CLEARANCE
	if absf(lateral) >= gap:
		return
	# A resident can accelerate after a pause. Check the remaining sidestep
	# relative to their new velocity instead of testing against a fixed foot.
	if _detour.is_finite():
		var remaining := position.distance_to(_detour) / _detour_speed
		if EngineRules.clears_foot(position, _detour - motion * maxf(remaining, 0.25), foot, gap):
			return
	if lateral < 0.0:
		normal = -normal
	for sign_value: float in [1.0, -1.0]:
		var step := normal * (sign_value * (gap + 6.0) - absf(lateral))
		var side := position + step
		var duration := step.length() / YIELD_SPEED
		if EngineRules.clears_foot(position, side - motion * duration, foot, gap):
			if _fits_verge(position, side, allowed) and _try_yield(side, duration, walkers, allowed):
				return
		# At a corner the full diagonal can cross a building. Advance only a
		# short safe leg, then reassess the resident's heading on the next tick.
		var velocity := step / duration + motion.limit_length(MAX_LEAD_SPEED)
		for span: float in [duration, minf(duration, 0.25)]:
			var diagonal := position + velocity * span
			if _fits_verge(position, diagonal, allowed) and _try_yield(diagonal, span, walkers, allowed):
				return
	# In a narrow gap, back out along the closest free direction.
	for angle: float in [0.0, PI / 6, -PI / 6, PI / 3, -PI / 3]:
		var back := position + offset.normalized().rotated(angle) * 24.0
		if _fits_verge(position, back, allowed) and _try_yield(back, 0.25, walkers, allowed):
			return


func _try_yield(side: Vector2, duration: float, walkers: Array, allowed: Callable) -> bool:
	if not EngineRules.step_clear(position, side, walkers, self, BODY_CLEARANCE):
		return false
	if not path.is_empty() and not _fits_verge(side, path[0], allowed):
		_abandon()
	_detour = side
	_detour_speed = position.distance_to(side) / duration
	_blocked = 0.0
	return true


func tick(delta: float, walkers: Array, allowed: Callable, sky: Dictionary, world: Node) -> void:
	if _detour.is_finite():
		cancel_choice(world.resident_qwen)
	elif _retry > 0.0:
		_retry -= delta
		return
	elif path.is_empty():
		_choose(delta, walkers, sky, world)
		if path.is_empty():
			return
	var to: Vector2 = _detour if _detour.is_finite() else path[0]
	var speed: float = _detour_speed if _detour.is_finite() else model.speed
	var next := position.move_toward(to, speed * delta)
	if not allowed.call(position, next):
		_abandon()
		return
	if not EngineRules.step_clear(position, next, walkers, self, BODY_CLEARANCE):
		var previous := _blocked
		_blocked += delta
		if int(_blocked * 2) != int(previous * 2):
			_yield_path(to, walkers, allowed)
		_stand()
		return
	_blocked = 0.0
	_walk(next - position, next.distance_to(position))
	position = next
	if position != to:
		return
	if _detour.is_finite():
		_detour = Vector2.INF
		if path.is_empty():
			_stand()
		return
	path.remove_at(0)
	if path.is_empty():
		visits += 1
		recent.append(destination)
		if recent.size() > 3:
			recent.pop_front()
		destination = -1
		_stand()
