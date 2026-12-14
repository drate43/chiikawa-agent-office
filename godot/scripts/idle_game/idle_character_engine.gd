extends RefCounted

const LiveRules := preload("res://scripts/rules/idle_live_session_rules.gd")
const Visibility := preload("res://scripts/idle_game/idle_visibility_policy.gd")

# A wide lane fits one full resident silhouette when the other side of a
# through-road is obstructed. Opposing travelers share this space equally.
const OVERTAKING_LANE := 84.0
const OPPOSING_LANE := 45.0
const FOLLOWING_CLEARANCE := 44.0

enum Owner { ROUTINE, LIVE_SESSION, PAIR, LIFE_EVENT, WORLD_EVENT }

# Controllers own their execution state. The engine decides which controller may
# move each resident, using current assignments instead of a second lease table.
func owner(world: Node, index: int) -> Owner:
	var state: Dictionary = world.resident_states[index]
	var id := String(state.id)
	if String(state.phase).begins_with("live_"):
		return Owner.LIVE_SESSION
	if world.world_events != null and id in world.world_events.participant_ids():
		return Owner.WORLD_EVENT
	if _includes(world.life_events, id):
		return Owner.LIFE_EVENT
	if String(state.phase).begins_with("pair_"):
		return Owner.PAIR
	return Owner.ROUTINE


func resident_session_badge(world: Node, index: int, snapshot: Dictionary) -> String:
	var id := String(world.resident_states[index].id)
	var key := String(snapshot.slots.get(index, {}).get("key", ""))
	return session_badge(snapshot.records, key, not snapshot.connected or snapshot.awaiting_snapshot,
		Visibility.lease_cue_visible(world.hidden_sessions, world.hidden_residents, id, key))


static func session_badge(records: Dictionary, key: String, confirming: bool, visible: bool) -> String:
	if key.is_empty() or not visible:
		return ""
	return LiveRules.resident_badge(records.get(key, {}), confirming)


static func entrance_clear(position: Vector2, residents: Array, guests: Dictionary, clearance: float) -> bool:
	for actor: Node2D in residents:
		if actor.visible and foot_position(actor).distance_to(position) < clearance:
			return false
	for item: Dictionary in guests.values():
		if foot_position(item.actor).distance_to(position) < clearance:
			return false
	return true


static func is_road_traveller(phase: String) -> bool:
	return phase in ["travel", "live_travel", "live_manager_travel", "pair_gather", "pair_travel"]


static func road_heading(actor: Node2D, state: Dictionary) -> Vector2:
	var cursor := int(state.route_index)
	if cursor >= state.route.size():
		return Vector2.ZERO
	return actor.position.direction_to(state.route[cursor])


# Opposing walkers use opposite sides. Neighbors moving in the same direction use
# opposite lanes so the faster one can pass without changing either route.
func passing_lane(world: Node, index: int, target: Vector2) -> Vector2:
	var actor: Node2D = world.resident_nodes[index]
	var heading := actor.position.direction_to(target)
	var closest := 125.0
	var lane := Vector2.ZERO
	for other in world.resident_states.size():
		var peer: Node2D = world.resident_nodes[other]
		var state: Dictionary = world.resident_states[other]
		if other == index or not peer.visible or state.has("narrow_shoulder_peer"):
			continue
		var distance := actor.position.distance_to(peer.position)
		if distance >= closest:
			continue
		if state.has("field_trail"):
			# A returning forager may be aiming at the same intermediate road node.
			var side := heading.orthogonal()
			var offset := side.dot(peer.position - actor.position)
			if absf(offset) < 62.0:
				closest = distance
				lane = side * (-68.0 if offset > 0 else 68.0)
			continue
		if state.phase != "travel":
			continue
		var peer_heading := road_heading(peer, state)
		var alignment := heading.dot(peer_heading)
		if absf(alignment) < 0.7 or absf(heading.cross(peer.position - actor.position)) > 48.0:
			continue
		closest = distance
		lane = heading.orthogonal() * (OVERTAKING_LANE if alignment > 0.0 else OPPOSING_LANE)
		if alignment > 0.0 and String(world.resident_states[index].id) < String(state.id):
			lane = -lane
	return lane


static func foot_position(actor: Node2D) -> Vector2:
	var lane: Variant = actor.get("walking_lane_offset")
	return actor.position + (Vector2(lane) if lane is Vector2 else Vector2.ZERO)


static func clears_foot(from: Vector2, to: Vector2, center: Vector2, clearance: float) -> bool:
	if from.distance_to(center) <= clearance and (from - center).dot(to - from) >= 0.0 \
			and center.distance_squared_to(to) > center.distance_squared_to(from):
		return true
	return center.distance_to(Geometry2D.get_closest_point_to_segment(center, from, to)) >= clearance


# Authored road centers can begin inside the clearance margin around scenery.
# A parallel step can reach the end of the same edge without penetrating deeper.
static func exits_footprint(from: Vector2, to: Vector2, bounds: Rect2) -> bool:
	if not bounds.has_point(from):
		return false
	var low := from - bounds.position
	var high := bounds.end - from
	var nearest := minf(minf(low.x, low.y), minf(high.x, high.y))
	return (low.x == nearest and to.x <= from.x) or (low.y == nearest and to.y <= from.y) \
		or (high.x == nearest and to.x >= from.x) or (high.y == nearest and to.y >= from.y)


static func step_clear(from: Vector2, to: Vector2, walkers: Array, actor: Node2D, clearance: float) -> bool:
	for other: Node2D in walkers:
		if other != actor and other.visible and not clears_foot(from, to, foot_position(other), clearance):
			return false
	return true


func permits_event(world: Node, index: int) -> bool:
	return not world.live_requests.has(index) and not world.live_releases.has(index) \
		and (world.pair_session.is_empty() or not world.pair_session.indices.has(index))


func tick(world: Node, delta: float) -> void:
	for index in world.resident_states.size():
		world._tick_resident(index, delta)
	world._tick_pair_session(delta)
	world._tick_life_events(delta)
	world._tick_world_events(delta)


# Session ownership is observed before calling this method. Cancellation must
# settle an event without advancing animations or movement for one more tick.
func interrupt_for_session(world: Node, index: int) -> bool:
	var id := String(world.resident_states[index].id)
	if world.pair_session.get("phase") == "invited" and world.pair_session.indices.has(index):
		world._cancel_pair()
	if _includes(world.life_events, id):
		world.life_events.cancel(world.game_seconds, "actual_session")
		world.life_event_view.clear()
	if world.world_events == null or id not in world.world_events.participant_ids():
		return false
	var cancelled: Dictionary = world.world_events.cancel(world.game_seconds, "actual_session")
	world._settle_world_event(cancelled)
	return true


func _includes(controller: RefCounted, id: String) -> bool:
	return controller != null and controller.snapshot().get("resident_ids", []).has(id)
