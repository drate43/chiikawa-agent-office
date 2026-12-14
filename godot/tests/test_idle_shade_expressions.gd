extends "res://tests/test_idle_armor_requests_world.gd"


func _run() -> void:
	var village := _spawn()
	village.restoration_stage = village.content.restoration.stage_costs.size()
	var seats: Array = village.content.activities.shared_shade.approaches
	var pair := []
	for id in ["shisa", "kurimanju"]:
		var index: int = village.resident_states.find_custom(func(state): return state.id == id)
		var state: Dictionary = village.resident_states[index]
		state.action = "shared_shade"
		state.goal_id = int(seats[pair.size()])
		state.position = village.path_graph.get_point_position(state.goal_id)
		village.resident_nodes[index].position = state.position
		pair.append(index)
	village.pair_session = {"indices": pair, "action": "shared_shade", "phase": "travel"}
	village._start_pair(pair[0], pair[1])
	for i in pair.size():
		var actor: Node2D = village.resident_nodes[pair[i]]
		var expected := "idle_E" if i == 0 else "idle_W"
		_check(actor.current_action == "shade" and actor.sprite.animation == expected,
			"%s looks at the other seat instead of holding %s" % [actor.character_id, actor.sprite.animation])
		var companion: Node2D = village.resident_nodes[pair[1 - i]]
		actor.play_action("friend", companion.position - actor.position)
		_check(actor.sprite.animation == expected, "%s gives a quiet greeting instead of %s" % [actor.character_id, actor.sprite.animation])
		actor.play_action("live_test_passed", Vector2.DOWN)
		_check(actor.sprite.animation == "clip_%s_v1_signature_reaction_S" % actor.character_id,
			"%s still reacts to an explicit test result" % actor.character_id)
	for actor: Node2D in village.resident_nodes:
		var seated: bool = actor.character_id in ["chiikawa", "hachiware", "usagi"]
		actor.play_action("shade", Vector2.LEFT)
		var pose := "clip_shade_seat_local_S" if seated else "idle_W"
		_check(actor.sprite.animation == pose, "%s uses the matching shelter pose" % actor.character_id)
		actor.play_action("sleep", Vector2.DOWN)
		_check(actor.sprite.animation == actor.sleep_animation(), "%s still sleeps on cue" % actor.character_id)
	_dispose(village)
	print("SHADE EXPRESSIONS: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
