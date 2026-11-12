extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE ACTION CLIP SCOPE FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-action-clips-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var expected := {
		"cushion": "context_sleeping", "work": "grass_pull", "live_work": "codex_idle",
		"shade": "shade_seat_local", "garden_tend": "garden_look_local",
		"look": "garden_look_local", "tidy": "gathering", "garden_flower": "surprised",
		"garden_receive": "receive_reward", "eat": "eating",
		"live_coding": "grass_pull", "live_researching": "gathering",
		"live_planning": "studying", "live_reviewing": "sticker_work",
		"live_testing": "qualification_exam", "live_debugging": "hunting",
			"live_waiting": "waiting", "live_failed": "codex_disappointed",
			"live_interrupted": "codex_surprised"
	}
	for index in range(village.resident_nodes.size()):
		var actor: Node2D = village.resident_nodes[index]
		var available_ids: Array = village.content.action_clip_ids + village.content.residents[index].get("action_clip_ids", [])
		_check(actor.clips.animation_ids.size() == available_ids.size(),
			"%s loads its available village clips" % actor.character_id)
		for clip_id in actor.clips.animation_ids:
			_check(available_ids.has(clip_id), "%s has no out-of-scope %s clip" % [actor.character_id, clip_id])
		for action in expected:
			actor.play_action(action, Vector2.RIGHT)
			var expected_clip: String = expected[action]
			if actor.character_id == "usagi" and action == "shade":
				expected_clip = "resting"
			elif actor.character_id == "usagi" and action in ["garden_tend", "look"]:
				expected_clip = "gathering"
			var expected_direction := "E" if action == "live_debugging" else "S"
			_check(actor.sprite.animation == "clip_%s_%s" % [expected_clip, expected_direction],
				"%s %s retains its clip and east-to-front fallback" % [actor.character_id, action])
		actor.play_action("walk", Vector2.RIGHT)
		_check(actor.sprite.animation == "walk_E", "%s keeps directional walking" % actor.character_id)
		actor.play_action("rest", Vector2.DOWN)
		_check(actor.sprite.animation == "idle_S", "%s keeps base idle fallback" % actor.character_id)
		for live_clip in ["hunting", "studying", "qualification_exam", "sticker_work", "waiting",
				"codex_disappointed", "codex_surprised"]:
			_check(actor.clips.animation_ids.has(live_clip),
				"%s loads live activity %s" % [actor.character_id, live_clip])
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE ACTION CLIP SCOPE: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
