extends SceneTree

# The new village must produce a complete game loop without a live AI session.
const SCENE := preload("res://scenes/idle_village.tscn")
const USAGI_WALK := preload("res://assets/candidates/usagi_walk_runtime/walk.res")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE GAME LOOP FAIL: " + message)


func _run() -> void:
	# Keep the outdoor encounter independent of the host's rain schedule.
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var save_path := "/private/tmp/idle-village-loop-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	var usagi: Node2D
	_check(village.resident_nodes.size() == 8, "the village starts with all eight residents")
	if village.resident_nodes.size() == 8:
		_check(village.resident_nodes[0].position.distance_to(village.resident_nodes[1].position) >= 110.0,
			"residents start apart instead of overlapping at home")
		var third: Node2D = village.resident_nodes[2]
		if third.character_id == "usagi" and third.sprite.sprite_frames != null:
			usagi = third
		_check(usagi != null, "the third resident starts with Usagi's walk art")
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
	# Force the walk directions after the natural-play checks have finished.
	if usagi != null:
		_check_usagi_walk(usagi)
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


func _check_usagi_walk(usagi: Node2D) -> void:
	var frames: SpriteFrames = usagi.sprite.sprite_frames
	var headings := {
		"E": Vector2.RIGHT, "W": Vector2.LEFT, "N": Vector2.UP, "S": Vector2.DOWN,
		"SE": Vector2(1, 1), "SW": Vector2(-1, 1),
	}
	for direction: String in headings:
		var animation := StringName("walk_" + direction)
		# The eight-frame pet rows belong to the front diagonals. The cardinal
		# views use the existing four-frame resource, including the true profiles.
		var front_diagonal := direction in ["SE", "SW"]
		var expected_count := 8 if front_diagonal else 4
		if not frames.has_animation(animation):
			_check(false, "Usagi is missing %s" % animation)
			continue
		var count := frames.get_frame_count(animation)
		_check(count == expected_count and frames.get_animation_loop(animation),
			"Usagi %s loops its %d frames (found %d)" % [animation, expected_count, count])
		if count != expected_count:
			continue
		usagi.play_action("walk", headings[direction])
		_check(usagi.sprite.animation == animation and usagi.sprite.is_playing(),
			"Usagi plays %s in the village" % animation)
		var first := frames.get_frame_texture(animation, 0).get_image().get_data()
		var has_motion := false
		for index in count:
			var pixels := frames.get_frame_texture(animation, index).get_image().get_data()
			has_motion = has_motion or pixels != first
			if not front_diagonal:
				var expected := USAGI_WALK.get_frame_texture(animation, index).get_image().get_data()
				_check(pixels == expected, "Usagi %s frame %d uses the registered walk art" % [animation, index])
		_check(has_motion, "Usagi %s shows distinct walking poses" % animation)
