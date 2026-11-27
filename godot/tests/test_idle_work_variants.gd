extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE WORK VARIANTS FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-work-variants-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	for index in range(1, village.resident_states.size()):
		var idle_state: Dictionary = village.resident_states[index]
		idle_state.phase = "recover"
		idle_state.remaining = 1000.0
		village.resident_states[index] = idle_state
	var actor: Node2D = village.resident_nodes[0]
	var state: Dictionary = village.resident_states[0]
	state.action = "work"
	state.phase = "act"
	state.remaining = float(village.content.activities.work.duration)
	state.goal_id = int(village.content.activities.work.approaches[0])
	village.resident_states[0] = state
	actor.play_action("work", Vector2.DOWN)
	village.tick_game(2.25)
	_check(actor.sprite.animation == "clip_chiikawa_unique_01_S", "first work visit shows its unique contact motion")
	village.tick_game(2.25)
	_check(actor.sprite.animation == "clip_grass_pull_S", "work returns to the ordinary clip")
	var before: int = village.materials
	village.tick_game(22.0)
	_check(village.materials == before + 1 and int(village.resident_states[0].work_visits) == 1,
		"visual variants do not change the single work reward")
	state = village.resident_states[0]
	state.action = "work"
	state.phase = "act"
	state.remaining = float(village.content.activities.work.duration)
	state.work_variant_started = false
	state.work_variant_finished = false
	village.resident_states[0] = state
	actor.play_action("work", Vector2.DOWN)
	village.tick_game(2.25)
	_check(actor.sprite.animation == "clip_grass_pull_hard_S", "second work visit shows the hard pull motion")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE WORK VARIANTS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
