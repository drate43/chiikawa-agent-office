extends SceneTree

const Settings := preload("res://scripts/idle_game/idle_settings.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var directory := "/private/tmp/chiikawa-idle-settings-test-%s" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(directory)
	var path := directory + "/settings.cfg"
	var game_path := directory + "/game.json"
	var game := FileAccess.open(game_path, FileAccess.WRITE)
	game.store_string('{"resources":42,"album":3}')
	game.close()
	check(Settings.load_settings(path) == Settings.defaults(), "missing settings use defaults")
	var values := {"camera_zoom": 2.0, "hidden_residents": {"chiikawa": true}, "audio_enabled": false,
		"audio_volume": 0.4, "connection_status_visible": false, "weather_mode": "rain", "automatic_observation": false, "token": "private"}
	check(Settings.save_settings(values, path) == OK, "save")
	var loaded := Settings.load_settings(path)
	check(loaded.camera_zoom == 2.0 and loaded.hidden_residents.chiikawa and not loaded.audio_enabled and loaded.audio_volume == 0.4 and not loaded.connection_status_visible, "round trip")
	check(not loaded.automatic_observation, "automatic observation opt-out survives a restart")
	check(loaded.weather_mode == "rain", "weather preference round trip")
	check(not FileAccess.get_file_as_string(path).contains("private"), "credentials not persisted")
	var bad := ConfigFile.new()
	bad.set_value("settings", "camera_zoom", 9.0)
	bad.set_value("settings", "hidden_residents", {"chiikawa": "yes"})
	bad.set_value("settings", "audio_enabled", "no")
	bad.set_value("settings", "automatic_observation", "no")
	bad.set_value("settings", "audio_volume", -1.0)
	bad.set_value("settings", "connection_status_visible", 5)
	bad.set_value("settings", "weather_mode", "unsupported")
	bad.save(path)
	check(Settings.load_settings(path) == Settings.defaults(), "invalid values default")
	check(Settings.save_settings(values, path) == OK and not FileAccess.file_exists(path + ".tmp"), "atomic replacement")
	check(Settings.reset_settings(path) == OK and Settings.load_settings(path) == Settings.defaults(), "reset")
	check(FileAccess.get_file_as_string(game_path) == '{"resources":42,"album":3}', "game save unaffected")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(game_path)
	DirAccess.remove_absolute(directory)
	print("IDLE SETTINGS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
