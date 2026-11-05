extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE LONG LOOP RETURN FAIL: " + message)


func _record(sequence: int, event: String, lifecycle: String) -> Dictionary:
	return {"key": "codex:long-loop", "provider": "codex", "sessionId": "long-loop",
		"eventSequence": sequence, "lastEvent": event, "lifecycle": lifecycle,
		"currentActivity": "coding", "connected": true, "taskProgress": {"startedAt": 1}}


func _run() -> void:
	var save_path := "/private/tmp/idle-long-loop-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var first_meal_prepared := 0
	var props := ["cushion", "snack_basket", "tidy_basket"]
	for step in range(900):
		village.tick_game(5.0)
		for prop_id in props:
			if not village.placed_props.has(prop_id):
				village.place_prop(prop_id)
		if village.game_snapshot().restoration_unlocked:
			village.restore_shared_shade()
		if village.game_snapshot().garden_unlocked and village.garden_state.variant == "":
			village.plant_garden("flower")
		if village.garden_state.observed_scene and not village.garden_state.meal_prepared \
				and not village.garden_state.meal_served:
			var before: int = village.materials
			if village.prepare_shared_meal():
				first_meal_prepared += 1
				_check(village.materials == before - int(village.content.garden.shared_meal_cost),
					"the first table charges only its configured cost")
		if village.garden_state.meal_served:
			break
	_check(village.garden_state.meal_served and first_meal_prepared == 1,
		"flower observation leads to exactly one prepared and served meal")
	_check(int(village.discovered_scenes.get("garden_flower", 0)) == 1,
		"the first cycle discovers one flower scene")
	var first_growth_visits := 0
	for entry: Dictionary in village.activity_log:
		if entry.action == "garden_tend":
			first_growth_visits += 1
	_check(first_growth_visits == 2, "the first cycle visits each growth stage exactly once")
	village._save_game()
	var saved_materials: int = village.materials
	village.queue_free()
	await process_frame
	var returned := SCENE.instantiate()
	returned.save_path = save_path
	returned.live_bridge_enabled = false
	root.add_child(returned)
	returned.set_process(false)
	_check(returned.materials == saved_materials and returned.garden_state.variant == "flower"
		and returned.garden_state.meal_served and int(returned.garden_state.cycle) == 1,
		"restart retains the completed flower cycle and material balance")
	_check(int(returned.discovered_scenes.get("garden_flower", 0)) == 1,
		"restart retains the watched flower scene once")
	returned.live_sessions.on_connection(true)
	returned.live_sessions.on_snapshot([])
	var before_live_materials: int = returned.materials
	var log_start: int = returned.activity_log.size()
	returned.live_sessions.on_session(_record(1, "turn_started", "running"))
	for step in range(400):
		returned.tick_game(0.25)
		if returned.resident_states[0].phase == "live_act":
			break
	_check(returned.resident_states[0].phase == "live_act", "a fixture AI turn reaches its workstation after restart")
	returned.live_sessions.on_session(_record(2, "turn_completed", "completed"))
	returned.tick_game(2.25)
	_check(not returned.live_sessions.snapshot().slots.has(0) and returned.resident_states[0].phase != "live_act",
		"the resident returns to village life after the fixture AI turn")
	var virtual_jobs := 0
	for index in range(log_start, returned.activity_log.size()):
		if returned.activity_log[index].action == "work":
			virtual_jobs += 1
	_check(returned.materials - before_live_materials == virtual_jobs
		and int(returned.discovered_scenes.get("garden_flower", 0)) == 1,
		"the fixture AI turn grants no virtual material or garden discovery")
	for step in range(120):
		if returned.plant_garden("berry"):
			break
		returned.tick_game(5.0)
	_check(returned.garden_state.variant == "berry" and int(returned.garden_state.cycle) == 2,
		"the resumed village funds berry replanting")
	var second_meal_prepared := 0
	for step in range(900):
		returned.tick_game(5.0)
		if returned.garden_state.observed_scene and not returned.garden_state.meal_prepared \
				and not returned.garden_state.meal_served:
			var before: int = returned.materials
			if returned.prepare_shared_meal():
				second_meal_prepared += 1
				_check(returned.materials == before - int(returned.content.garden.shared_meal_cost),
					"the second table charges only its configured cost")
		if returned.garden_state.meal_served:
			break
	_check(returned.garden_state.meal_served and second_meal_prepared == 1,
		"berry observation leads to exactly one prepared and served meal")
	_check(int(returned.discovered_scenes.get("garden_flower", 0)) == 1
		and int(returned.discovered_scenes.get("garden_berry", 0)) == 1,
		"the two mature garden scenes are each recorded once")
	_check(not returned.prepare_shared_meal() and returned.materials >= 0,
		"the completed cycle cannot charge another meal or create negative resources")
	var second_growth_visits := 0
	for entry: Dictionary in returned.activity_log:
		if entry.action == "garden_tend":
			second_growth_visits += 1
	_check(second_growth_visits == 2, "the second cycle visits each growth stage exactly once")
	returned.materials = 0
	var third_log_start: int = returned.activity_log.size()
	for step in range(120):
		if returned.plant_garden("flower"):
			break
		returned.tick_game(5.0)
	var third_work_rewards := 0
	for index in range(third_log_start, returned.activity_log.size()):
		if returned.activity_log[index].action == "work":
			third_work_rewards += 1
	_check(returned.garden_state.variant == "flower" and int(returned.garden_state.cycle) == 3,
		"virtual work eventually funds a third planting after the second meal")
	_check(third_work_rewards >= int(returned.content.garden.cost),
		"all third-planting materials are earned through virtual work after the reserve reaches zero")
	print("IDLE LONG LOOP RETURN: %s, flower_growth=%d, berry_growth=%d, third_work=%d, materials=%d" % [
		"PASS" if failures == 0 else "%d FAIL" % failures, first_growth_visits, second_growth_visits,
		third_work_rewards, returned.materials])
	returned.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	quit(0 if failures == 0 else 1)
