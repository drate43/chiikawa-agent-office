extends "res://tests/test_idle_offline_return.gd"


func _run() -> void:
	var village := SCENE.instantiate()
	village.save_path = "/private/tmp/idle-return-choice-%d.json" % OS.get_process_id()
	village.settings_path = village.save_path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.materials = 0
	_check(village._next_return_choice().is_empty(), "no unavailable purchase suggested")
	village.recovered_props.cushion = true
	_check("무료" in village._next_return_choice(), "owned furniture can be put back without materials")
	village.recovered_props.clear()
	village.materials = 30
	_check("간식 바구니" in village._next_return_choice(), "suggest the first home furnishing")
	for id in village.content.restoration.required_props:
		village.placed_props[id] = true
	for id in village.content.restoration.required_scenes:
		village.discovered_scenes[id] = 1
	_check("그늘막" in village._next_return_choice(), "unlocked restoration precedes optional storage")
	village.restoration_stage = village.content.restoration.stage_costs.size()
	village.discovered_scenes.shared_shade = 1
	_check("심기" in village._next_return_choice(), "next step after shade is planting")
	village.garden_state.variant = "flower"
	village.garden_state.elapsed_game_seconds = village.content.garden.stage_seconds.back()
	village.garden_state.observed_scene = true
	var before: Dictionary = village.game_snapshot()
	_check("공동 식탁" in village._next_return_choice(), "share the harvest before suggesting another purchase")
	_check(before == village.game_snapshot(), "hints do not spend or grant progress")
	village.save_read_only = true
	_check(village._next_return_choice().is_empty(), "read-only saves offer no actions")
	village.queue_free()
	await process_frame
	if failures == 0:
		print("IDLE RETURN NEXT CHOICE PASS")
	quit(1 if failures else 0)
