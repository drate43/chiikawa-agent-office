extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE SUMMARY LIFETIME FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-summary-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	var appeared := false
	for second in range(300):
		village.tick_game(1.0)
		if village.last_visit_report.contains("새 장면 ·"):
			appeared = true
			break
	_check(appeared, "a watched new scene shows a short notice")
	var named_scene := false
	for scene_id in village.discovered_scenes:
		if village.last_visit_report.contains(String(village.content.scenes[scene_id].title)):
			named_scene = true
	_check(named_scene, "first discovery names the matching album scene")
	_check(village.summary_label.visible and not village.summary_label.text.is_empty(),
		"new-scene notice is visible when discovered")
	village.observing_enabled = false
	village.tick_game(6.25)
	_check(not village.summary_label.visible or village.summary_label.text.is_empty(),
		"new-scene notice disappears after six seconds")
	village.tick_game(1.0)
	_check(not village.summary_label.visible or village.summary_label.text.is_empty(),
		"an expired notice does not reappear without a new discovery")
	var all_seen := {}
	for scene_id in village.content.scenes:
		all_seen[scene_id] = 1
	village.queue_free()
	await process_frame
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"materials": 0, "discovered_scenes": all_seen,
		"saved_at": int(Time.get_unix_time_from_system())}))
	file.close()
	var repeat_village := SCENE.instantiate()
	repeat_village.save_path = save_path
	root.add_child(repeat_village)
	repeat_village.set_process(false)
	var initial_materials: int = repeat_village.materials
	var repeated := false
	for second in range(300):
		repeat_village.tick_game(1.0)
		for scene_id in all_seen:
			if int(repeat_village.discovered_scenes.get(scene_id, 0)) > 1:
				repeated = true
				break
		if repeated:
			break
	_check(repeated, "an already discovered scene is revisited")
	_check(not repeat_village.last_visit_report.contains("새 장면 ·"),
		"revisiting an album scene does not announce a new discovery")
	_check(repeat_village.discovered_scenes.size() == all_seen.size(),
		"title notice does not add an album entry")
	var action_rewards := 0
	for entry in repeat_village.activity_log:
		if repeat_village.content.activities.has(entry.action):
			action_rewards += int(repeat_village.content.activities[entry.action].get("material_reward", 0))
	_check(repeat_village.materials == initial_materials + action_rewards,
		"title notice does not change virtual rewards")
	repeat_village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE SUMMARY LIFETIME: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
