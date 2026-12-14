extends RefCounted

const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const FINISH_MARGIN := 0.25
const MIN_IDLE_SECONDS := 0.4


static func duration(habit: Dictionary) -> float:
	var result := 0.0
	for beat: Array in habit.beats:
		result += float(beat[2])
	return result


static func _stationary(state: Dictionary) -> bool:
	if bool(state.get("night_mat_sleeping", false)) \
			or state.has("exploration_approach_owner") or state.has("exploration_approach_peer"):
		return false
	if state.action == "snack_basket":
		return state.phase == "pair_act"
	if not String(state.get("pending_pair", "")).is_empty():
		return false
	return state.phase == ("explore_pause" if state.action == "explore_walk" else "act")


static func eligible(state: Dictionary, routine_clear: bool, dry: bool, snack_pair := false) -> bool:
	if not routine_clear or not dry or not _stationary(state) or (state.action == "snack_basket" and not snack_pair):
		return false
	for habit: Dictionary in Catalog.by_resident.get(state.id, []):
		if state.action in habit.actions:
			return true
	return false


# The village finishes an approach within one pixel. Explorers may roam inside its clearing.
static func at_activity(state: Dictionary, actor_action: String, foot: Vector2,
		activities: Dictionary, graph: AStar2D, clearings: Dictionary) -> bool:
	var goal := int(state.get("goal_id", -1))
	var activity: Dictionary = activities.get(state.action, {})
	# Some approach IDs come from JSON as floats, others from the map's integer nodes.
	if not graph.has_point(goal) or graph.is_point_disabled(goal) \
			or not activity.get("approaches", []).any(func(node): return int(node) == goal):
		return false
	if state.action == "explore_walk":
		return actor_action == "explore_look" and goal == state.get("exploration_entry") \
			and clearings.has(goal) and clearings[goal].has_point(foot)
	return actor_action == activity.get("actor_action") and foot.distance_to(graph.get_point_position(goal)) <= 1.0


static func can_start(state: Dictionary, now: float, ready_at: float, observer_near: bool) -> bool:
	return not choices(state, now, ready_at, observer_near).is_empty()


# Keep the local rotation, but don't repeat the resident's last gesture at a new stop.
static func choices(state: Dictionary, now: float, ready_at: float, observer_near: bool,
		last_key := "", last_anywhere := "") -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	if now < ready_at or not _stationary(state):
		return options
	var social: Array[Dictionary] = []
	for habit: Dictionary in Catalog.by_resident.get(state.id, []):
		if state.action not in habit.actions or float(state.remaining) < duration(habit) + FINISH_MARGIN:
			continue
		var needs_friend := bool(habit.get("nearby_observer", false))
		if needs_friend and not observer_near:
			continue
		var pool := social if needs_friend else options
		# The new personal sequence gets the first visit at its preferred spot.
		if habit.has("sheet") and state.action in habit.preferred_actions:
			pool.push_front(habit)
		else:
			pool.append(habit)
	if not social.is_empty():
		social.append_array(options)
		options = social
	var previous := options.find_custom(func(habit: Dictionary): return habit.key == last_key)
	if previous >= 0:
		options = options.slice(previous + 1) + options.slice(0, previous + 1)
	# Resolve optional sheet failures before falling back to a repeat.
	if options.size() > 1 and last_anywhere != last_key:
		var recent := options.find_custom(func(habit: Dictionary): return habit.key == last_anywhere)
		if recent >= 0:
			options.append(options.pop_at(recent))
	return options


static func beat_index(habit: Dictionary, elapsed: float) -> int:
	var endpoint := 0.0
	for index in habit.beats.size():
		endpoint += float(habit.beats[index][2])
		if elapsed < endpoint - 0.00001:
			return index
	return -1
