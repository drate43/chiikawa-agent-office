extends SceneTree

# The new village must produce a complete game loop without a live AI session.
const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE GAME LOOP FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-village-loop-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	_check(village.resident_nodes.size() == 3, "the village has three independently active residents")
	if village.resident_nodes.size() == 3:
		_check(village.resident_nodes[0].position.distance_to(village.resident_nodes[1].position) >= 110.0,
			"residents start apart instead of overlapping at home")
		_check(village.resident_nodes[2].character_id == "usagi" and village.resident_nodes[2].sprite.sprite_frames != null,
			"the third resident uses V1 walk art")
		var usagi_frames: SpriteFrames = village.resident_nodes[2].sprite.sprite_frames
		_check(usagi_frames.get_frame_count("walk_E") == 8 and usagi_frames.get_frame_count("walk_W") == 8
			and usagi_frames.get_frame_count("walk_N") > 1 and usagi_frames.get_frame_count("walk_S") > 1,
			"the third resident has animated side and vertical walks")
		var actor = village.resident_nodes[0]
		actor.play_action("rest", Vector2.DOWN)
		var plain_rest: String = actor.sprite.animation
		actor.play_action("cushion", Vector2.DOWN)
		_check(actor.sprite.animation != plain_rest, "a placed cushion changes the visible body animation")
	var initial: Dictionary = village.game_snapshot()
	_check(initial.materials == 0 and initial.placed_props.is_empty(), "a new village begins without resources or placed props")
	_check(not village.place_prop("unknown_prop"), "an unknown prop cannot be placed")
	_check(village.game_snapshot().materials == 0, "invalid placement does not spend resources")

	village.tick_game(300.0)
	var earned: Dictionary = village.game_snapshot()
	_check(earned.materials >= 2, "a five-minute session earns enough material for the first choice without AI events")
	_check(not earned.activity_log.is_empty(), "residents complete visible activities while the game runs")
	_check(earned.discovered_scenes.has("friends_greet"), "the residents complete a mutual encounter during natural play")
	var materials_before: int = earned.materials
	_check(village.place_prop("cushion"), "earned materials place a cushion")
	var placed: Dictionary = village.game_snapshot()
	_check(placed.materials == materials_before - 2, "cushion spends its two material cost")
	_check(placed.placed_props.has("cushion"), "placement changes the village")

	village.tick_game(600.0)
	var changed: Dictionary = village.game_snapshot()
	var used_cushion := false
	for entry in changed.activity_log:
		if entry.get("prop_id", "") == "cushion":
			used_cushion = true
			break
	_check(used_cushion, "a placed cushion causes a new resident activity")
	_check(FileAccess.file_exists(save_path), "the changed village is saved")
	village.queue_free()
	await process_frame

	var restored := SCENE.instantiate()
	restored.save_path = save_path
	root.add_child(restored)
	restored.set_process(false)
	var loaded: Dictionary = restored.game_snapshot()
	_check(loaded.placed_props.has("cushion"), "the placed prop survives a restart")
	_check(loaded.materials >= 0, "loaded materials remain valid")
	restored.queue_free()
	DirAccess.remove_absolute(save_path)
	print("IDLE GAME LOOP: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
