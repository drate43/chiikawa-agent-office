extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE RESTORATION FAIL: " + message)


func _write_save(path: String, materials: int, props: Dictionary, scenes: Dictionary, stage: int = 0) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "fixture save can be written")
	if file == null:
		return
	file.store_string(JSON.stringify({"materials": materials, "placed_props": props,
		"discovered_scenes": scenes, "restoration_stage": stage,
		"saved_at": int(Time.get_unix_time_from_system())}))
	file.close()


func _run() -> void:
	var save_path := "/private/tmp/idle-restoration-%d.json" % OS.get_process_id()
	_write_save(save_path, 40, {"cushion": true, "snack_basket": true}, {}, 0)
	var village := SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	_check(not village.game_snapshot().restoration_unlocked, "placing props alone cannot unlock restoration")
	_check(not village.restore_shared_shade(), "locked restoration cannot spend materials")
	_check(village.game_snapshot().materials == 40, "locked restoration leaves materials intact")
	village.queue_free()
	await process_frame

	_write_save(save_path, 40, {"cushion": true}, {"cushion_nap": 1, "snack_share": 1}, 0)
	village = SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	_check(not village.game_snapshot().restoration_unlocked, "both props must be placed before restoration")
	_check(not village.restore_shared_shade(), "a missing prop prevents restoration")
	village.queue_free()
	await process_frame

	_write_save(save_path, 40, {"cushion": true, "snack_basket": true}, {"cushion_nap": 1}, 0)
	village = SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	_check(not village.game_snapshot().restoration_unlocked, "both required scenes must be watched")
	_check(not village.restore_shared_shade(), "one watched scene cannot unlock restoration")
	village.queue_free()
	await process_frame

	_write_save(save_path, 40, {"cushion": true, "snack_basket": true},
		{"cushion_nap": 1, "snack_share": 1}, 0)
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var stage_costs: Array = content.restoration.stage_costs
	_check(stage_costs.size() == 3, "restoration defines three stage costs")
	village = SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	_check(village.game_snapshot().restoration_unlocked, "watched cushion and snack scenes unlock restoration")
	var prior_materials := 40
	for stage in range(1, 4):
		_check(village.restore_shared_shade(), "stage %d can be restored" % stage)
		var current: Dictionary = village.game_snapshot()
		_check(int(current.restoration_stage) == stage, "restoration advances exactly one stage")
		_check(int(current.materials) == prior_materials - int(stage_costs[stage - 1]),
			"each stage spends its data-defined cost")
		prior_materials = int(current.materials)
	_check(not village.restore_shared_shade(), "completed restoration cannot charge again")
	_check(village.game_snapshot().materials == prior_materials, "completed restoration keeps remaining materials")
	village.queue_free()
	await process_frame

	var restored := SCENE.instantiate()
	restored.save_path = save_path
	root.add_child(restored)
	restored.set_process(false)
	_check(int(restored.game_snapshot().restoration_stage) == 3, "restoration survives a restart")
	restored.tick_game(900.0)
	var watched := false
	for entry in restored.game_snapshot().activity_log:
		if String(entry.get("scene_id", "")) == "shared_shade":
			watched = true
			break
	_check(watched, "completed shade creates a two-resident scene during natural play")
	_check(restored.game_snapshot().discovered_scenes.has("shared_shade"), "watched shade scene enters the album")
	restored.queue_free()
	DirAccess.remove_absolute(save_path)
	print("IDLE RESTORATION: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
