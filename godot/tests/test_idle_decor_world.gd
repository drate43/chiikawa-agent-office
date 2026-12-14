extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const Layout := preload("res://scripts/idle_game/idle_prop_layout.gd")
var failures := 0
var scenario := ""


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE DECOR WORLD FAIL [%s]: %s" % [scenario, message])


func _village(path: String) -> Node:
	var village := SCENE.instantiate()
	village.save_path = path
	village.settings_path = path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	return village


func _run() -> void:
	var old_weather := OS.get_environment("CHIIKAWA_WEATHER")
	var had_weather := OS.has_environment("CHIIKAWA_WEATHER")
	for offset: float in [0.0, 180.0, 535.0]:
		for weather: String in ["clear", "rain"]:
			OS.set_environment("CHIIKAWA_WEATHER", weather)
			await _check_world(offset, weather)
	if had_weather:
		OS.set_environment("CHIIKAWA_WEATHER", old_weather)
	else:
		OS.unset_environment("CHIIKAWA_WEATHER")
	print("IDLE DECOR WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)


func _check_world(offset: float, weather: String) -> void:
	var path := "/private/tmp/idle-decor-world-%d-%d-%s.json" % [OS.get_process_id(), int(offset), weather]
	for suffix in ["", ".tmp", ".bak", ".cfg"]:
		DirAccess.remove_absolute(path + suffix)
	var village := _village(path)
	village.environment_elapsed_offset = offset
	village._update_environment()
	var sky: Dictionary = village._environment_state()
	scenario = "%s/%s" % [sky.period, weather]
	_check(sky.period == {0.0: "morning", 180.0: "day", 535.0: "night"}[offset] and sky.raining == (weather == "rain"),
		"scenario uses the requested clock and weather")
	village.materials = 10
	_check(village.place_prop("cushion"), "first placement succeeds")
	var after_purchase: int = village.materials
	var graph: AStar2D = village.path_graph
	# These were once the two cushion slots. The district road now crosses both,
	# and the side approach is a working labor reception seat.
	for anchor: Array in [[560, 590], [520, 740]]:
		var old_rect := Layout.prop_rect(village.content, "cushion", {"anchor": anchor})
		_check(Layout.segment_intersects_rect(graph.get_point_position(83), graph.get_point_position(86), old_rect),
			"the original cushion art overlaps district traffic")
	_check(graph.get_point_connections(83).size() > 1 and PackedInt64Array(village.content.activities.work.reception_approaches).has(5221),
		"the old stopping points have active road and reception roles")
	_check(village.recover_prop("cushion") and village.recovered_props.has("cushion"),
		"safe recovery keeps one owned prop")
	_check(not village.placed_props.has("cushion"), "recovered prop leaves the world")
	_check(village.place_prop("cushion") and village.materials == after_purchase,
		"reinstall does not charge twice or duplicate materials")
	_check(not village.recovered_props.has("cushion"), "installed prop consumes the recovery token")
	_check(village.move_prop("cushion") and village.prop_placements.get("cushion", "") == "cushion_side",
		"owned cushion moves to a validated second slot")
	_check(village.content.activities.cushion.goal == Layout.CUSHION_SIDE.goal and village.prop_anchors.cushion == Layout.CUSHION_SIDE.anchor
		and village.materials == after_purchase,
		"new visual and activity goal move together without a new charge")
	_visit_cushion(village)
	var before_return: int = village.materials
	var saved_side := _village(path)
	_check(saved_side.prop_placements.get("cushion") == "cushion_side" and saved_side.content.activities.cushion.goal == Layout.CUSHION_SIDE.goal,
		"side placement and its usable destination survive restart")
	village.free()
	village = saved_side
	village.environment_elapsed_offset = offset - village.game_seconds
	village._update_environment()
	_check(village.move_prop("cushion") and not village.prop_placements.has("cushion") and village.materials == before_return,
		"legacy base slot remains a safe return option")
	_check(village.content.activities.cushion.goal == [1045, 922] and village.prop_anchors.cushion == [1045, 908],
		"activity target returns with the object")
	var cushion_node: int = village.content.activities.cushion.approaches[0]
	_check(village.path_graph.get_point_connections(cushion_node).size() == 1,
		"cushion dwell is off the through route")
	_visit_cushion(village)
	for prop_id in ["snack_basket", "tidy_basket"]:
		_check(village.place_prop(prop_id), "additional prop placed: " + prop_id)
		_check(village.move_prop(prop_id), "additional prop moves to side slot: " + prop_id)
		_check(village.move_prop(prop_id), "additional prop returns to base slot: " + prop_id)
	village.queue_free()
	await process_frame
	var restored := _village(path)
	_check(restored.placed_props.has("cushion") and not restored.recovered_props.has("cushion"),
		"final placement survives restart")
	restored.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak", ".cfg"]:
		DirAccess.remove_absolute(path + suffix)


func _visit_cushion(village: Node) -> void:
	var graph: AStar2D = village.path_graph
	var stop := int(village.content.activities.cushion.approaches[0])
	var point := graph.get_point_position(stop)
	var mat := Layout.prop_rect(village.content, "cushion", {"anchor": village.prop_anchors.cushion})
	_check(mat.grow(-12).has_point(point), "the nap contact stays on the woven surface, inside its trim")
	for id in graph.get_point_ids():
		for next in graph.get_point_connections(id):
			if next < id or id == stop or next == stop:
				continue
			if Layout.segment_intersects_rect(graph.get_point_position(id), graph.get_point_position(next), mat):
				_check(false, "only the dedicated seat path can reach the cushion")
	_check(graph.get_point_connections(stop).size() == 1, "seating has a single access edge")
	for path in [graph.get_id_path(39, 5221), graph.get_id_path(5221, 39)]:
		_check(not path.is_empty() and not path.has(stop), "district and reception traffic bypass the seated resident")
	# Begin at the entrance, not on the cushion. Only the ordinary chooser may reserve it.
	var index: int = village.resident_states.find_custom(func(row: Dictionary) -> bool: return row.id == "hachiware")
	var walker: Dictionary = village.resident_states[index]
	walker.goal_id = 5403 if stop == 5303 else 5215
	walker.phase = "recover"
	walker.action = "work"
	walker.position = graph.get_point_position(walker.goal_id)
	village.resident_nodes[index].position = walker.position
	walker.recent.assign(["work"])
	walker.last_rest_at = village.game_seconds - 115.0
	walker.last_meal_at = village.game_seconds
	if village.prop_placements.is_empty() and scenario == "day/clear":
		_check(village.pair_cooldowns.has("cushion"), "restart preserves the nap delay")
	village.pair_cooldowns.erase("cushion")
	village._schedule_next_action(index)
	if scenario != "day/clear":
		_check(village.cushion_owner < 0 and walker.action != "cushion", "nap respects the weather and time")
		return
	_check(village.cushion_owner == index, "only Hachiware reserves a cushion after an outing")
	var visitor := -1
	var approaching := -1
	for step in 1200:
		village.tick_game(0.1)
		var owner: int = village.cushion_owner
		if owner < 0:
			continue
		var state: Dictionary = village.resident_states[owner]
		if state.action != "cushion" or state.goal_id != stop:
			continue
		if state.phase == "travel" and approaching != owner:
			approaching = owner
			_check(not village.move_prop("cushion") and not village.recover_prop("cushion"),
				"a cushion reservation protects the destination during travel")
		if state.phase == "act" and approaching == owner and village.resident_nodes[owner].position.distance_to(point) < 1.0:
			visitor = owner
			break
	_check(visitor == index, "resident follows the scheduled route and settles at the installed cushion")
	if visitor < 0:
		return
	_check(not village.move_prop("cushion") and not village.recover_prop("cushion"), "seated resident keeps the cushion in place")
	# Let the resident finish resting and choose their next outing.
	for step in 1200:
		village.tick_game(0.1)
		if village.resident_states[visitor].action != "cushion":
			break
	for step in 120:
		if village.resident_nodes[visitor].position.distance_to(point) > 25.0:
			break
		village.tick_game(0.1)
	_check(village.resident_nodes[visitor].position.distance_to(point) > 25.0, "resident can leave the cushion on foot")
	_check(village.pair_cooldowns.has("cushion") and village.cushion_owner == -1, "the nap has a cooldown and frees its seat")
	for step in 1200:
		if not village._busy_props().has("cushion"):
			return
		village.tick_game(0.1)
	_check(false, "an unreserved relocation window opens")
