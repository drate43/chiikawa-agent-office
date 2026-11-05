extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE GARDEN RETURN FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-garden-return-%d.json" % OS.get_process_id()
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	_check(file != null, "fixture save file can be created")
	if file == null:
		quit(1)
		return
	file.store_string(JSON.stringify({"materials": 4, "placed_props": {},
		"discovered_scenes": {"shared_shade": 1}, "restoration_stage": 3,
		"saved_at": int(Time.get_unix_time_from_system())}))
	file.close()
	var village := SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	_check(village.game_snapshot().garden_unlocked, "observed shared shade unlocks the garden")
	_check(village.plant_garden("flower"), "four materials plant the first garden variant")
	_check(village.game_snapshot().materials == 0, "planting spends the configured materials")
	village.queue_free()
	await process_frame

	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	_check(saved is Dictionary, "the planted garden is saved")
	if not saved is Dictionary:
		quit(1)
		return
	saved.saved_at = int(Time.get_unix_time_from_system()) - 3600
	file = FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()
	var returned := SCENE.instantiate()
	returned.save_path = save_path
	root.add_child(returned)
	returned.set_process(false)
	var snapshot: Dictionary = returned.game_snapshot()
	_check(snapshot.materials == 3, "offline material gain remains capped at three")
	var garden_config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		"res://data/idle_game/village.json")).garden
	var maturity_seconds: float = float(garden_config.stage_seconds.back())
	_check(snapshot.garden.variant == "flower" and float(snapshot.garden.elapsed_game_seconds) >= maturity_seconds,
		"offline time grows the saved garden to maturity")
	_check(not snapshot.garden.observed_scene and not snapshot.discovered_scenes.has("garden_flower"),
		"offline growth does not invent a watched garden scene")
	for step in range(120):
		returned.tick_game(5.0)
		if returned.game_snapshot().discovered_scenes.has("garden_flower"):
			break
	snapshot = returned.game_snapshot()
	_check(int(snapshot.discovered_scenes.get("garden_flower", 0)) == 1 and snapshot.garden.observed_scene,
		"only one live shared visit records the flower scene")
	_check(not returned.plant_garden("flower"), "an observed variant cannot be planted again immediately")
	returned.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE GARDEN RETURN: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
