extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE THREE RESIDENT PAIR SLOTS FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-pair-slots-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.pair_session = {"action": "shared_shade", "indices": [0, 2]}
	village._begin_pair_travel()
	_check(not village.pair_session.is_empty() and village.resident_states[0].goal_id != village.resident_states[2].goal_id,
		"first and third residents use different paired activity approaches")
	village.pair_session = {"action": "shared_meal", "indices": [1, 2]}
	village._begin_pair_gather()
	var garden_x: float = float(village.content.garden.point[0])
	_check(not village.pair_session.is_empty() and float(village.resident_states[1].goal.x) < garden_x \
		and float(village.resident_states[2].goal.x) > garden_x,
		"second and third residents gather on opposite sides of the garden")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE THREE RESIDENT PAIR SLOTS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
