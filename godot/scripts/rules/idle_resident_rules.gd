extends RefCounted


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


static func available_partner_index(states: Array[Dictionary], index: int, activities: Dictionary) -> int:
	for candidate in range(states.size()):
		if candidate == index:
			continue
		var state: Dictionary = states[candidate]
		if state.get("phase", "") not in ["act", "dwell"]:
			continue
		if bool(activities.get(String(state.get("action", "")), {}).get("paired", false)):
			continue
		return candidate
	return -1


static func can_start_pair(first: Dictionary, second: Dictionary, distance: float) -> bool:
	return first.get("phase", "") == "wait_partner" and second.get("phase", "") == "wait_partner" \
		and first.get("action", "") == second.get("action", "") and distance <= 115.0


static func can_invite_partner(partner: Dictionary, action: String) -> bool:
	return partner.get("phase", "") != "wait_partner" and partner.get("action", "") != action


static func priority_action(state: Dictionary, props: Array, placed_props: Dictionary, cushion_owner: int,
		index: int, game_seconds: float, last_friend_time: float, pair_action: String, settings: Dictionary) -> String:
	if game_seconds >= float(settings.first_friend_after) and last_friend_time == -INF and pair_action.is_empty():
		return "friend"
	var used: Dictionary = state.get("used_props", {})
	for definition: Dictionary in props:
		var prop_id: String = definition.id
		if placed_props.has(prop_id) and not used.has(prop_id):
			if prop_id != "cushion" or cushion_owner < 0 or cushion_owner == index:
				return prop_id
	return ""


static func choose_action(state: Dictionary, resident: Dictionary, candidates: Array[String], materials: int,
		game_seconds: float, work_cooldown: float, route_reversals: Dictionary = {}, route_lengths: Dictionary = {},
		stocked_work_penalty: float = 0.0) -> String:
	var best := "work"
	var best_score := -INF
	var all_reverse := not candidates.is_empty()
	for candidate in candidates:
		if int(route_reversals.get(candidate, 0)) == 0:
			all_reverse = false
	for candidate in candidates:
		var score := 3.2 if candidate == "work" and materials < 2 else 1.2 if candidate == "work" else 1.0
		if candidate == resident.get("preference", ""):
			score += 0.8
		if state.get("recent", []).has(candidate):
			score -= 3.0
		if candidate == "home":
			score -= 0.4
		if candidate == "work" and materials >= 2 and game_seconds - float(state.get("last_work_time", -INF)) < work_cooldown:
			score -= 3.0
		if candidate == "work":
			score -= stocked_work_penalty
		var reverse_cost := minf(float(route_reversals.get(candidate, 0)) * 0.45, 1.8)
		if candidate == "work" and materials < 2:
			reverse_cost = minf(reverse_cost, 0.2)
		score -= reverse_cost
		if all_reverse:
			score -= minf(float(route_lengths.get(candidate, 0.0)) / 1000.0, 0.4)
		var draw := float((hash([state.get("id", ""), state.get("visits", 0), candidate]) & 0x7fffffff) % 1000) / 1000.0
		score += draw * 1.5
		if score > best_score:
			best_score = score
			best = candidate
	return best
