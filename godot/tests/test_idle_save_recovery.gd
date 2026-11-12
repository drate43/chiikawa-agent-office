extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE SAVE RECOVERY FAIL: " + message)


func _village(path: String) -> Node:
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	return village


func _run() -> void:
	var path := "/private/tmp/idle-save-recovery-%d.json" % OS.get_process_id()
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	var village := _village(path)
	village.materials = 7
	village.placed_props = {"cushion": true}
	village.discovered_scenes = {"daily_work": 1}
	village.album_seen_count = 1
	village.restoration_stage = 2
	village.garden_state = {"variant": "flower", "elapsed_game_seconds": 12.0,
		"observed_scene": false, "cycle": 1, "meal_prepared": false, "meal_served": false,
		"noticed_stage": 0}
	village._save_game()
	village.materials = 9
	village._save_game()
	_check(FileAccess.file_exists(path) and FileAccess.file_exists(path + ".bak"),
		"a completed replacement retains the previous save")
	_check(int(JSON.parse_string(FileAccess.get_file_as_string(path)).get("schema_version", -1)) == 1,
		"new saves declare their schema version")
	village.queue_free()
	await process_frame

	var normal := _village(path)
	_check(normal.materials == 9, "the intact primary save takes priority over the backup")
	normal.queue_free()
	await process_frame

	var damaged := FileAccess.open(path, FileAccess.WRITE)
	damaged.store_string("{\"materials\":")
	damaged.close()
	var recovered := _village(path)
	_check(recovered.materials == 7 and recovered.placed_props.has("cushion")
		and recovered.restoration_stage == 2, "the backup restores materials, props and shade")
	_check(recovered.garden_state.variant == "flower" and recovered.discovered_scenes.size() == 1
		and recovered.album_seen_count == 1, "the backup restores one garden and one read album scene")
	recovered._save_game()
	_check(JSON.parse_string(FileAccess.get_file_as_string(path)) is Dictionary,
		"saving after recovery replaces the damaged primary")
	_check(JSON.parse_string(FileAccess.get_file_as_string(path + ".bak")) is Dictionary,
		"saving after recovery keeps the valid backup")
	recovered.queue_free()
	await process_frame

	DirAccess.remove_absolute(path)
	var interrupted := _village(path)
	_check(interrupted.materials == 7 and interrupted.discovered_scenes.size() == 1,
		"a missing primary after rotation loads the backup")
	interrupted.queue_free()
	await process_frame

	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	var legacy := FileAccess.open(path, FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"materials": 3, "discovered_scenes": {"daily_work": 2},
		"saved_at": int(Time.get_unix_time_from_system())}))
	legacy.close()
	var previous := _village(path)
	_check(previous.materials == 3 and previous.album_seen_count == 1,
		"older saves without new fields remain compatible")
	previous.queue_free()
	await process_frame
	var backup := FileAccess.open(path + ".bak", FileAccess.WRITE)
	backup.store_string(FileAccess.get_file_as_string(path))
	backup.close()
	var future := FileAccess.open(path, FileAccess.WRITE)
	future.store_string(JSON.stringify({"schema_version": 2, "materials": 99,
		"saved_at": int(Time.get_unix_time_from_system())}))
	future.close()
	var future_text := FileAccess.get_file_as_string(path)
	var older := _village(path)
	_check(older.save_read_only and older.summary_label.visible and older.materials == 0,
		"a newer save blocks fallback to an older backup and explains why")
	var blocked_controls := true
	for button: Button in older.prop_buttons.values():
		blocked_controls = blocked_controls and button.disabled
	for button: Button in older.garden_buttons.values():
		blocked_controls = blocked_controls and button.disabled
	_check(blocked_controls and older.restoration_button.disabled and older.shared_meal_button.disabled,
		"a newer save disables progression controls")
	_check(not older.place_prop("cushion") and not older.plant_garden("flower"),
		"a newer save cannot spend or unlock progress")
	older.tick_game(30.0)
	older._save_game()
	_check(FileAccess.get_file_as_string(path) == future_text,
		"a newer save is never overwritten by this version")
	older.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE SAVE RECOVERY: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
