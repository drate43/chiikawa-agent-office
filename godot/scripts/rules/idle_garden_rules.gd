extends RefCounted


static func unlocked(restoration_stage: int, restoration_total_stages: int,
		discovered_scenes: Dictionary, definition: Dictionary) -> bool:
	return restoration_stage >= restoration_total_stages \
		and int(discovered_scenes.get(String(definition.required_scene), 0)) > 0


static func can_replant(variant: String, state: Dictionary, definition: Dictionary) -> bool:
	return definition.variants.has(variant) and state.get("variant", "") != "" \
		and state.get("variant", "") != variant and bool(state.get("observed_scene", false)) \
		and next_stage(state, definition) == definition.stage_seconds.size() - 1


static func can_plant(variant: String, materials: int, state: Dictionary,
		is_unlocked: bool, definition: Dictionary) -> bool:
	return is_unlocked and materials >= int(definition.cost) and definition.variants.has(variant) \
		and not bool(state.get("meal_prepared", false)) \
		and (state.get("variant", "") == "" or can_replant(variant, state, definition))


static func can_prepare_shared_meal(materials: int, state: Dictionary, definition: Dictionary) -> bool:
	return materials >= int(definition.shared_meal_cost) and bool(state.get("observed_scene", false)) \
		and not bool(state.get("meal_prepared", false)) and not bool(state.get("meal_served", false)) \
		and next_stage(state, definition) == definition.stage_seconds.size() - 1


static func next_stage(state: Dictionary, definition: Dictionary) -> int:
	if not definition.variants.has(String(state.get("variant", ""))):
		return -1
	var elapsed := maxf(0.0, float(state.get("elapsed_game_seconds", 0.0)))
	var stage := 0
	for index in range(definition.stage_seconds.size()):
		if elapsed < float(definition.stage_seconds[index]):
			break
		stage = index
	return stage


static func advance_elapsed(state: Dictionary, seconds: float) -> Dictionary:
	var advanced := state.duplicate(true)
	if state.get("variant", "") != "":
		advanced.elapsed_game_seconds = maxf(0.0, float(state.get("elapsed_game_seconds", 0.0))) + maxf(0.0, seconds)
	return advanced


static func can_record_scene(state: Dictionary, scene_id: String,
		paired_complete: bool, definition: Dictionary) -> bool:
	var variant: String = state.get("variant", "")
	return paired_complete and not bool(state.get("observed_scene", false)) \
		and definition.variants.has(variant) and next_stage(state, definition) == definition.stage_seconds.size() - 1 \
		and String(definition.scene_ids.get(variant, "")) == scene_id
