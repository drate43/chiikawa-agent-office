extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE UI CONTROLS FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-ui-controls-%d.json" % OS.get_process_id()
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save_path + suffix)
	var original_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "")
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	village.settings_path = save_path + ".cfg"
	root.add_child(village)
	village.set_process(false)
	_check(village.environment_label.is_visible_in_tree() and not village.environment_label.text.is_empty(),
		"current weather and day phase are shown")
	_check(village.map_mode == "full" and village.camera_controller.bounds == village.map_bounds
		and village.camera_controller.camera.global_position.x < village.map_bounds.get_center().x,
		"a fresh village opens the full graph with its camera on the town centre")
	var rest_stop: Vector2 = village.path_graph.get_point_position(int(village.content.activities.southeast_rest.approaches[0]))
	var river_stop: Vector2 = village.path_graph.get_point_position(int(village.content.activities.river_lookout.approaches[0]))
	_check(village._world_zone(rest_stop, "southeast_rest") == "outer_living"
		and village._world_zone(river_stop, "river_lookout") == "riverside",
		"new outdoor destinations retain neighboring event eligibility")
	village._toggle_settings()
	village.settings_weather.select(2)
	village.settings_weather.item_selected.emit(2)
	_check(village._environment_state().raining and village.rain_layer.raining
		and village.village_header.weather.texture == village.VillageUI.icon("rain"),
		"weather setting changes the environment and the rain layer")
	village.settings_weather.select(1)
	village.settings_weather.item_selected.emit(1)
	_check(not village._environment_state().raining and not village.rain_layer.raining,
		"clear weather ends the same rain spell")
	village.settings_zoom.value = 1.5
	_check(village.settings_panel.is_visible_in_tree() and is_equal_approx(float(village.settings.camera_zoom), 1.5),
		"settings control applies the camera zoom")
	_check(village.zoom_value.text == "150%", "the zoom readout follows the camera slider")
	village.settings_volume.value = 0.45
	_check(village.volume_value.text == "45%", "the volume readout follows the audio slider")
	village.roster_button.pressed.emit()
	_check(village.roster_panel.visible and not village.settings_panel.visible,
		"the resident list replaces settings")
	village.roster_panel.hide()
	village.set_observation_mode(true)
	_check(not village.village_header.stats.visible and village.village_header.weather_plate.visible,
		"observation keeps the weather without empty counters")
	village.set_observation_mode(false)
	_check(village.village_header.stats.visible and not village.village_header.weather_plate.visible,
		"leaving observation restores the counters")
	village.materials = 40
	village._refresh_ui()
	for prop_id in ["cushion", "snack_basket", "tidy_basket"]:
		_check(not village.prop_buttons[prop_id].disabled, "%s is available with enough materials" % prop_id)
		village.prop_buttons[prop_id].pressed.emit()
		_check(village.placed_props.has(prop_id), "%s button places its own prop" % prop_id)
	village.discovered_scenes = {"cushion_nap": 1, "snack_share": 1}
	village._refresh_ui()
	_check(not village.restoration_button.disabled, "the restoration button unlocks after its scenes")
	village.restoration_button.pressed.emit()
	_check(village.restoration_stage == 1, "the restoration button spends materials and advances a stage")
	village.restoration_stage = 3
	village.discovered_scenes["shared_shade"] = 1
	village._refresh_ui()
	_check(not village.garden_buttons["flower"].disabled, "the unlocked flower button is available")
	village.garden_buttons["flower"].pressed.emit()
	_check(village.garden_state.variant == "flower", "the flower button plants flowers")
	village.garden_state.observed_scene = true
	village.garden_state.elapsed_game_seconds = 900.0
	village._refresh_ui()
	_check(not village.shared_meal_button.disabled, "the meal button unlocks after garden observation")
	village.shared_meal_button.pressed.emit()
	_check(village.garden_state.meal_prepared, "the meal button prepares the shared table")
	village.garden_state.meal_prepared = false
	village.garden_state.meal_served = true
	village._refresh_ui()
	village.garden_buttons["berry"].pressed.emit()
	_check(village.garden_state.variant == "berry", "the berry button plants berries")
	var before_reset: Dictionary = village.game_snapshot()
	village._reset_view_settings()
	_check(is_equal_approx(float(village.settings.camera_zoom), 1.0)
		and village.materials == before_reset.materials and village.placed_props == before_reset.placed_props,
		"view settings reset leaves progress unchanged")
	OS.set_environment("CHIIKAWA_WEATHER", original_weather)
	DirAccess.remove_absolute(village.settings_path)
	village.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save_path + suffix)
	print("IDLE UI CONTROLS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
