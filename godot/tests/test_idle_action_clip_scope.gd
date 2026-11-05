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
		"garden_receive": "receive_reward", "eat": "eating"
	}
	for actor in village.resident_nodes:
		_check(actor.clips.animation_ids.size() == village.content.action_clip_ids.size(),
			"%s loads exactly the village clip list" % actor.character_id)
		for action in expected:
			actor.play_action(action, Vector2.RIGHT)
			_check(actor.sprite.animation == "clip_%s_S" % expected[action],
				"%s %s retains its clip and east-to-front fallback" % [actor.character_id, action])
		actor.play_action("walk", Vector2.RIGHT)
		_check(actor.sprite.animation == "walk_E", "%s keeps directional walking" % actor.character_id)
		actor.play_action("rest", Vector2.DOWN)
		_check(actor.sprite.animation == "idle_S", "%s keeps base idle fallback" % actor.character_id)
		for unused in ["hunting", "studying", "qualification_exam", "sticker_work"]:
			_check(not actor.clips.animation_ids.has(unused),
				"%s does not load unused %s" % [actor.character_id, unused])
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE ACTION CLIP SCOPE: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
