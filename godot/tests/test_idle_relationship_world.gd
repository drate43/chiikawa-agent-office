extends "res://tests/test_idle_armor_requests_world.gd"

const ENCOUNTERS := preload("res://data/idle_game/pair_encounters.json")
const VISITS := ["chiikawa+hachiware", "chiikawa+usagi", "hachiware+usagi", "kani+momonga",
	"chiikawa+rakko", "hachiware+rakko", "kurimanju+shisa"]


func _run() -> void:
	var weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1440, 810)
	root.add_child(viewport)
	var world := SCENE.instantiate()
	world.save_path = "/private/tmp/idle-pair-sightlines-%d.json" % OS.get_process_id()
	world.settings_path = world.save_path + ".cfg"
	world.live_bridge_enabled = false
	viewport.add_child(world)
	world.set_process(false)
	world.observing_enabled = true
	world.window_lifecycle.focused = true
	_all_pairs(world, false)
	_all_pairs(world, true)
	_invitations(world)
	_dispose(world)
	viewport.free()
	_restart()
	_selection()
	_restore_counts()
	OS.set_environment("CHIIKAWA_WEATHER", weather)
	print("RELATIONSHIP WORLD: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _index(world: Node, id: String) -> int:
	return world.resident_states.find_custom(func(state: Dictionary): return state.id == id)


func _meet(world: Node, ids: Array) -> void:
	var indices: Array = ids.map(func(id): return _index(world, id))
	world.pair_session = {"action": "friend", "indices": indices}
	for side in 2:
		var index: int = indices[side]
		var actor: Node2D = world.resident_nodes[index]
		actor.position = world.path_graph.get_point_position(59 + side)
		actor.visible = true
		world.resident_states[index].merge({"action": "friend", "goal_id": 59 + side, "position": actor.position,
			"goal": actor.position, "phase": "pair_arrived"}, true)
	world._start_pair(indices[0], indices[1])


func _advance(world: Node, steps: int) -> void:
	for i in steps:
		world.game_seconds += .1
		world._tick_pair_session(.1)
		for actor in world.resident_nodes:
			actor._process(.1)


func _all_pairs(world: Node, reverse: bool) -> void:
	world.camera_controller.frame_area(Rect2(185, 220, 1216, 684))
	world.camera_controller.camera.force_update_scroll()
	var seen := {}
	for row: Dictionary in ENCOUNTERS.data.pairs:
		for i in world.resident_nodes.size():
			world.resident_nodes[i].position = world.path_graph.get_point_position(world.content.residents[i].home_node)
		var key: String = "+".join(row.ids)
		_check(not row.has("affinity") and world.relationships.can_invite(row.ids[0], row.ids[1], "friend"),
			key + " is an eligible meeting without an invented friendship score")
		var reversed: Array = row.ids.duplicate()
		reversed.reverse()
		_check(not seen.has(key) and not seen.has("+".join(reversed)) and world.relationships.pair(reversed[0], reversed[1]) == row, key + " symmetric definition")
		seen[key] = true
		_meet(world, reversed if reverse else row.ids)
		if key == "hachiware+rakko":
			var greeting: String = world.resident_nodes[_index(world, "hachiware")].cue_label.text
			_check("선생님" in greeting, "Hachiware addresses the teacher in either order")
		for turn in 2:
			_advance(world, 28 if turn == 0 else 32)
			world._layout_resident_labels()
			var actor: Node2D = world.resident_nodes[_index(world, row.ids[turn])]
			_check(actor.cue_label.text == row.encounters[0].lines[turn] and actor.has_node("PairEncounterPose"), key + " script follows the defined speaker")
			_check(actor.cue_label.is_visible_in_tree() and actor.cue_label.self_modulate.a > 0, key + " speaker visible " + row.ids[turn])
		world._cancel_pair()
		_check(world.relationships.shared_count(row.ids[0], row.ids[1]) == 0 and reversed.all(func(id):
			return not world.resident_nodes[_index(world, id)].has_node("PairEncounterPose")), key + " cancelled without credit or retained pose")
	_check(seen.size() == VISITS.size() and world.relationships.snapshot().is_empty(), "only supported meetings, no awards on interruption")


func _invitations(world: Node) -> void:
	var ids: Array = world.resident_states.map(func(state): return state.id)
	ids.sort()
	for first: String in ids:
		for second: String in ids:
			if first == second:
				continue
			var key := first + "+" + second if first < second else second + "+" + first
			var allowed := key in VISITS
			_check(world.relationships.can_invite(first, second, "friend") == allowed \
				and world.relationships.pair(first, second).is_empty() != allowed, key + " script and invitation agree")
			var snack: bool = world.relationships.can_invite(first, second, "snack_basket")
			_check(not snack or world.relationships.can_invite(first, second, "shared_shade"),
				key + " every snack pair can return for its shade stamp")
	_check(world.relationships.can_invite("chiikawa", "kurimanju", "snack_basket")
		and not world.relationships.can_invite("chiikawa", "kurimanju", "friend"),
		"food sharing does not create a standing visit")
	_check(not world.relationships.can_invite("kani", "hachiware", "friend")
		and not world.relationships.can_invite("kani", "hachiware", "snack_basket"),
		"a passing crab greeting is not a private invitation")


func _restart() -> void:
	var world := _spawn()
	var row: Dictionary = ENCOUNTERS.data.pairs[0]
	var ids: Array = row.ids
	_meet(world, ids)
	_advance(world, 139)
	_check(world.relationships.snapshot().is_empty(), "no early credit")
	_advance(world, 3)
	_check(world.relationships.shared_count(ids[1], ids[0]) == 1 and world.pair_metrics.completed == 1, "a completed meeting counts once")
	world._save_game()
	var path: String = world.save_path
	world.free()
	world = _spawn(path)
	_check(world.relationships.shared_count(ids[0], ids[1]) == 1 and world.pair_session.is_empty(), "restart restores just the shared count")
	_meet(world, [ids[1], ids[0]])
	_advance(world, 28)
	var actor: Node2D = world.resident_nodes[_index(world, ids[0])]
	_check(actor.cue_label.text == row.encounters[1].lines[0] and actor.has_node("PairEncounterPose"), "the returning pair now uses the second scene")
	world._cancel_pair()
	_check(world.relationships.shared_count(ids[0], ids[1]) == 1, "interrupting a repeat retains only the completed meeting")
	_dispose(world)


func _selection() -> void:
	var world := _spawn()
	world.environment_elapsed_offset = 0
	var first := _index(world, "chiikawa")
	var close := _index(world, "hachiware")
	var other := _index(world, "usagi")
	var passerby := _index(world, "momonga")
	for state in world.resident_states:
		state.phase = "recover"
	for index: int in [first, close, other, passerby]:
		world.resident_nodes[index].visible = true
		world.resident_states[index].merge({"phase": "dwell", "action": "rest", "last_meal_at": 0.0,
			"last_rest_at": 0.0, "position": Vector2(750 if index == first else 830, 590)}, true)
	world.resident_states[passerby].position = Vector2(751, 590)
	world.relationships.restore({"chiikawa+usagi": 500, "chiikawa+momonga": 500})
	_check(world.relationships.snapshot().get("chiikawa+momonga") == 500,
		"historic totals remain intact without authorizing a new invitation")
	_check(world._request_pair(first, "friend") and world.pair_session.indices[1] == close,
		"neither proximity nor old counts grant a private meeting or raise priority")
	world._cancel_pair()
	world.resident_states[first].last_companion = "hachiware"
	_check(world._request_pair(first, "friend") and world.pair_session.indices[1] == other, "recent partner penalty breaks a repeated match")
	world._cancel_pair()
	world.resident_states[first].erase("last_companion")
	world.resident_states[close].position = Vector2(1130, 590)
	_check(world._request_pair(first, "friend") and world.pair_session.indices[1] == other, "choose the nearer eligible friend")
	world._cancel_pair()
	world.resident_states[close].phase = "recover"
	world.resident_states[other].phase = "recover"
	for action: String in world.content.activities:
		if world.content.activities[action].get("paired", false):
			_check(not world._request_pair(first, action) and world.pair_session.is_empty(),
				action + " cannot fall back to the closest unrelated passerby")
			if not world.pair_session.is_empty():
				world._cancel_pair()
	_check(not world._request_pair(first, "shared_shade", "momonga"),
		"a stale reunion invitation cannot bypass the relationship check")
	_dispose(world)


func _restore_counts() -> void:
	var path := "/private/tmp/idle-relationship-world-%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"shared_counts": {"chiikawa+hachiware": 2, "unknown+usagi": 12,
		"kani+shisa": -4, "chiikawa+rakko": 4.2, "hachiware+usagi": "9", "kani+momonga": 2147483647}}))
	file.close()
	var world := _spawn(path)
	_check(world.relationships.snapshot() == {"chiikawa+hachiware": 2}, "unsupported pairs, fractional, overflow and malformed counts cannot alter history")
	world.relationships.restore(["future"])
	_check(world.relationships.snapshot().is_empty(), "unsupported container is ignored")
	var future := JSON.stringify({"schema_version": world.SAVE_SCHEMA_VERSION + 1, "shared_counts": {"chiikawa+hachiware": 8}})
	_dispose(world)
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(future)
	file.close()
	world = _spawn(path)
	world._save_game()
	_check(world.save_read_only and world.relationships.snapshot().is_empty() and FileAccess.get_file_as_string(path) == future,
		"future saves are neither consumed nor overwritten")
	_dispose(world)
