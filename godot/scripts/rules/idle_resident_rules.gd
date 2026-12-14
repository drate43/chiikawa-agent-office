extends RefCounted

const RELATIONSHIPS := preload("res://data/idle_game/resident_relationships.json")


static func share_activity(first: String, second: String, activity: String) -> bool:
	var pair := first + "+" + second if first < second else second + "+" + first
	return activity in RELATIONSHIPS.data.get(pair, {}).get("v2_activities", [])


static func partner_index(states: Array[Dictionary], index: int, action: String = "", waiting_only: bool = false) -> int:
	for candidate in range(states.size()):
		if candidate == index:
			continue
		var state: Dictionary = states[candidate]
		if waiting_only and state.get("phase", "") != "wait_partner":
			continue
		if not action.is_empty() and state.get("action", "") != action:
			continue
		return candidate
	return -1


static func available_for_invitation(state: Dictionary, activities: Dictionary) -> bool:
	if state.get("phase", "") not in ["act", "dwell"] or state.has("armor_request_id"):
		return false
	var action := String(state.get("action", ""))
	if state.phase == "act" and (state.get("night_mat_sleeping", false) or action in ["work", "cushion"] or action.begins_with("labor_") or action == "ramen_help"):
		return false
	return not bool(activities.get(action, {}).get("paired", false))


static func available_partner_index(states: Array[Dictionary], index: int, activities: Dictionary,
		unavailable: Array = [], activity: String = "", preferences: Dictionary = {},
		preferred_id: String = "") -> int:
	var best := -1
	var best_cost := INF
	var source := states[index]
	var origin: Vector2 = source.get("position", Vector2.ZERO)
	for candidate in range(states.size()):
		if candidate == index or candidate in unavailable:
			continue
		var state: Dictionary = states[candidate]
		if not available_for_invitation(state, activities):
			continue
		if not preferred_id.is_empty() and state.get("id") == preferred_id:
			return candidate
		var cost := origin.distance_to(state.get("position", origin)) - float(preferences.get(candidate, 0.0))
		if not activity.is_empty() and share_activity(source.get("id", ""), state.get("id", ""), activity):
			cost -= 48.0
		if (source.has("last_companion") and source.last_companion == state.get("id")) \
				or (state.has("last_companion") and state.last_companion == source.get("id")):
			cost += 160.0
		if cost < best_cost:
			best_cost = cost
			best = candidate
	return best


static func can_start_pair(first: Dictionary, second: Dictionary, distance: float) -> bool:
	return first.get("phase", "") == "wait_partner" and second.get("phase", "") == "wait_partner" \
		and first.get("action", "") == second.get("action", "") and distance <= 115.0


static func can_invite_partner(partner: Dictionary, action: String) -> bool:
	return partner.get("phase", "") != "wait_partner" and partner.get("action", "") != action


static func priority_action(state: Dictionary, props: Array, placed_props: Dictionary,
		game_seconds: float, last_friend_time: float, pair_action: String, settings: Dictionary) -> String:
	if game_seconds >= float(settings.first_friend_after) and last_friend_time == -INF and pair_action.is_empty():
		return "friend"
	var used: Dictionary = state.get("used_props", {})
	for definition: Dictionary in props:
		var prop_id: String = definition.id
		if prop_id != "cushion" and placed_props.has(prop_id) and not used.has(prop_id):
			return prop_id
	return ""


# The optional nap is Hachiware's quiet moment after an outing, not a task
# that every new resident must complete on first seeing a prop.
static func wants_nap(state: Dictionary, environment: Dictionary, now: float) -> bool:
	if state.id != "hachiware" or environment.period != "day" or environment.raining:
		return false
	var recent: Array = state.get("recent", [])
	if recent.is_empty() or recent.back() in ["home", "rest", "cushion", "shared_shade"]:
		return false
	return need_bonus("rest", state, now) >= 0.15 and need_bonus("eat", state, now) < 2.0


# Local follow-ups are V2 choices, never guaranteed scenes or new canon pairings.
# Only a completed action can seed one. Weather, route cost and needs still apply.
static func follow_up(state: Dictionary, environment: Dictionary) -> String:
	var recent: Array = state.get("recent", [])
	if recent.is_empty() or environment.get("period") not in ["morning", "day", "evening"] or environment.get("raining", false):
		return ""
	var last: String = recent.back()
	var next := ""
	match state.get("id", ""):
		"chiikawa":
			if last in ["work", "labor_stickers"]:
				next = "exam_study"
		"hachiware":
			if last in ["friend", "shared_meal"]:
				next = "river_lookout"
		"usagi":
			if last in ["eat", "rest", "snack_basket"]:
				next = "field_roam"
		"shisa":
			if last == "ramen_help":
				next = "exam_study"
		"kani":
			if last == "bookshop_visit":
				next = "meadow_rest"
		"rakko":
			if last in ["forest_observe", "labor_scout", "event_walk"]:
				next = "snack_basket"
		"kurimanju":
			if last in ["work", "east_walk", "river_lookout"]:
				next = "southeast_rest"
		"momonga":
			if last in ["eat", "rest", "meadow_rest"]:
				next = "friend"
	return "" if recent.has(next) else next


static func choose_action(state: Dictionary, resident: Dictionary, candidates: Array[String], materials: int,
		game_seconds: float, work_cooldown: float, route_reversals: Dictionary = {}, route_lengths: Dictionary = {},
		stocked_work_penalty: float = 0.0, environment_weights: Dictionary = {}, environment: Dictionary = {},
		destination_pressure: Dictionary = {}) -> String:
	var best := "work"
	var best_score := -INF
	var intent := follow_up(state, environment)
	var all_reverse := not candidates.is_empty()
	for candidate in candidates:
		if int(route_reversals.get(candidate, 0)) == 0:
			all_reverse = false
	for candidate in candidates:
		var score := 3.2 if candidate == "work" and materials < 2 else 1.2 if candidate == "work" else 1.0
		if candidate == resident.get("preference", ""):
			score += 0.8
		if candidate == "labor_scout":
			score += 1.4 if resident.get("field_job") == candidate else 0.75
		if candidate == "field_roam":
			score += field_roam_interest(state, resident)
			if materials >= 2 and environment.get("period") in ["morning", "day", "evening"]:
				score += 0.65
		var favorite := int(resident.get("preferred_outings", []).find(candidate))
		if favorite >= 0 and environment.get("period") in ["morning", "day"]:
			score += maxf(0.0, 1.05 - favorite * 0.25)
		if candidate == intent and int(route_reversals.get(candidate, 0)) == 0:
			score += 1.6 * clampf(1.0 - float(route_lengths.get(candidate, 0.0)) / 1300.0, 0.0, 1.0)
		score -= float(destination_pressure.get(candidate, 0.0))
		if state.get("recent", []).has(candidate):
			score -= 3.0
		if candidate == "home":
			score -= 0.4
		if candidate == "work" and materials >= 2 and game_seconds - float(state.get("last_work_time", -INF)) < work_cooldown:
			score -= 3.0
		if candidate == "work":
			score -= stocked_work_penalty
		score += need_bonus(candidate, state, game_seconds)
		score += (clampf(float(environment_weights.get(candidate, 1.0)), 0.0, 3.0) - 1.0) * 1.2
		var reverse_cost := minf(float(route_reversals.get(candidate, 0)) * 0.45, 1.8)
		if candidate == "work" and materials < 2:
			reverse_cost = minf(reverse_cost, 0.2)
		score -= reverse_cost
		if all_reverse:
			score -= minf(float(route_lengths.get(candidate, 0.0)) / 1000.0, 0.4)
		if not environment.is_empty() and route_lengths.has(candidate):
			score += destination_interest(candidate, state, resident, float(route_lengths[candidate]), environment)
		var draw := float((hash([state.get("id", ""), state.get("visits", 0), candidate]) & 0x7fffffff) % 1000) / 1000.0
		score += draw * 1.5
		if score > best_score:
			best_score = score
			best = candidate
	return best


# A short local outing and a first daylight excursion have different reasons
# to win. Actual long routes cost some interest without forbidding travel.
static func destination_interest(action: String, state: Dictionary, resident: Dictionary, distance: float, environment: Dictionary) -> float:
	var long_walk := clampf((distance - 300.0) / 1400.0, 0.0, 1.0)
	if action in ["home", "rest", "cushion"]:
		var daylight_home: bool = action == "home" and environment.get("period") in ["morning", "day"]
		return -0.65 * long_walk - (0.45 if daylight_home and not environment.get("raining", false) else 0.0)
	if action not in ["east_walk", "event_walk", "river_lookout", "southeast_rest", "meadow_rest", "explore_walk", "forest_observe"]:
		return 0.0
	var score := 0.75 * clampf(1.0 - distance / 950.0, 0.0, 1.0) - 0.45 * long_walk
	if (resident.get("preference") == "rest" and action in ["river_lookout", "southeast_rest", "meadow_rest"]) \
			or (resident.get("preference") == "work" and action in ["explore_walk", "event_walk", "forest_observe"]) \
			or (resident.get("preference") == "eat" and action == "east_walk"):
		score += 0.3
	var recent: Array = state.get("recent", [])
	var everyday: bool = recent.any(func(entry): return entry in ["eat", "work", "home", "bookshop_visit", "exam_study"])
	if environment.get("period") in ["morning", "day"] and everyday and not recent.has(action):
		score += 0.85 if action in ["river_lookout", "southeast_rest", "meadow_rest"] and not environment.get("raining", false) else 0.55
		if action == "forest_observe" and not environment.get("raining", false):
			# Passing the grove offers a short detour without pulling residents across town.
			score += 1.6 * clampf(1.0 - distance / 320.0, 0.0, 1.0)
	return score


# Existing resident preferences affect curiosity without creating new canon
# traits. A varied completed routine builds interest; recent roaming does not.
static func field_roam_interest(state: Dictionary, resident: Dictionary) -> float:
	var interest := float({"rest": 0.55, "eat": 0.35, "work": 0.15}.get(resident.get("preference", ""), 0.3))
	var recent: Array = state.get("recent", [])
	if recent.has("field_roam"):
		return interest
	var everyday := {}
	for action in recent:
		if action in ["work", "rest", "eat", "home"]:
			everyday[action] = true
	return interest + minf(float(everyday.size()) * 0.2, 0.6)


# Needs use simulation time, including time spent representing a live session.
static func need_bonus(action: String, state: Dictionary, now: float) -> float:
	var rhythm := float(state.get("need_rhythm", 1.0))
	var hunger := clampf((now - float(state.get("last_meal_at", now))) / (160.0 * rhythm), 0.0, 1.0)
	var fatigue := clampf((now - float(state.get("last_rest_at", now))) / (210.0 * rhythm), 0.0, 1.0)
	match action:
		"eat", "shared_meal":
			return hunger * hunger * 3.2
		"rest", "home", "cushion", "river_lookout", "southeast_rest", "meadow_rest", "shared_shade":
			return fatigue * fatigue * 2.5
	return 0.0
