extends RefCounted

# Separate from game saves. Session IDs and connection credentials are never persisted.
const DEFAULT_PATH := "user://idle_settings.cfg"


static func defaults() -> Dictionary:
	return {"camera_zoom": 1.0, "hidden_residents": {}, "audio_enabled": true,
		"audio_volume": 1.0, "connection_status_visible": true, "automatic_observation": true, "resident_qwen": true, "weather_mode": "auto"}


static func _validated(values: Dictionary) -> Dictionary:
	var result := defaults()
	var zoom: Variant = values.get("camera_zoom")
	if typeof(zoom) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(zoom)) and float(zoom) >= 1.0 and float(zoom) <= 3.0:
		result.camera_zoom = float(zoom)
	var hidden: Variant = values.get("hidden_residents")
	if hidden is Dictionary:
		var valid := true
		for key in hidden:
			if not key is String or key.is_empty() or typeof(hidden[key]) != TYPE_BOOL:
				valid = false
				break
		if valid:
			result.hidden_residents = hidden.duplicate(true)
	for key in ["audio_enabled", "connection_status_visible", "automatic_observation", "resident_qwen"]:
		if typeof(values.get(key)) == TYPE_BOOL:
			result[key] = values[key]
	if values.get("weather_mode") in ["auto", "clear", "rain"]:
		result.weather_mode = values.weather_mode
	var volume: Variant = values.get("audio_volume")
	if typeof(volume) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(volume)) and float(volume) >= 0.0 and float(volume) <= 1.0:
		result.audio_volume = float(volume)
	return result


static func load_settings(path: String = DEFAULT_PATH) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return defaults()
	var values := {}
	for key in defaults():
		if config.has_section_key("settings", key):
			values[key] = config.get_value("settings", key)
	return _validated(values)


static func save_settings(values: Dictionary, path: String = DEFAULT_PATH) -> Error:
	var config := ConfigFile.new()
	var safe := _validated(values)
	for key in safe:
		config.set_value("settings", key, safe[key])
	var temporary := path + ".tmp"
	var error := config.save(temporary)
	if error != OK:
		return error
	error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path))
	if error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
	return error


static func reset_settings(path: String = DEFAULT_PATH) -> Error:
	return save_settings(defaults(), path)
