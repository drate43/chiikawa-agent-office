extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE WAKE FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-wake-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var state: Dictionary = village.resident_states[0]
	state.action = "cushion"
	state.phase = "act"
	state.remaining = 0.1
	state.goal_id = int(village.content.activities.cushion.approaches[0])
	village.resident_states[0] = state
	village.resident_nodes[0].play_action("cushion", Vector2.DOWN)
	var materials_before: int = village.materials
	village.tick_game(0.25)
	_check(village.resident_states[0].phase == "wake", "nap transitions into a visible wake phase")
	_check(village.resident_nodes[0].sprite.animation == "clip_waking_up_S",
		"wake uses the existing V1 clip")
	_check(village.materials == materials_before, "waking gives no material")
	village.tick_game(2.25)
	_check(village.resident_states[0].phase != "wake", "wake ends before the next life activity")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE WAKE: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
