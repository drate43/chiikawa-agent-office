extends RefCounted

const Qwen := preload("res://scripts/rules/idle_qwen_rules.gd")
const Rakko := preload("res://scripts/idle_game/resident_habits/rakko.gd")
const Car := preload("res://scripts/idle_game/idle_rakko_car.gd")
const EngineRules := preload("res://scripts/idle_game/idle_character_engine.gd")
const Land := preload("res://scripts/idle_game/idle_walkable_land.gd")
const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const CHOICE_ID := "drive/rakko"
const MODES: Array[String] = ["drive", "walk"]
# TV 101 opens with a solo, slow drive. The chosen outing, destination, and
# right-of-way remain the village's. Only these through roads have parking space.
const ROADS := [[15, 1001, 1002], [1004, 2001, 2002, 2025], [2007, 2008, 2009, 2010, 2040, 2041]]
const OUTINGS := ["east_walk", "event_walk", "forest_observe", "river_lookout", "southeast_rest", "meadow_rest"]
const CRUISE_SPEED := 78.0
const PARKING_VIEW := 180.0
const BODY_HALF := Vector2(48, 14)
const PASSING_CLEARANCE := 88.0

var car: Car
var _rider: Node2D
var _start: int
var _end: int
var _route: PackedVector2Array
var _goal := -1
var _cooldown := 0.0
var _opacity := 1.0
var _trip := []
var _offer := {}
var _last_mode := "none"
var _qwen_ride := false


func travel_speed(world: Node, index: int, normal: float) -> float:
	if is_instance_valid(_rider) and is_instance_valid(car) and car.occupied and world.resident_nodes[index] == _rider \
			and _available(world, index):
		return minf(CRUISE_SPEED, normal)
	return normal


func _available(world: Node, index: int) -> bool:
	var state: Dictionary = world.resident_states[index]
	var actor: Node2D = world.resident_nodes[index]
	return state.phase == "travel" and state.action in OUTINGS and not state.has("field_pause") \
		and world.map_mode in ["east", "full"] and not world.work_only_mode \
		and actor.visible and actor.sprite.visible and not actor.carrying_material \
		and not world.live_requests.has(index) and not world.live_releases.has(index) \
		and world.character_engine.owner(world, index) == EngineRules.Owner.ROUTINE


func tick(world: Node, delta: float) -> void:
	if is_instance_valid(_rider):
		var index: int = world.resident_nodes.find(_rider)
		if index < 0 or not _available(world, index):
			_release(false)
			return
		var state: Dictionary = world.resident_states[index]
		if state.goal_id != _goal or state.route != _route or state.route_index < _start:
			_release(false)
		elif state.route_index > _end:
			car.position = _route[_end]
			_release(true)
		elif state.route_index > _start:
			_drive(world)
		elif not _clear(world, _rider, car.position, car.position):
			_release(false)
		else:
			car.modulate.a = move_toward(car.modulate.a, 1.0, delta * 3.0)
		return
	if is_instance_valid(car) and car.occupied:
		_release(false)
	if is_instance_valid(car) and car.visible:
		car.modulate.a = move_toward(car.modulate.a, 0.0, delta * 2.0)
		car.visible = car.modulate.a > 0.0
	_cooldown = maxf(0.0, _cooldown - delta)
	if _cooldown > 0.0:
		return
	var index: int = world.resident_states.find_custom(func(row: Dictionary): return row.id == "rakko")
	var client: RefCounted = world.resident_qwen
	if index < 0 or not _available(world, index):
		_take_choice(client)
		return
	var actor: Node2D = world.resident_nodes[index]
	var state: Dictionary = world.resident_states[index]
	var trip := [actor.get_instance_id(), state.visits, state.action, state.goal_id]
	if trip == _trip and _offer.is_empty():
		# A walk, missed pickup or interrupted ride is final for this outing.
		return
	if not _offer.is_empty() and trip != _trip:
		_take_choice(client)
	if _offer.has("sent") and (not client.ready or not world.settings.resident_qwen):
		_take_choice(client)
		return
	var cursor: int = state.route_index
	if actor.current_action != "walk" or actor.sprite.self_modulate.a <= 0.0 \
			or cursor >= state.route.size() or actor.position.distance_to(state.route[cursor]) > PARKING_VIEW:
		_take_choice(client)
		return
	var last := _road_end(world, actor, state, cursor)
	if last < 0:
		_take_choice(client)
		return
	if world.settings.resident_qwen and (client.ready or client.enabled_by_launcher()):
		if not _choose_drive(world, actor, state, trip, last):
			return
		_qwen_ride = true
	else:
		_take_choice(client)
	_park(world, actor, state, last)


func _road_end(world: Node, actor: Node2D, state: Dictionary, cursor: int) -> int:
	var graph: AStar2D = world.path_graph
	var path: PackedVector2Array = state.route
	var start := graph.get_closest_point(path[cursor])
	if graph.get_point_position(start) != path[cursor]:
		return -1
	for road: Array in ROADS:
		var at := road.find(start)
		if at < 0 or cursor + 1 >= path.size():
			continue
		var direction := road.find(graph.get_closest_point(path[cursor + 1])) - at
		if absi(direction) != 1:
			continue
		var last := cursor
		while last + 1 < path.size() and at + direction >= 0 and at + direction < road.size():
			at += direction
			if not graph.has_point(road[at]) or path[last + 1] != graph.get_point_position(road[at]) \
					or last + 1 in state.get("land_shortcuts", []):
				break
			last += 1
		if absf(path[last].x - path[cursor].x) < 175.0:
			return -1
		# A walking step may leave an occupied start. A parked car cannot share it.
		if not _clear(world, actor, path[cursor], path[cursor]):
			return -1
		var obstacles: Array = world._exploration_blockers()
		for i in range(cursor, last):
			if not Land.allows_segment(path[i], path[i + 1], world.map_mode, BODY_HALF.y):
				return -1
			for rect: Rect2 in obstacles:
				var margin := Rect2(rect.position - BODY_HALF, rect.size + 2 * BODY_HALF)
				if PropLayout.segment_intersects_rect(path[i], path[i + 1], margin):
					return -1
			if not _clear(world, actor, path[i], path[i + 1]):
				return -1
		return last
	return -1


func _take_choice(client: RefCounted) -> Dictionary:
	var sent := _offer.has("sent")
	_offer.clear()
	return client.take(CHOICE_ID) if sent else {}


# The resident keeps walking. Never move the boarding point to catch a late answer.
func _choose_drive(world: Node, actor: Node2D, state: Dictionary, trip: Array, last: int) -> bool:
	var client: RefCounted = world.resident_qwen
	var sky: Dictionary = world._environment_state()
	var context := [trip, state.route, state.route_index, last, sky.period, sky.raining]
	if _offer.is_empty():
		_trip = trip
		_offer = {"context": context.duplicate(true)}
	if _offer.context != context:
		_take_choice(client)
		return false
	if not _offer.has("sent"):
		if client.available(CHOICE_ID):
			var prompt := _prompt(world, actor, state, sky, last)
			client.submit(CHOICE_ID, context, MODES, "", prompt)
			_offer.sent = Time.get_ticks_msec()
		return false
	if not client.has_reply(CHOICE_ID):
		if Time.get_ticks_msec() - int(_offer.sent) >= client.RESPONSE_MS:
			_take_choice(client)
		return false
	var answer := _take_choice(client)
	if answer.get("context") != context or answer.get("action") not in MODES:
		return false
	if answer.action == "walk":
		_record_choice(world, "walk")
		return false
	return true


func _prompt(world: Node, actor: Node2D, state: Dictionary, sky: Dictionary, last: int) -> String:
	var nearby := 0
	var foot := EngineRules.foot_position(actor)
	for peer: Node2D in world.resident_nodes:
		if peer != actor and peer.visible and foot.distance_to(EngineRules.foot_position(peer)) <= PARKING_VIEW:
			nearby += 1
	var path: PackedVector2Array = state.route
	var cursor: int = state.route_index
	var road: float = world._route_length(path[cursor], path.slice(cursor + 1, last + 1))
	var remaining: float = world._route_length(actor.position, path.slice(cursor))
	var recent := PackedStringArray()
	for action in state.recent:
		if Qwen.LABELS.has(action):
			recent.append(Qwen.LABELS[action])
	return "\n".join(PackedStringArray([
		"You are rakko. " + Qwen.HabitCatalog.profiles.rakko.personality,
		Rakko.DRIVE_STYLE,
		"Destination: %s. %s, %s. Nearby residents: %d." % [Qwen.LABELS[state.action], sky.period,
			"rain" if sky.raining else "clear", nearby],
		"Hunger %.0f%%. Fatigue %.0f%%." % [Qwen.Needs.need_bonus("eat", state, world.game_seconds) * 100 / 3.2,
			Qwen.Needs.need_bonus("rest", state, world.game_seconds) * 100 / 2.5],
		"Recent outings: %s. Last travel choice: %s." % [", ".join(recent) if not recent.is_empty() else "none", _last_mode],
		"%.0f px remaining. A clear, wide road covers %.0f px. Choose how to travel this stretch." % [remaining, road],
		"A. Drive slowly on the open road, then continue on foot.",
		"B. Walk the whole way and look around.",
	]))


func _record_choice(world: Node, mode: String) -> void:
	_last_mode = mode
	world.resident_qwen.accepted += 1
	world.resident_qwen.drive_accepted += 1
	print_verbose("Drive Qwen selected rakko / " + mode)


func _park(world: Node, actor: Node2D, state: Dictionary, last: int) -> void:
	var path: PackedVector2Array = state.route
	var cursor: int = state.route_index
	if not is_instance_valid(car):
		car = Car.new()
		world.street.add_child(car)
	_rider = actor
	_opacity = actor.sprite.self_modulate.a
	_start = cursor
	_end = last
	_route = path
	_goal = state.goal_id
	car.position = path[cursor]
	car.west = path[last].x < path[cursor].x
	car.distance = 0.0
	car.modulate.a = 0.0
	car.show()
	car.queue_redraw()


func _clear(world: Node, actor: Node2D, from: Vector2, to: Vector2) -> bool:
	var walkers: Array = world.resident_nodes + world.neighborhood_passers + world.background_mobs \
		+ world.temporary_role_view.walking_actors() + world.gray_passers
	if world.visitor_node != null:
		walkers.append(world.visitor_node)
	return EngineRules.step_clear(from, to, walkers, actor, PASSING_CLEARANCE)


func _drive(world: Node) -> void:
	var foot := EngineRules.foot_position(_rider)
	if _rider.walking_lane_offset.length() > 24.0 or not _clear(world, _rider, car.position, foot):
		_release(false)
		return
	var step := car.position.distance_to(foot)
	if not car.occupied:
		# Accelerate from the parked wheels, not from the previous walking stride.
		_rider.walking_speed = 0.0
		if _qwen_ride:
			_record_choice(world, "drive")
	car.occupied = true
	car.running = step > 0.01
	car.modulate.a = 1.0
	car.distance += step
	car.position = foot
	# Events snapshot sprite.visible, so never change it for a ride.
	_rider.sprite.self_modulate.a = 0.0
	car.queue_redraw()


func _release(park: bool) -> void:
	if is_instance_valid(_rider) and car.occupied:
		_rider.sprite.self_modulate.a = _opacity
	_rider = null
	_qwen_ride = false
	car.occupied = false
	car.running = false
	car.visible = park
	car.queue_redraw()
	_cooldown = 24.0
