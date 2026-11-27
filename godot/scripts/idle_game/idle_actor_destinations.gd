extends RefCounted

# Reservations come from the currently assigned actor states, not from an independent history.
static func occupied(residents: Array, temporary: Array, excluded_index := -1) -> Dictionary:
	var result := {}
	for index in residents.size():
		if index == excluded_index:
			continue
		var goal_id := int(residents[index].get("goal_id", -1))
		if goal_id >= 0:
			result[goal_id] = true
	for goal_id in temporary:
		result[goal_id] = true
	return result


static func first_free(graph: AStar2D, candidates: Array, taken: Dictionary, start := 0) -> int:
	for offset in candidates.size():
		var id := int(candidates[(start + offset) % candidates.size()])
		if graph.has_point(id) and not taken.has(id):
			return id
	return -1
