extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE SHARED MEAL FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-shared-meal-%d.json" % OS.get_process_id()
	var fixture := {"materials": 16, "placed_props": {"cushion": true, "snack_basket": true, "tidy_basket": true},
		"discovered_scenes": {"shared_shade": 1, "garden_flower": 1}, "restoration_stage": 3,
		"garden": {"variant": "flower", "elapsed_game_seconds": 900.0, "observed_scene": true,
			"cycle": 2, "meal_prepared": false, "meal_served": false},
		"saved_at": int(Time.get_unix_time_from_system())}
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(fixture))
	file.close()
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(village.prepare_shared_meal(), "an observed crop can prepare one shared meal")
	_check(village.game_snapshot().materials == 8, "preparing spends only its configured cost")
	_check(not village.prepare_shared_meal(), "the same growing cycle cannot be charged twice")
	_check(not village.plant_garden("berry"), "a prepared meal is served before replanting")
	village.queue_free()
	await process_frame
	var returned := SCENE.instantiate()
	returned.save_path = save_path
	returned.live_bridge_enabled = false
	root.add_child(returned)
	returned.set_process(false)
	_check(returned.game_snapshot().garden.meal_prepared, "the prepared table survives restart")
	var gathered_at_garden := false
	for step in range(1200):
		returned.tick_game(0.25)
		if returned.pair_session.get("action", "") == "shared_meal" and returned.pair_session.get("phase", "") == "travel":
			var garden_point: Vector2 = returned._point(returned.content.garden.point)
			if returned.resident_nodes[0].position.distance_to(garden_point) < 100.0 \
					and returned.resident_nodes[1].position.distance_to(garden_point) < 100.0:
				gathered_at_garden = true
		if returned.game_snapshot().garden.meal_served:
			break
	_check(gathered_at_garden, "the pair gathers at the observed garden before walking to the table")
	_check(returned.game_snapshot().garden.meal_served, "two residents reach and share the prepared table")
	var meal_activities := 0
	for activity in returned.activity_log:
		if activity.action == "shared_meal":
			meal_activities += 1
	_check(meal_activities == 2, "one shared meal has two participants")
	_check(not returned.prepare_shared_meal(), "the same cycle cannot buy a served meal again")
	var previous_cycle: int = int(returned.garden_state.cycle)
	_check(returned.plant_garden("berry"), "a served meal permits the next garden variety")
	_check(int(returned.garden_state.cycle) == previous_cycle + 1 and not returned.garden_state.meal_served,
		"replanting starts a new meal cycle")
	returned.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE SHARED MEAL: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
