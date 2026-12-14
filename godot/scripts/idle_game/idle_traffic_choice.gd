extends RefCounted

# Keep a passing choice separate from the resident's next outing. A brief
# encounter never changes the destination or interrupts an assigned task.
const EngineRules := preload("res://scripts/idle_game/idle_character_engine.gd")
const Rules := preload("res://scripts/rules/idle_qwen_rules.gd")
const LOOK_AHEAD := 155.0
const STEP := 26.0
const DECISION_WINDOW := 0.55
const YIELD_TIME := 0.40
var _encounters := {}


func clear(client: RefCounted, id: String) -> void:
	if _encounters.erase(id):
		client.take("pass/" + id)


func _open(world: Node, actor: Node2D, foot: Vector2, side: Vector2) -> bool:
	var end := foot + side * STEP
	if not world.IdleRouteGraph.WalkableLand.allows_segment(foot, end, world.map_mode, world.EXPLORE_RADIUS) \
			and not world._on_passage_shoulder(foot, end, true):
		return false
	if not EngineRules.step_clear(foot, end, world.resident_nodes, actor, 26.0) \
			or not world._resident_mob_step_clear(foot, end):
		return false
	for obstacle: Rect2 in world._exploration_blockers():
		if world.IdlePropLayout.segment_intersects_rect(foot, end, obstacle.grow(world.EXPLORE_RADIUS)):
			return false
	return true


func _options(world: Node, actor: Node2D, foot: Vector2, left: Vector2, peer_id: String) -> Array[String]:
	var options: Array[String] = []
	# Their left can be our right. Compare world directions before offering a lane.
	var other: Dictionary = _encounters.get(peer_id, {})
	var meeting: bool = other.get("peer_id") == actor.character_id and world.game_seconds < other.until
	var taken: Vector2 = other.side if meeting else Vector2.ZERO
	var lane: Vector2 = actor.walking_lane_offset
	if left.dot(taken) < 0.7 and left.dot(lane) >= -12.0 and _open(world, actor, foot, left):
		options.append("left")
	if left.dot(taken) > -0.7 and left.dot(lane) <= 12.0 and _open(world, actor, foot, -left):
		options.append("right")
	if not meeting or other.choice != "wait":
		options.append("wait")
	return options


# Look ahead while walking, without waiting for the shared inference process.
func approach(world: Node, index: int, target: Vector2) -> Dictionary:
	var client: RefCounted = world.resident_qwen
	var state: Dictionary = world.resident_states[index]
	var id: String = state.id
	var actor: Node2D = world.resident_nodes[index]
	if not client.ready or not world.settings.resident_qwen or not actor.visible \
			or world.live_requests.has(index) or world.live_releases.has(index):
		clear(client, id)
		return {}
	var foot := EngineRules.foot_position(actor)
	var heading := actor.position.direction_to(target)
	var near := 0
	var peer := -1
	var nearest := LOOK_AHEAD
	for i in world.resident_nodes.size():
		var other: Node2D = world.resident_nodes[i]
		if i == index or not other.visible:
			continue
		var offset := EngineRules.foot_position(other) - foot
		if offset.length() > LOOK_AHEAD:
			continue
		near += 1
		if offset.length() < nearest and heading.dot(offset) > 0 and absf(heading.cross(offset)) < 60.0 \
				and heading.dot(offset) < actor.position.distance_to(target) + 64.0:
			nearest = offset.length()
			peer = i
	if peer < 0:
		clear(client, id)
		return {}
	var facing: Dictionary = world.resident_states[peer]
	var moving := EngineRules.is_road_traveller(facing.phase)
	var context := [id, state.visits, state.goal_id, target, facing.id, moving]
	var slot := "pass/" + id
	var encounter: Dictionary = _encounters.get(id, {})
	var now: float = world.game_seconds
	if not encounter.is_empty() and encounter.context != context:
		clear(client, id)
		encounter = {}
	if encounter.is_empty():
		encounter = {"context": context, "peer": peer, "peer_id": facing.id, "until": now + DECISION_WINDOW,
			"requested": false, "used": false, "choice": "", "side": Vector2.ZERO}
		_encounters[id] = encounter
	if not encounter.choice.is_empty():
		if now >= encounter.until or (encounter.choice == "wait" and nearest > 92.0):
			return {}
		return encounter
	if now >= encounter.until:
		if encounter.requested:
			client.take(slot)
			encounter.requested = false
		return {}
	var left := heading.orthogonal()
	if not encounter.requested and client.available(slot):
		var options := _options(world, actor, foot, left, facing.id)
		if options.size() < 2:
			encounter.until = now
			return {}
		var prompt := Rules.traffic_prompt(id, facing.id, moving, near, options)
		if prompt.is_empty():
			return {}
		client.submit(slot, context, options, facing.id, prompt)
		encounter.requested = true
	if not client.has_reply(slot):
		return {}
	var reply: Dictionary = client.take(slot)
	encounter.until = now
	if reply.get("context", []) != context or reply.action not in _options(world, actor, foot, left, facing.id):
		return {}
	encounter.choice = reply.action
	if reply.action == "wait":
		encounter.until = now + YIELD_TIME
		return encounter if nearest <= 92.0 else {}
	encounter.side = left if reply.action == "left" else -left
	encounter.until = now + 1.0
	return encounter


func applied(client: RefCounted, encounter: Dictionary) -> void:
	if encounter.used:
		return
	encounter.used = true
	client.accepted += 1
	client.traffic_accepted += 1
	print_verbose("Traffic Qwen selected %s / %s near %s" % [encounter.context[0], encounter.choice, encounter.context[4]])
