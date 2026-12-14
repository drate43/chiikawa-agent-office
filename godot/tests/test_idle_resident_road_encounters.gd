extends "res://tests/test_idle_armor_requests_world.gd"

const DT := 1.0 / 60.0
var capture_dir := OS.get_environment("CHIIKAWA_ROAD_CAPTURE")


func _run() -> void:
	for scenario: String in ["opposing", "overtake", "narrow_entrance"]:
		await _encounter(scenario)
	_passing_animation()
	_crowded_approach()
	await _submissions()
	print("RESIDENT ROAD ENCOUNTERS: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _passing_animation() -> void:
	var village := _spawn()
	var actor: Node2D = village.resident_nodes.front()
	for dt: float in [DT, 0.05]:
		actor.face_walk(Vector2.RIGHT)
		actor.sprite.set_frame_and_progress(2, 0.3)
		actor.pause_on_lane("explore_look", Vector2.RIGHT, dt)
		_check(actor.sprite.animation == &"walk_E" and actor.sprite.speed_scale == 0 and actor.current_action == "explore_look", "brief yield holds foot")
		actor.face_walk(Vector2.RIGHT)
		_check(actor.sprite.frame == 2 and actor.sprite.speed_scale > 0, "resume the same walking cycle")
		var changes := 0
		for i in 24:
			var before: StringName = actor.sprite.animation
			actor.face_walk(Vector2.UP if i % 2 == 0 else Vector2.RIGHT, dt)
			changes += int(before != actor.sprite.animation)
		_check(changes <= 2 and actor.sprite.animation == &"walk_NE", "passing uses a stable diagonal")
		actor.face_walk(Vector2.LEFT)
		_check(actor.sprite.animation == &"walk_W", "normal corner remains immediate")
		for i in 10:
			actor.pause_on_lane("explore_look", Vector2.LEFT, dt)
		_check(not String(actor.sprite.animation).begins_with("walk_"), "settle after a sustained wait")
	_dispose(village)


func _world(ids: Array, center: Vector2) -> Node:
	var world := _spawn()
	for actor: Node2D in world.resident_nodes:
		actor.visible = actor.character_id in ids
	world.camera_controller.frame_area(Rect2(center - Vector2(310, 215), Vector2(620, 430)))
	world.camera_controller.camera.force_update_scroll()
	return world


func _place(world: Node, id: String, origin: Vector2, route: PackedVector2Array, action: String) -> int:
	var index: int = world.resident_nodes.find_custom(func(actor: Node2D): return actor.character_id == id)
	var actor: Node2D = world.resident_nodes[index]
	actor.position = origin
	actor.play_action("walk", route[0] - origin)
	world.resident_states[index].merge({"action": action, "phase": "travel", "position": origin,
		"goal": route[-1], "goal_id": world.path_graph.get_closest_point(route[-1]),
		"route": route, "route_index": 0, "land_shortcuts": []}, true)
	return index


func _capture(world: Node, label: String) -> void:
	if capture_dir.is_empty():
		return
	world._layout_resident_labels()
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(capture_dir.path_join(label + ".png"))
	_check(error == OK, label + " native frame saved")


func _encounter(scenario: String) -> void:
	var ids: Array = ["rakko", "usagi"] if scenario == "overtake" else ["hachiware", "kani"]
	var center := Vector2(828, 668) if scenario == "overtake" else Vector2(890, 815)
	if scenario == "narrow_entrance":
		ids = ["kurimanju", "chiikawa"]
		center = Vector2(1055, 676)
	var world := _world(ids, center)
	var fast: int
	var slow: int
	match scenario:
		"overtake":
			var graph: AStar2D = world.path_graph
			var start := graph.get_point_position(38)
			var ahead := start.move_toward(graph.get_point_position(37), 49.0)
			fast = _place(world, ids[0], start, graph.get_point_path(37, 5227), "work")
			slow = _place(world, ids[1], ahead, graph.get_point_path(37, 35), "rest")
		"narrow_entrance":
			fast = _place(world, ids[0], Vector2(1128, 660), PackedVector2Array([
				Vector2(1070, 678), Vector2(1000, 684), Vector2(900, 681)]), "work")
			slow = _place(world, ids[1], Vector2(1000, 684), PackedVector2Array([
				Vector2(1070, 678), Vector2(1128, 660)]), "meadow_rest")
		"opposing":
			fast = _place(world, ids[0], Vector2(945, 815), PackedVector2Array([Vector2(810, 815)]), "work")
			slow = _place(world, ids[1], Vector2(810, 815), PackedVector2Array([Vector2(945, 815)]), "rest")
	var gap := INF
	var passed := false
	for frame in 720:
		if not capture_dir.is_empty():
			await physics_frame
		world.game_seconds += DT
		for index: int in [fast, slow]:
			if world.resident_states[index].phase == "travel":
				world._tick_resident(index, DT)
		var first: Vector2 = world.CharacterEngine.foot_position(world.resident_nodes[fast])
		var second: Vector2 = world.CharacterEngine.foot_position(world.resident_nodes[slow])
		gap = minf(gap, first.distance_to(second))
		if not passed and (first.x > second.x if scenario == "overtake" else first.x < second.x):
			passed = true
			var front: Rect2 = world.resident_nodes[fast].sprite_bounds()
			var back: Rect2 = world.resident_nodes[slow].sprite_bounds()
			_check(not front.intersects(back), "body bounds clear when the residents exchange order")
			print("%s at exchange %.2f px, body intersection %.2f px²" % [
				ids, first.distance_to(second), front.intersection(back).get_area()])
			await _capture(world, scenario)
		if world.resident_states[fast].phase == "act" and world.resident_states[slow].phase == "act":
			break
	_check(passed and gap >= 40.0, "%s feet exchange order with body clearance %.2f" % [ids, gap])
	_check(world.resident_states[fast].phase == "act" and world.resident_states[slow].phase == "act",
		"both walkers finish their original trips")
	print("%s minimum feet %.2f px" % [ids, gap])
	_dispose(world)


# Four residents were observed waiting at these western approach nodes for
# several hundred seconds. Each route retains its original exit or side bay.
func _crowded_approach() -> void:
	var world := _world(["chiikawa", "usagi", "rakko", "momonga"], Vector2(1095, 665))
	var trips := [
		["chiikawa", Vector2(1128, 660), [34, 35, 36]],
		["rakko", Vector2(1099, 669), [34, 35]],
		["usagi", Vector2(1070, 678), [33, 32, 50]],
		["momonga", Vector2(1048, 680), [34, 33, 97]],
	]
	var indices: Array[int] = []
	for trip: Array in trips:
		var route := PackedVector2Array()
		for stop: int in trip[2]:
			route.append(world.path_graph.get_point_position(stop))
		indices.append(_place(world, trip[0], trip[1], route, "rest"))
	var minimum := INF
	var arrived := 0
	for frame in 1200:
		arrived = 0
		world.game_seconds += DT
		for index: int in indices:
			if world.resident_states[index].phase == "travel":
				world._tick_resident(index, DT)
			if world.resident_states[index].phase == "act":
				arrived += 1
		for i in indices.size():
			for j in i:
				var first: Vector2 = world.CharacterEngine.foot_position(world.resident_nodes[indices[i]])
				var second: Vector2 = world.CharacterEngine.foot_position(world.resident_nodes[indices[j]])
				minimum = minf(minimum, first.distance_to(second))
		if arrived == indices.size():
			break
	_check(arrived == indices.size() and minimum >= 16.0, "all four residents clear the approach without stacking")
	print("four-resident west approach arrivals %d/4, minimum %.2f px" % [arrived, minimum])
	_dispose(world)


func _submissions() -> void:
	var world := _world(["hachiware", "usagi"], Vector2(560, 850))
	var stock: int = world.materials
	var peers := [1, 2]
	for index: int in peers:
		world.request_armor_visit(index, "labor")
		world._schedule_next_action(index)
		var state: Dictionary = world.resident_states[index]
		state.erase("labor_counter")
		state.phase = "act"
		state.remaining = 0.0
		world.resident_nodes[index].position = world.path_graph.get_point_position(state.goal_id)
		state.position = world.resident_nodes[index].position
	var delivered := {}
	var waited := false
	var double_handoff := false
	for frame in 1200:
		if not capture_dir.is_empty():
			await physics_frame
		world.game_seconds += DT
		for index: int in peers:
			world._tick_resident(index, DT)
		var count := 0
		for index: int in peers:
			var phase: String = world.resident_states[index].phase
			waited = waited or phase == "labor_return_wait"
			if phase == "labor_handoff":
				count += 1
				if not delivered.has(index):
					delivered[index] = world.game_seconds
					print("handoff %s at %.2fs" % [world.resident_states[index].id, world.game_seconds])
					await _capture(world, "handoff-%d" % index)
		double_handoff = double_handoff or count > 1
		if delivered.size() == 2:
			break
	_check(waited and not double_handoff, "simultaneous returns use the staffed counter in turn")
	_check(delivered.size() == 2 and world.materials == stock + 2, "both distinct tickets pay once after delivery")
	_dispose(world)
