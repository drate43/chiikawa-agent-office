extends RefCounted

const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const Needs := preload("res://scripts/rules/idle_resident_rules.gd")
const Qwen := preload("res://scripts/rules/idle_qwen_rules.gd")
const EngineOwner := preload("res://scripts/idle_game/idle_character_engine.gd")
const STOPS := ["rest", "east_walk", "event_walk", "river_lookout", "southeast_rest", "meadow_rest", "forest_observe"]
const TEXT := {
	"sleep": "Settle down to sleep on your own bedding indoors.",
	"awake": "Rest quietly, staying awake in your room.",
	"mat": "When both friends agree, unroll the mats together and sleep here.",
	"stay": "Stay awake, quietly taking in the surroundings.",
	"friend": "Turn toward the nearby resident.",
	"homeward": "Look toward home.",
	"work_hard": "Pull weeds with extra effort.",
	"work_unique": "Use your personal weed-pulling rhythm.",
	"work": "Keep the current steady pace.",
}

# One decision per visit. Do not persist an answer across movement, interruptions or daybreak.
var _visits := {}

func clear(ai: RefCounted, id: String) -> void:
	if _visits.erase(id):
		ai.take("pose/" + id)


func sleeping(world: Node, index: int) -> bool:
	if not world.resident_qwen.ready:
		return true
	var state: Dictionary = world.resident_states[index]
	var visit: Dictionary = _visits.get(state.id, {})
	return visit.get("answer") == "sleep" and visit.get("context") == _context(state, world._environment_state())


static func _context(state: Dictionary, sky: Dictionary) -> Array:
	return [state.visits, state.action, state.goal_id, sky.period, sky.raining]


static func _nearby(world: Node, index: int) -> int:
	var closest := -1
	var radius := 150.0
	var actor: Node2D = world.resident_nodes[index]
	for other in world.resident_nodes.size():
		var peer: Node2D = world.resident_nodes[other]
		if index == other or not peer.visible:
			continue
		var distance := actor.position.distance_to(peer.position)
		if distance < radius:
			radius = distance
			closest = other
	return closest


static func _room(world: Node, state: Dictionary) -> bool:
	var status: Dictionary = world.venue_visits.snapshot().get(state.id, {})
	return status.get("phase") == "staying" and status.get("venue_id") == "home" \
		and status.get("place_id") == "home_" + state.id


static func _prompt(world: Node, index: int, sky: Dictionary, choices: Array[String], peer: String) -> String:
	var state: Dictionary = world.resident_states[index]
	var profile := Catalog.profiles[state.id]
	var location := String(state.action)
	if "sleep" in choices:
		location = "inside your own room, beside your bedding"
	elif "mat" in choices:
		location = "at a reserved sleeping mat with your friend on the other mat"
	elif world._on_exploration_road(EngineOwner.foot_position(world.resident_nodes[index])):
		location += " beside a path. Stay upright"
	else:
		location += " outdoors. Stay upright"
	var lines := PackedStringArray([
		"You are %s. %s" % [state.id, profile.personality],
		"%s, %s. Currently %s." % [sky.period, "raining" if sky.raining else "clear", location],
		"Hunger %.0f%%. Fatigue %.0f%%." % [Needs.need_bonus("eat", state, world.game_seconds) * 100 / 3.2,
			Needs.need_bonus("rest", state, world.game_seconds) * 100 / 2.5],
	])
	if not peer.is_empty():
		lines.append("Nearby: %s. %s" % [peer, Qwen.relationship_fact(state.id, peer)])
	lines.append("Choose one gesture for this moment.")
	for i in choices.size():
		lines.append("%s. %s" % ["ABCDE"[i], TEXT[choices[i]]])
	return "\n".join(lines)


func tick(world: Node, index: int) -> void:
	var ai: RefCounted = world.resident_qwen
	var state: Dictionary = world.resident_states[index]
	var id: String = state.id
	if not ai.ready or state.phase != "act" or world.live_requests.has(index) or world.live_releases.has(index) \
			or world.character_engine.owner(world, index) != EngineOwner.Owner.ROUTINE:
		clear(ai, id)
		return
	if state.action not in STOPS and state.action not in ["work", "home"]:
		return
	if state.get("night_mat_sleeping", false) or state.remaining <= 1.6:
		return
	var sky: Dictionary = world._environment_state()
	var context := _context(state, sky)
	var visit: Dictionary = _visits.get(id, {})
	if not visit.is_empty() and visit.context != context:
		clear(ai, id)
		visit = {}
	if visit.has("answer"):
		return
	var key := "pose/" + id
	if visit.is_empty() and not ai.available(key):
		return
	if not visit.is_empty() and not ai.has_reply(key):
		if Time.get_ticks_msec() - int(visit.sent) > ai.RESPONSE_MS:
			ai.take(key)
			visit.answer = ""
		return
	var actor: Node2D = world.resident_nodes[index]
	var choices: Array[String] = []
	var other := -1
	if state.action == "home":
		if sky.period != "night" or not _room(world, state):
			clear(ai, id)
			return
		choices.assign(["sleep", "awake"])
	elif state.action == "work":
		if state.get("work_variant_started", false):
			clear(ai, id)
			return
		choices.assign(["work", "work_unique", "work_hard"])
	else:
		if not actor.visible or actor.current_action != world._actor_action(state.action):
			clear(ai, id)
			return
		other = _nearby(world, index)
		if world._can_unroll_mat(state, actor.position):
			other = world._mat_partner(index)
			if other < 0:
				clear(ai, id)
				return
			choices.assign(["mat", "stay"])
		else:
			choices.assign(["stay", "homeward"])
			if other >= 0:
				choices.append("friend")
	var peer := "" if other < 0 else String(world.resident_states[other].id)
	if visit.is_empty():
		_visits[id] = {"context": context, "sent": Time.get_ticks_msec(), "origin": actor.position}
		ai.submit(key, context, choices, peer, _prompt(world, index, sky, choices, peer))
		return
	var offer: Dictionary = ai.take(key)
	visit.answer = ""
	if offer.is_empty() or offer.context != context or offer.action not in choices \
			or offer.partner != peer or not actor.position.is_equal_approx(visit.origin):
		return
	visit.answer = offer.action
	match offer.action:
		"sleep", "awake":
			actor.show_cue(world._arrival_cue("sleep" if offer.action == "sleep" else "home", id), 1.8)
			if world.venue_panel.visible and world.venue_selector.selected == index + 1:
				world._refresh_venue_panel()
		"mat":
			if _visits.get(peer, {}).get("answer") == "mat" and _visits[peer].context == _context(world.resident_states[other], sky):
				world._join_night_rest(index)
		"homeward":
			actor.play_action(actor.current_action, world._point(world.content.residents[index].home) - actor.position)
		"friend":
			actor.play_action(actor.current_action, world.resident_nodes[other].position - actor.position)
		"work_unique", "work_hard", "work":
			# Keep the timing of the work cycle independent of inference speed.
			state.work_pose = offer.action
	ai.accepted += 1
	ai.pose_accepted += 1
	print_verbose("Pose Qwen selected %s / %s / %s" % [id, state.action, offer.action])
