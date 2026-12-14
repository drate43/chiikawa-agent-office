extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE STOCKED WORK RHYTHM FAIL: " + message)


func _run() -> void:
	var save_paths := ["/private/tmp/idle-stocked-baseline-%d.json" % OS.get_process_id(),
		"/private/tmp/idle-stocked-tuned-%d.json" % OS.get_process_id()]
	var villages := []
	for path in save_paths:
		DirAccess.remove_absolute(path)
		var village := SCENE.instantiate()
		village.save_path = path
		village.live_bridge_enabled = false
		# Guest visits depend on camera visibility. Give each village its own camera view.
		var viewport := SubViewport.new()
		viewport.size = root.size
		root.add_child(viewport)
		viewport.add_child(village)
		village.set_process(false)
		villages.append(village)
	villages[0].content.settings.stocked_work_penalty = 0.0
	var milestones := []
	for _index in range(villages.size()):
		milestones.append({"first_prop": -1, "shade": -1, "work_after_shade": 0,
			"work_before_shade": 0})
	var props := ["cushion", "snack_basket", "tidy_basket"]
	for game_time in range(5, 3605, 5):
		for index in range(villages.size()):
			var village = villages[index]
			var marker: Dictionary = milestones[index]
			village.tick_game(5.0)
			for prop_id in props:
				if not village.placed_props.has(prop_id) and village.place_prop(prop_id) and marker.first_prop < 0:
					marker.first_prop = game_time
			if village.game_snapshot().restoration_unlocked:
				village.restore_shared_shade()
			if marker.shade < 0 and village.restoration_stage == village.content.restoration.stage_costs.size():
				marker.shade = game_time
			if village.game_snapshot().garden_unlocked:
				if village.garden_state.variant == "":
					village.plant_garden("flower")
				elif village.garden_state.variant == "flower" and village.garden_state.meal_served:
					village.plant_garden("berry")
				if village.garden_state.observed_scene and not village.garden_state.meal_served:
					village.prepare_shared_meal()
			milestones[index] = marker
	for index in range(villages.size()):
		var village = villages[index]
		var marker: Dictionary = milestones[index]
		for entry: Dictionary in village.activity_log:
			if entry.action != "work":
				continue
			if float(entry.time) < float(marker.shade):
				marker.work_before_shade += 1
			else:
				marker.work_after_shade += 1
		milestones[index] = marker
	var baseline: Dictionary = milestones[0]
	var tuned: Dictionary = milestones[1]
	_check(baseline.first_prop > 0 and baseline.first_prop == tuned.first_prop,
		"the first purchase retains its original timing")
	_check(baseline.shade > 0 and baseline.shade == tuned.shade,
		"the shared shade completion retains its original timing")
	_check(baseline.work_before_shade == tuned.work_before_shade,
		"the first progression uses the original material rate")
	_check(tuned.work_after_shade <= baseline.work_after_shade - 7,
		"stocked residents meaningfully reduce virtual jobs after restoration")
	_check(villages[1].discovered_scenes.has("garden_flower") and int(villages[1].garden_state.cycle) >= 2,
		"lower job frequency still funds the first garden scene and berry replanting")
	_check(villages[1].materials >= 0, "the resource balance never becomes negative")
	var tuned_village = villages[1]
	var stocked_materials: int = tuned_village.materials
	var prepared_meals := 0
	for entry: Dictionary in tuned_village.activity_log:
		if entry.action == "prepare_shared_meal":
			prepared_meals += 1
	_check(stocked_materials >= int(tuned_village.content.garden.shared_meal_cost) or prepared_meals >= 2,
		"the tuned village funds the next meal or has already prepared both garden meals")
	tuned_village.materials = 0
	tuned_village.tick_game(360.0)
	var work_after_spending := 0
	for entry: Dictionary in tuned_village.activity_log:
		if entry.action == "work" and float(entry.time) > 3600.0:
			work_after_spending += 1
	_check(work_after_spending >= 2, "residents resume virtual work when the reserve is depleted")
	print("IDLE STOCKED WORK RHYTHM: %s, baseline=%s, tuned=%s, stocked_materials=%d, meals=%d, garden=%s, recovered_work=%d" % [
		"PASS" if failures == 0 else "%d FAIL" % failures, JSON.stringify(baseline), JSON.stringify(tuned),
		stocked_materials, prepared_meals, JSON.stringify(tuned_village.garden_state), work_after_spending])
	for village in villages:
		village.get_viewport().queue_free()
	await process_frame
	for path in save_paths:
		DirAccess.remove_absolute(path)
	quit(0 if failures == 0 else 1)
