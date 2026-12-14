extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const FIVE_MINUTES := 300.0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE PAIR REVISIT FAIL: " + message)


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var save_path := "/private/tmp/idle-pair-revisit-%d.json" % OS.get_process_id()
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"materials": 12,
		"placed_props": {"cushion": true, "snack_basket": true, "tidy_basket": true},
		"discovered_scenes": {"shared_shade": 1, "cushion_nap": 1, "snack_share": 1},
		"garden": {"variant": "berry", "elapsed_game_seconds": 0.0, "observed_scene": false,
			"cycle": 3, "meal_prepared": false, "meal_served": false, "noticed_stage": 0},
		"restoration_stage": 3, "saved_at": int(Time.get_unix_time_from_system())}))
	file.close()
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.settings_path = save_path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.observing_enabled = true
	village.window_lifecycle.focused = true
	# The bounded diary can evict early greetings before the 20-minute visit ends.
	var paired_entries := {}
	for _period in range(4):
		village.tick_game(FIVE_MINUTES)
		for entry: Dictionary in village.journal.snapshot().entries:
			if village.content.activities.get(entry.action, {}).get("paired", false):
				paired_entries[entry.event_id] = entry
	var visits := []
	for entry: Dictionary in paired_entries.values():
		var cast: Array = entry.resident_ids
		_check(cast.size() == 2 and village.relationships.can_invite(cast[0], cast[1], entry.action),
			"natural invitation respects the activity and pair " + str(entry))
		if entry.action == "friend":
			visits.append(cast)
	_check(not visits.is_empty(), "a natural visit reaches the diary")
	print("Natural visits: ", visits)
	var scene_actions := {"snack_share": "snack_basket", "tidy_help": "tidy_basket",
		"shared_shade": "shared_shade"}
	var completed := {}
	var first_friend := INF
	var expected_cooldowns := {}
	for entry: Dictionary in village.activity_log:
		if entry.scene_id == "friends_greet":
			first_friend = minf(first_friend, float(entry.time))
		if scene_actions.has(String(entry.scene_id)):
			var action: String = scene_actions[String(entry.scene_id)]
			if not completed.has(action):
				completed[action] = []
			completed[action].append(float(entry.time))
	_check(first_friend <= FIVE_MINUTES, "the first friendship scene still appears within five minutes")
	print("first friends_greet at ", first_friend, " game seconds")
	for action in scene_actions.values():
		var times: Array = completed.get(action, [])
		_check(not times.is_empty(), "%s still appears during the 20-minute village visit" % action)
		var minimum: float = float(village.content.settings.pair_revisit_seconds[action])
		if not times.is_empty():
			var expected := maxf(0.0, minimum - (village.game_seconds - float(times.back())))
			expected_cooldowns[action] = expected
			_check(absf(float(village.pair_cooldowns.get(action, 0.0)) - expected) <= 0.25,
				"%s remaining interval follows its latest natural completion" % action)
		for index in range(1, times.size()):
			_check(float(times[index]) - float(times[index - 1]) >= minimum - 0.25,
				"%s does not repeat before its revisit interval" % action)
	_check(completed.get("snack_basket", []).size() <= 3,
		"snack sharing appears at most three times instead of five")
	var saved_action := ""
	var saved_cooldown := 0.0
	for action: String in village.pair_cooldowns:
		if float(village.pair_cooldowns[action]) > saved_cooldown:
			saved_action = action
			saved_cooldown = float(village.pair_cooldowns[action])
	_check(saved_cooldown > 0.0, "a naturally completed pair scene has a remaining interval")
	var companions := {}
	for state: Dictionary in village.resident_states:
		if not String(state.get("last_companion", "")).is_empty():
			companions[state.id] = state.last_companion
	_check(companions.size() >= 2, "natural completions record the participants' recent companions")
	village._save_game()
	village.queue_free()
	await process_frame
	var returned := SCENE.instantiate()
	returned.save_path = save_path
	returned.settings_path = save_path + ".cfg"
	returned.live_bridge_enabled = false
	root.add_child(returned)
	returned.set_process(false)
	_check(float(returned.pair_cooldowns.get(saved_action, 0.0)) > 0.0,
		"a restart retains the remaining pair revisit interval")
	var stored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	var offline_seconds := maxi(0, int(Time.get_unix_time_from_system()) - int(stored.saved_at))
	for action: String in expected_cooldowns:
		var expected := maxf(0.0, float(expected_cooldowns[action]) - offline_seconds)
		_check(absf(float(returned.pair_cooldowns.get(action, 0.0)) - expected) <= 1.0,
			"%s restores its own remaining interval" % action)
	for state: Dictionary in returned.resident_states:
		if companions.has(state.id):
			_check(state.get("last_companion") == companions[state.id], "recent companion survives restart for " + String(state.id))
	returned._request_pair(0, saved_action)
	_check(returned.pair_session.is_empty(), "a saved interval prevents an immediate duplicate invitation")
	returned.queue_free()
	await process_frame
	var offline_save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	offline_save.saved_at = int(Time.get_unix_time_from_system()) - 500
	offline_save.pair_cooldowns = {"snack_basket": 420.0, "shared_shade": 600.0}
	file = FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(offline_save))
	file.close()
	var offline := SCENE.instantiate()
	offline.save_path = save_path
	offline.settings_path = save_path + ".cfg"
	offline.live_bridge_enabled = false
	root.add_child(offline)
	offline.set_process(false)
	_check(not offline.pair_cooldowns.has("snack_basket")
		and float(offline.pair_cooldowns.get("shared_shade", 0.0)) <= 100.0,
		"offline time clears expired pair waits and reduces a longer one")
	offline.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE PAIR REVISIT: %s, counts=%s" % ["PASS" if failures == 0 else "%d FAIL" % failures,
		JSON.stringify(completed)])
	quit(0 if failures == 0 else 1)
