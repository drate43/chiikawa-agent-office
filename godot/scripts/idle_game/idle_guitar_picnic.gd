extends RefCounted

# The invitation uses the same three walk/visit relationships as ordinary
# meetings. These are staging roles, not a second list of friendships.
const PARTS := {
	"hachiware": {"entry": 2009, "offset": Vector2(189, 10), "cue": "한 곡 들을래?"},
	"chiikawa": {"entry": 2008, "offset": Vector2(83, 36), "cue": "응…!"},
	"usagi": {"entry": 2010, "offset": Vector2(295, 36), "cue": "야하!"},
}
const Rules := preload("res://scripts/rules/idle_resident_rules.gd")


const MAX_FINISH_SECONDS := 36.0

var played_day := -1
var next_check := 0.0


# A planned break can lead to a song. The scheduler still owns where each
# resident goes, and the invitation cannot pull them off a work or meal route.
func offer(world: Node) -> void:
	if world.game_seconds < next_check or world.map_mode != "full":
		return
	next_check = world.game_seconds + 4.0
	if played_day == world._village_day() or world.game_seconds < world.content.settings.first_friend_after:
		return
	var sky: Dictionary = world._environment_state()
	if sky.raining or sky.period not in ["morning", "day"]:
		return
	var lead: int = world.resident_states.find_custom(func(s): return s.id == "hachiware")
	if lead < 0:
		return
	var host: Dictionary = world.resident_states[lead]
	if host.action in ["meadow_rest", "southeast_rest", "river_lookout", "east_walk", "event_walk", "rest"] \
			and (host.phase in ["act", "dwell"] or finishing_walk(world, lead)):
		world.request_guitar_picnic(lead)


static func finishing_walk(world: Node, i: int) -> bool:
	var state: Dictionary = world.resident_states[i]
	if state.phase != "travel" or state.has("armor_request_id") or state.action not in [
			"home", "rest", "east_walk", "event_walk", "river_lookout", "southeast_rest", "meadow_rest", "eat", "pochette_visit"]:
		return false
	var length: float = world._route_length(world.resident_nodes[i].position, state.route.slice(int(state.route_index)))
	return length / world.content.residents[i].speed + world._duration(state.action) < MAX_FINISH_SECONDS


# A planned gathering does not interrupt the current action. The general
# invitation rule would reject a hungry diner even during the last bite.
static func available_after_break(world: Node, i: int) -> bool:
	var state: Dictionary = world.resident_states[i]
	if state.phase == "act" and float(state.remaining) > MAX_FINISH_SECONDS:
		return false
	return not world.hidden_residents.get(state.id, false) and not world.place_visit_requests.has(state.id) \
		and (state.action == "eat" or world.resident_nodes[i].visible) \
		and (Rules.available_for_invitation(state, world.content.activities) or finishing_walk(world, i))


static func third_guest(world: Node, first: int, second: int) -> int:
	if world.map_mode != "full" or world.guitar_picnic.played_day == world._village_day():
		return -1
	var a: String = world.resident_states[first].id
	var b: String = world.resident_states[second].id
	if a not in PARTS or b not in PARTS or not Rules.share_activity(a, b, "walk"):
		return -1
	# A promise to recall an earlier encounter belongs to just those two.
	if not world.encounter_memories.pending(a, b).is_empty():
		return -1
	for id: String in PARTS:
		if id in [a, b]:
			continue
		if Rules.share_activity(a, id, "walk") and Rules.share_activity(b, id, "walk") \
				and world.relationships.can_invite(b, id, "friend"):
			return world._available_partner(first, "friend", id, true)
	return -1


static func targets(world: Node, indices: Array) -> Dictionary:
	# Each approach leaves the road separately, clear of the meadow rest stop.
	var anchor: Vector2 = world.path_graph.get_point_position(2014)
	var result := {}
	for i: int in indices:
		var part: Dictionary = PARTS[world.resident_states[i].id]
		var point: Vector2 = anchor + part.offset
		var entry: Vector2 = world.path_graph.get_point_position(part.entry)
		if not world._allows_temporary_detour(entry, point):
			return {}
		for other in world.resident_nodes.size():
			if other in indices or not world.resident_nodes[other].visible:
				continue
			if world.resident_nodes[other].position.distance_to(point) < 86.0:
				return {}
		result[i] = {"node": part.entry, "point": point}
	return result


static func start(world: Node) -> void:
	var group: Dictionary = world.pair_session
	group.phase = "act"
	world.pair_action = "friend"
	world.pair_finished = 0
	var seconds: float = world._duration("friend")
	var center: Vector2 = world.path_graph.get_point_position(2014) + PARTS.hachiware.offset
	for index: int in group.indices:
		var state: Dictionary = world.resident_states[index]
		var actor: Node2D = world.resident_nodes[index]
		state.phase = "pair_act"
		state.remaining = seconds
		if state.id == "hachiware":
			group.performer = index
		actor.set_material_carry(false)
		actor.play_action("friend", Vector2.DOWN if state.id == "hachiware" else center - actor.position)
		actor.place_pair_labels(int(signf(actor.position.x - center.x)))
		actor.show_cue(PARTS[state.id].cue, 2.2)
	world.camera_controller.emphasize_social(group.indices, seconds)
	world.queue_redraw()
