extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var village := SCENE.instantiate()
	village.save_path = "/private/tmp/cf-natural-%d.json" % OS.get_process_id()
	village.settings_path = village.save_path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.environment_elapsed_offset = float(OS.get_environment("CF_OFFSET"))
	print("start ", village._environment_state(), " offset ", village.environment_elapsed_offset, " local ", Time.get_datetime_string_from_system())
	var save_path: String = village.save_path
	var first := INF
	var counts := {}
	var previous := 0
	var rain_samples := 0
	for tick in 7200:
		village.tick_game(0.25)
		if tick % 4 == 3 and village._environment_state().raining:
			rain_samples += 1
		if previous == village.activity_log.size():
			continue
		for entry: Dictionary in village.activity_log.slice(previous):
			if entry.scene_id == "":
				continue
			counts[entry.scene_id] = counts.get(entry.scene_id, 0) + 1
			if entry.scene_id == "friends_greet":
				first = minf(first, float(entry.time))
		previous = village.activity_log.size()
	print("rain_seconds ", rain_samples, " time ", village.game_seconds, " first_friend ", first, " metrics ", village.pair_metrics, " counts ", counts)
	village.free()
	for suffix in ["", ".bak", ".tmp", ".cfg"]:
		DirAccess.remove_absolute(save_path + suffix)
	quit()
