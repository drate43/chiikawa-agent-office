extends RefCounted


static func unlocked(placed_props: Dictionary, discovered_scenes: Dictionary, definition: Dictionary) -> bool:
	for prop_id in definition.required_props:
		if not placed_props.has(String(prop_id)):
			return false
	for scene_id in definition.required_scenes:
		if int(discovered_scenes.get(String(scene_id), 0)) < 1:
			return false
	return true


static func next_cost(stage: int, definition: Dictionary) -> int:
	var costs: Array = definition.stage_costs
	if stage < 0 or stage >= costs.size():
		return -1
	return int(costs[stage])


static func can_restore(stage: int, materials: int, placed_props: Dictionary,
		discovered_scenes: Dictionary, definition: Dictionary) -> bool:
	var cost := next_cost(stage, definition)
	return cost >= 0 and materials >= cost and unlocked(placed_props, discovered_scenes, definition)
