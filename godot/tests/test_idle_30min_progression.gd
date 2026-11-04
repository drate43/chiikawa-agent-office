extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE 30MIN PROGRESSION FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-30min-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	var completed_at := -1
	var props := ["cushion", "snack_basket", "tidy_basket"]
	for game_time in range(5, 1805, 5):
		village.tick_game(5.0)
		for prop_id in props:
			if not village.game_snapshot().placed_props.has(prop_id):
				village.place_prop(prop_id)
		if village.game_snapshot().restoration_unlocked:
			village.restore_shared_shade()
		if completed_at < 0 and int(village.game_snapshot().restoration_stage) == 3:
			completed_at = game_time
	var result: Dictionary = village.game_snapshot()
	_check(result.placed_props.size() == 3, "natural work pays for all three player choices")
	_check(completed_at >= 0, "the shared shade can be completed during a 30-minute session")
	_check(result.discovered_scenes.has("shared_shade"), "the finished shade causes a watched two-resident scene")
	_check(result.activity_log.size() >= 20, "residents remain active throughout the session")
	var pair_metrics: Dictionary = result.pair_metrics
	_check(int(pair_metrics.completed) >= 2, "residents complete shared scenes during the session")
	_check(int(pair_metrics.wait_over_20_seconds) == 0 and float(pair_metrics.max_arrival_wait_seconds) <= 3.0,
		"shared scenes do not leave a resident waiting at the destination")
	print("IDLE 30MIN PROGRESSION: %s, shade_at=%d, activities=%d" % [
		"PASS" if failures == 0 else "%d FAIL" % failures, completed_at, result.activity_log.size()])
	village.queue_free()
	DirAccess.remove_absolute(save_path)
	quit(0 if failures == 0 else 1)
