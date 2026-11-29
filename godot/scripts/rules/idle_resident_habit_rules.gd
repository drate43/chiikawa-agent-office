extends RefCounted

const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const FINISH_MARGIN := 0.25
const MIN_IDLE_SECONDS := 0.4


static func duration(habit: Dictionary) -> float:
	var result := 0.0
	for beat: Array in habit.beats:
		result += float(beat[2])
	return result


static func eligible(state: Dictionary, routine_clear: bool, dry: bool, snack_pair := false) -> bool:
	var habit: Dictionary = Catalog.HABITS.get(String(state.id), {})
	var stationary: bool = (state.phase in ["act", "explore_pause"] and String(state.get("pending_pair", "")).is_empty()) \
		or (snack_pair and state.phase == "pair_act" and state.action == "snack_basket")
	return not habit.is_empty() and routine_clear and dry \
		and stationary and state.action in habit.actions \
		and not bool(state.get("night_mat_sleeping", false)) \
		and not state.has("exploration_approach_owner") and not state.has("exploration_approach_peer")


static func can_start(state: Dictionary, now: float, ready_at: float, observer_near: bool) -> bool:
	var habit: Dictionary = Catalog.HABITS.get(String(state.id), {})
	return not habit.is_empty() and now >= ready_at \
		and float(state.remaining) >= duration(habit) + FINISH_MARGIN \
		and (not habit.get("nearby_observer", false) or observer_near)


static func beat_index(habit: Dictionary, elapsed: float) -> int:
	var endpoint := 0.0
	for index in habit.beats.size():
		endpoint += float(habit.beats[index][2])
		if elapsed < endpoint - 0.00001:
			return index
	return -1
