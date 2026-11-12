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
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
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
	village.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save_path + suffix)
	print("IDLE UI CONTROLS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
