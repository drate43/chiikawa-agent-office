extends RefCounted

const Needs := preload("res://scripts/rules/idle_resident_rules.gd")
const HabitCatalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const TRAFFIC_LABELS := {
	"left": "Step to your left.",
	"right": "Step to your right.",
	"wait": "Pause briefly to let the other resident pass.",
}
const COMPANIONS := {"walk": "walking companion", "study": "study partner", "training": "training partner"}
const REST_SPOTS := ["rest", "meadow_rest", "southeast_rest", "river_lookout", "home"]
const LOCAL := ["cushion", "bookshop_visit", "exam_study", "ramen_help", "pochette_visit"]
const LABELS := {
	"cushion": "go to the free cushion to nap there",
	"bookshop_visit": "browse the second-hand book stall", "exam_study": "study for the exam",
	"ramen_help": "help serve customers at the ramen shop", "pochette_visit": "visit the pouch stall",
	"explore_walk": "explore a nearby path", "field_roam": "wander in the grass",
	"east_walk": "walk east", "event_walk": "visit the outer paths",
	"forest_observe": "look for traces in the forest", "river_lookout": "watch the river",
	"meadow_rest": "rest in the meadow", "southeast_rest": "sit in the grass",
	"labor_scout": "take a hunt ticket and meet a creature",
	"work": "take a job", "eat": "go to the ramen shop for a meal",
	"home": "head home", "rest": "go to a resting spot", "friend": "meet a friend",
}


static func shortlist(state: Dictionary, resident: Dictionary, available: Array[String],
		partner: String, now: float, work_cooldown: float) -> Array[String]:
	var options: Array[String] = []
	var favored: Array = resident.get("preferred_outings", []).duplicate()
	favored.push_front(resident.get("preference", ""))
	var pool: Array = []
	var can_visit := Needs.share_activity(state.id, partner, "visit")
	if can_visit:
		pool.append("friend")
	if Needs.need_bonus("eat", state, now) >= 0.55:
		pool.append("eat")
	if Needs.need_bonus("rest", state, now) >= 0.4:
		pool.append("rest")
	# Keep a valid ticket in the five options even on days with several favorite outings.
	pool.append("labor_scout")
	if "cushion" in available:
		pool.push_front("cushion")
	if state.id == "shisa":
		pool.append("ramen_help")
	pool.append_array(favored)
	# Vary the remaining destinations without rolling gameplay's random stream.
	var just_rested: bool = state.action in REST_SPOTS or state.action in ["cushion", "shared_shade", "rain_shelter"]
	var others := LABELS.keys()
	for i in others.size():
		pool.append(others[(int(state.visits) + i) % others.size()])
	for action: String in pool:
		if action not in available or action not in LABELS or action in options \
				or action == state.action or action in state.recent:
			continue
		if action == "friend" and not can_visit:
			continue
		if action == "eat" and (state.action == "shared_meal" or Needs.need_bonus("eat", state, now) < 0.55):
			continue
		if action in REST_SPOTS:
			if just_rested or (action in ["rest", "home"] and Needs.need_bonus("rest", state, now) < 0.15):
				continue
			just_rested = true
		if action in ["work", "labor_scout"] and now - float(state.last_work_time) < work_cooldown:
			continue
		options.append(action)
		if options.size() == 5:
			break
	return options


static func relationship_fact(id: String, peer: String) -> String:
	var key := id + "+" + peer if id < peer else peer + "+" + id
	return Needs.RELATIONSHIPS.data.get(key, {}).get("official", "")


static func _companion_roles(id: String, peer: String) -> String:
	var shared := PackedStringArray()
	for activity: String in COMPANIONS:
		if Needs.share_activity(id, peer, activity):
			shared.append(COMPANIONS[activity])
	return ", ".join(shared)


# Only static catalog text, known action names and game-derived values enter the prompt.
static func prompt(state: Dictionary, actions: Array[String],
		period: String, partner: String, encounters: int, now: float, place := {}) -> String:
	if not HabitCatalog.profiles.has(state.get("id", "")):
		return ""
	var profile := HabitCatalog.profiles[state.id]
	var recent: Array[String] = []
	for action in state.recent:
		if LABELS.has(action):
			recent.append(LABELS[action])
	var hunger := 0.0 if state.action == "eat" else Needs.need_bonus("eat", state, now) / 3.2
	var fatigue := 0.0 if state.action in REST_SPOTS else Needs.need_bonus("rest", state, now) / 2.5
	var lines := PackedStringArray([
		"You are %s. %s" % [profile.id, profile.personality],
		"Outing preference: " + profile.outing_style,
		"Choose one listed outing. Tend to hunger or fatigue when high, otherwise follow your interests and recent experiences.",
		"%s %s. Hunger %.0f%%. Fatigue %.0f%%." % ["Rainy" if place.get("raining", false) else "Clear", period, hunger * 100, fatigue * 100],
		"Recent: %s. Finishing: %s." % [", ".join(recent), LABELS.get(state.action, "an outing")],
	])
	if not place.is_empty():
		var location := "beside a path" if place.road else "off the path"
		if state.action in ["home", "eat", "ramen_help", "pochette_visit", "bookshop_visit"]:
			location = "at the current venue"
		lines.append("You are %s. Nearby residents: %d. Rest spot: %s." % [
			location, int(place.nearby), "available" if place.rest_open else "occupied"])
		lines.append("Choose where to go next. Move to a free rest spot to pause awake. Never lie down on a path.")
	for i in actions.size():
		var action := actions[i]
		var label: String = LABELS[action]
		if action == "bookshop_visit" and state.id == "kani":
			label = "open your second-hand book stall and sell books"
		if action == "friend":
			if not HabitCatalog.profiles.has(partner) or not Needs.share_activity(profile.id, partner, "visit"):
				return ""
			label += " (%s, %d shared outings%s)" % [partner, encounters,
				", last companion" if state.get("last_companion") == partner else ""]
			var roles := _companion_roles(profile.id, partner)
			if not roles.is_empty():
				label += ", " + roles
			label += ". " + relationship_fact(profile.id, partner)
		lines.append("%s. %s" % ["ABCDE"[i], label])
	return "\n".join(lines)


static func traffic_prompt(id: String, peer_id: String, moving: bool, nearby: int, options: Array[String]) -> String:
	if not HabitCatalog.profiles.has(id) or not HabitCatalog.profiles.has(peer_id) or id == peer_id:
		return ""
	if options.size() < 2 or options.size() > TRAFFIC_LABELS.size():
		return ""
	var profile := HabitCatalog.profiles[id]
	var lines := PackedStringArray([
		"You are %s. %s" % [id, profile.personality],
		"On the path: " + profile.traffic_style,
		"%s is %s. Nearby residents: %d." % [peer_id, "walking" if moving else "standing still", nearby],
	])
	var roles := _companion_roles(id, peer_id)
	if not roles.is_empty():
		lines.append("This resident is your " + roles + ".")
	var fact := relationship_fact(id, peer_id)
	if not fact.is_empty():
		lines.append(fact)
	lines.append("Choose one available move relative to the direction you are walking.")
	for i in options.size():
		var option := options[i]
		if not TRAFFIC_LABELS.has(option) or options.find(option) != i:
			return ""
		lines.append("%s. %s" % ["ABC"[i], TRAFFIC_LABELS[option]])
	return "\n".join(lines)
