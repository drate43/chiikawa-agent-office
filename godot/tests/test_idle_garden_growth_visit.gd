extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE GARDEN GROWTH VISIT FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-garden-growth-%d.json" % OS.get_process_id()
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"materials": 0, "placed_props": {},
		"discovered_scenes": {"shared_shade": 1}, "restoration_stage": 3,
		"garden": {"variant": "flower", "elapsed_game_seconds": 239.0,
			"observed_scene": false, "cycle": 1, "noticed_stage": 0},
		"saved_at": int(Time.get_unix_time_from_system()) + 3600}))
	file.close()
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var sprout_actor := -1
	for step in range(250):
		village.tick_game(1.0)
		if int(village.garden_state.noticed_stage) == 1:
			sprout_actor = _acting_resident(village)
			break
	_check(sprout_actor == 0, "first resident notices the new sprout at the bush")
	_check(village.resident_nodes[0].cue_label.text == "앗…!", "Chiikawa notices the sprout with a short exclamation")
	village._save_game()
	village.queue_free()
	await process_frame
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	saved.saved_at = int(Time.get_unix_time_from_system()) + 3600
	file = FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()

	var returned := SCENE.instantiate()
	returned.save_path = save_path
	returned.live_bridge_enabled = false
	root.add_child(returned)
	returned.set_process(false)
	_check(int(returned.garden_state.noticed_stage) == 1, "noticed stage survives a restart")
	for step in range(45):
		returned.tick_game(1.0)
	_check(int(returned.garden_state.noticed_stage) == 1, "restart does not replay the sprout visit")
	returned.garden_state.elapsed_game_seconds = 599.0
	var leaves_actor := -1
	for step in range(250):
		returned.tick_game(1.0)
		if int(returned.garden_state.noticed_stage) == 2:
			leaves_actor = _acting_resident(returned)
			break
	_check(leaves_actor == 1, "second resident notices the new leaves at the bush")
	_check(returned.resident_nodes[1].cue_label.text == "잎이 자랐어", "leaf reaction differs overhead")
	_check(not returned.discovered_scenes.has("garden_flower"),
		"growth reactions do not discover the mature flower scene")
	returned.garden_state.elapsed_game_seconds = 900.0
	returned.garden_state.observed_scene = true
	returned.materials = 4
	_check(returned.plant_garden("berry") and int(returned.garden_state.cycle) == 2,
		"replanting creates a second visit cycle")
	returned.queue_free()
	await process_frame
	var second_save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	second_save.garden.elapsed_game_seconds = 239.0
	second_save.saved_at = int(Time.get_unix_time_from_system()) + 3600
	file = FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(second_save))
	file.close()
	var second := SCENE.instantiate()
	second.save_path = save_path
	second.live_bridge_enabled = false
	root.add_child(second)
	second.set_process(false)
	var second_sprout_actor := -1
	for step in range(250):
		second.tick_game(1.0)
		if int(second.garden_state.noticed_stage) == 1:
			second_sprout_actor = _acting_resident(second)
			break
	_check(second_sprout_actor == 1, "the second cycle gives the sprout visit to the other resident")
	_check(second.resident_nodes[1].cue_label.text == "새싹이 올라왔네", "the original sprout cue is reused")
	second.tick_game(40.0)
	second.garden_state.elapsed_game_seconds = 599.0
	var second_leaves_actor := -1
	for step in range(250):
		second.tick_game(1.0)
		if int(second.garden_state.noticed_stage) == 2:
			second_leaves_actor = _acting_resident(second)
			break
	_check(second_leaves_actor == 2, "the second cycle gives the leaf visit to the third resident")
	second.tick_game(40.0)
	var second_visits := 0
	for entry: Dictionary in second.activity_log:
		if entry.action == "garden_tend":
			second_visits += 1
	_check(second_visits == 2 and not second.discovered_scenes.has("garden_berry"),
		"each growth stage is visited once without inventing a mature scene")
	second.queue_free()
	await process_frame

	file = FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"materials": 0, "placed_props": {},
		"discovered_scenes": {"shared_shade": 1}, "restoration_stage": 3,
		"garden": {"variant": "flower", "elapsed_game_seconds": 239.0,
			"observed_scene": false, "cycle": 1, "noticed_stage": 0},
		"saved_at": int(Time.get_unix_time_from_system()) + 3600}))
	file.close()
	var busy := SCENE.instantiate()
	busy.save_path = save_path
	busy.live_bridge_enabled = false
	root.add_child(busy)
	busy.set_process(false)
	busy.live_sessions.on_connection(true)
	busy.live_sessions.on_snapshot([])
	busy.live_sessions.on_session({"key": "codex:growth-fixture", "provider": "codex",
		"sessionId": "growth-fixture", "eventSequence": 1, "lastEvent": "turn_started",
		"lifecycle": "running", "currentActivity": "coding", "connected": true,
		"taskProgress": {"startedAt": 1}})
	for step in range(4):
		busy.tick_game(0.25)
	print("GROWTH DEBUG: ", busy.live_sessions.snapshot().slots, " / ", busy.resident_states[0].action,
		" ", busy.resident_states[0].phase, " / noticed=", busy.garden_state.noticed_stage)
	_check(int(busy.garden_state.noticed_stage) == 0 and busy.resident_states[0].action == "live",
		"a new real turn takes priority over the sprout visit at its safe boundary")
	busy.queue_free()
	await process_frame

	file = FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"materials": 0, "placed_props": {},
		"discovered_scenes": {"shared_shade": 1}, "restoration_stage": 3,
		"garden": {"variant": "flower", "elapsed_game_seconds": 239.0,
			"observed_scene": false, "cycle": 1, "noticed_stage": 0},
		"saved_at": int(Time.get_unix_time_from_system()) - 500}))
	file.close()
	var offline := SCENE.instantiate()
	offline.save_path = save_path
	offline.live_bridge_enabled = false
	root.add_child(offline)
	offline.set_process(false)
	_check(int(offline.garden_state.noticed_stage) == 2,
		"offline stage changes do not queue old resident visits")
	offline.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE GARDEN GROWTH VISIT: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)


func _acting_resident(village: Node) -> int:
	for index in range(village.resident_states.size()):
		if village.resident_states[index].action == "garden_tend" and village.resident_states[index].phase == "act":
			return index
	return -1
