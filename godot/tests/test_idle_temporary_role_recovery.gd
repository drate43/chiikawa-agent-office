extends SceneTree

const View := preload("res://scripts/idle_game/idle_temporary_role_view.gd")
const EngineRules := preload("res://scripts/idle_game/idle_character_engine.gd")
var checks: Array[Dictionary] = []
var observations: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks.append({"ok": ok, "message": message})
	if not ok:
		push_error("TEMPORARY RECOVERY FAIL: " + message)


func _fixture() -> Dictionary:
	var world := Node2D.new()
	root.add_child(world)
	var graph := AStar2D.new()
	for id in 4:
		graph.add_point(id, [Vector2.ZERO, Vector2(100, 0), Vector2(200, 0), Vector2(200, 100)][id])
	for edge in [[0, 1], [1, 2], [1, 3]]:
		graph.connect_points(edge[0], edge[1])
	var view := View.new()
	world.add_child(view)
	view.configure(world, graph, 0, [2, 3])
	var records := {"codex:a": {"provider": "codex", "lifecycle": "running", "lastEvent": "tool_started", "currentActivity": "coding"},
		"codex:b": {"provider": "codex", "lifecycle": "running", "lastEvent": "approval"}}
	view.sync({"slots": {0: {"key": "codex:a"}}}, records, [])
	var blocker := Node2D.new()
	world.add_child(blocker)
	blocker.position = Vector2(100, 0)
	return {"world": world, "view": view, "blocker": blocker, "records": records}


func _open_floor(from: Vector2, to: Vector2) -> bool:
	var area := Rect2(-100, -150, 400, 400)
	return area.has_point(from) and area.has_point(to)


func _run() -> void:
	var fixture := _fixture()
	var view: Node = fixture.view
	var actor: Node2D = view.actors["codex:a"].actor
	var blocker: Node2D = fixture.blocker
	blocker.position = Vector2(10, 0) # A newcomer overlaps AFTER safe admission.
	var max_jump := 0.0
	var separated := true
	for step in 20:
		var before: Vector2 = actor.position
		view.tick(0.1, [blocker], func(from, to): return _open_floor(from, to) and to.x <= from.x and absf(to.y) < 0.01)
		max_jump = maxf(max_jump, before.distance_to(actor.position))
		separated = separated and actor.position.distance_to(blocker.position) >= before.distance_to(blocker.position)
	_check(actor.position.x < -20.0 and separated and max_jump <= View.SPEED * 0.1 + 0.01,
		"overlapped arrival escapes through the only open backward direction without moving closer or teleporting")
	observations.append({"case": "overlap_escape", "position": str(actor.position), "gap": actor.position.distance_to(blocker.position), "max_step": max_jump})
	var escaped_at := actor.position
	for step in 20:
		view.tick(0.1, [blocker], func(from, to): return from.x < -20.0 and to.x < -20.0)
	_check(actor.position == escaped_at, "off-graph escape keeps static wall checks until a safe graph rejoin exists")
	for step in 300:
		view.tick(0.1, [blocker], _open_floor)
		if view.actors["codex:a"].phase == "active":
			break
	_check(view.actors["codex:a"].phase == "active" and actor.position == Vector2(200, 0), "escaped arrival finishes its original assignment without oscillating forever")
	fixture.world.free()

	fixture = _fixture()
	view = fixture.view
	actor = view.actors["codex:a"].actor
	blocker = fixture.blocker
	var minimum := INF
	var safe := true
	for step in 300:
		var before: Vector2 = actor.position
		view.tick(0.1, [blocker], _open_floor)
		minimum = minf(minimum, actor.position.distance_to(blocker.position))
		safe = safe and EngineRules.clears_foot(before, actor.position, blocker.position, View.WALK_CLEARANCE)
		if view.actors["codex:a"].phase == "active":
			break
	_check(view.actors["codex:a"].phase == "active" and safe and minimum >= View.WALK_CLEARANCE,
		"occupied intermediate graph node is safely bypassed and arrival completes")
	var exit_origin := actor.position
	view.sync({"slots": {}}, fixture.records, [])
	_check(actor.position == exit_origin and view.actors["codex:a"].phase == "leaving", "exit starts at actual reached position without snapping to any graph point")
	for step in 300:
		if not view.actors.has("codex:a"):
			break
		var before: Vector2 = actor.position
		view.tick(0.1, [blocker], _open_floor)
		if view.actors.has("codex:a"):
			safe = safe and EngineRules.clears_foot(before, actor.position, blocker.position, View.WALK_CLEARANCE)
	_check(view.actors.is_empty() and safe, "exit bypasses the same occupied node and removes actor only after real entrance arrival")
	observations.append({"case": "occupied_waypoint", "minimum_gap": minimum, "safe_segments": safe, "exited": view.actors.is_empty()})
	fixture.world.free()

	fixture = _fixture()
	view = fixture.view
	actor = view.actors["codex:a"].actor
	blocker = fixture.blocker
	for step in 20:
		view.tick(0.1, [blocker], func(_from, _to): return false)
	var stopped := actor.position
	_check(stopped.x <= 60.0 and view.actors["codex:a"].phase == "arriving", "closed detour space waits safely instead of relaxing clearance or completing")
	blocker.position = Vector2(280, 180)
	view.sync({"slots": {}}, fixture.records, [])
	_check(actor.position == stopped, "interrupted arrival begins exit from its current off-endpoint position")
	for step in 100:
		view.tick(0.1, [blocker], _open_floor)
		if view.actors.is_empty():
			break
	_check(view.actors.is_empty(), "blocked arrival recovers and physically exits after clearance opens")
	fixture.world.free()
	fixture = _fixture()
	view = fixture.view
	actor = view.actors["codex:a"].actor
	blocker = fixture.blocker
	for step in 80:
		view.tick(0.1, [blocker], _open_floor)
		if absf(actor.position.y) >= 30.0 and actor.position.x < 60.0:
			break
	var newcomer := Node2D.new()
	fixture.world.add_child(newcomer)
	newcomer.position = Vector2(100, signf(actor.position.y) * 43)
	_check(absf(actor.position.y) >= 30.0 and actor.position.distance_to(newcomer.position) >= View.WALK_CLEARANCE,
		"new obstruction is introduced after a committed detour without creating an artificial initial overlap")
	safe = true
	var waiting_ticks := 0
	for step in 400:
		var before: Vector2 = actor.position
		view.tick(0.1, [blocker, newcomer], _open_floor)
		if before == actor.position:
			waiting_ticks += 1
		safe = safe and before.distance_to(actor.position) <= 8.01
		for obstacle in [blocker, newcomer]:
			safe = safe and EngineRules.clears_foot(before, actor.position, obstacle.position, View.WALK_CLEARANCE)
		if view.actors["codex:a"].phase == "active":
			break
	_check(view.actors["codex:a"].phase == "active" and actor.position == Vector2(200, 0) and safe and waiting_ticks >= 3,
		"newly blocked detour waits before safely replanning and completing without side-to-side oscillation")
	observations.append({"case": "blocked_committed_detour", "waiting_ticks": waiting_ticks, "safe_segments": safe, "position": str(actor.position)})
	fixture.world.free()

	# A live terminal update during the committed detour must not snap to either
	# the blocked intermediate node or the old graph attachment.
	fixture = _fixture()
	view = fixture.view
	actor = view.actors["codex:a"].actor
	blocker = fixture.blocker
	for step in 60:
		view.tick(0.1, [blocker], _open_floor)
		if absf(actor.position.y) > 16.0:
			break
	var detour_origin := actor.position
	_check(absf(detour_origin.y) > 16.0, "interruption fixture reaches a real off-graph detour point")
	view.sync({"slots": {}}, fixture.records, [])
	_check(actor.position == detour_origin, "terminal update preserves the real detour coordinate")
	safe = true
	max_jump = 0.0
	for step in 300:
		if view.actors.is_empty():
			break
		var before: Vector2 = actor.position
		view.tick(0.1, [blocker], _open_floor)
		max_jump = maxf(max_jump, before.distance_to(actor.position))
		safe = safe and EngineRules.clears_foot(before, actor.position, blocker.position, View.WALK_CLEARANCE)
	_check(view.actors.is_empty() and actor.position == Vector2.ZERO and safe and max_jump <= 8.01,
		"interrupted detour physically reaches entrance within bounded safe steps before removal")
	fixture.world.free()

	fixture = _fixture()
	view = fixture.view
	blocker = fixture.blocker
	var both := {"slots": {0: {"key": "codex:a"}, 1: {"key": "codex:b"}}}
	minimum = INF
	safe = true
	var admitted_both := false
	for step in 600:
		view.sync(both, fixture.records, [], [], {}, {}, [blocker])
		var before := {}
		for key in view.actors:
			before[key] = view.actors[key].actor.position
		view.tick(0.1, [blocker], _open_floor)
		for key in view.actors:
			var moving: Node2D = view.actors[key].actor
			safe = safe and before[key].distance_to(moving.position) <= 8.01
			safe = safe and EngineRules.clears_foot(before[key], moving.position, blocker.position, View.WALK_CLEARANCE)
		if view.actors.size() == 2:
			admitted_both = true
			minimum = minf(minimum, view.actors["codex:a"].actor.position.distance_to(view.actors["codex:b"].actor.position))
			if view.actors["codex:a"].phase == "active" and view.actors["codex:b"].phase == "active":
				break
	_check(admitted_both and view.actors["codex:a"].phase == "active" and view.actors["codex:b"].phase == "active" and safe and minimum >= View.WALK_CLEARANCE,
		"two admitted assistants bypass an occupied junction and reach their separate reserved destinations")
	var exiting_actors: Array = view.walking_actors()
	var exit_minimum := INF
	var exit_safe := true
	view.sync({"slots": {}}, fixture.records, [])
	for step in 600:
		var previous: Array = exiting_actors.map(func(node): return node.position)
		view.tick(0.1, [blocker], _open_floor)
		for index in exiting_actors.size():
			var node: Node2D = exiting_actors[index]
			exit_safe = exit_safe and previous[index].distance_to(node.position) <= 8.01
			exit_safe = exit_safe and EngineRules.clears_foot(previous[index], node.position, blocker.position, View.WALK_CLEARANCE)
		if view.actors.size() == 2:
			exit_minimum = minf(exit_minimum, exiting_actors[0].position.distance_to(exiting_actors[1].position))
		if view.actors.is_empty():
			break
	_check(view.actors.is_empty() and exit_safe and exit_minimum >= View.WALK_CLEARANCE and exiting_actors.all(func(node): return node.position == Vector2.ZERO),
		"both completed assistants leave through the real entrance instead of deleting stuck sessions")
	observations.append({"case": "two_assistants", "minimum_gap": minimum, "safe_steps": safe, "exited": view.actors.is_empty(), "positions": str(exiting_actors.map(func(node): return node.position)), "exit_minimum_gap": exit_minimum, "exit_safe_segments": exit_safe})
	fixture.world.free()
	# Focused continuation-state fixture: an escape endpoint is deliberately not
	# a graph attachment. Replanning it must not claim a graph rejoin.
	fixture = _fixture()
	view = fixture.view
	actor = view.actors["codex:a"].actor
	blocker = fixture.blocker
	var item: Dictionary = view.actors["codex:a"]
	var escape_endpoint := Vector2(200, 50)
	item.detour_points = PackedVector2Array([escape_endpoint])
	item.detour_resume_index = item.index
	item.detour_rejoins = false
	item.off_graph = true
	view._plan_detour(item, [blocker, actor], _open_floor)
	_check(item.detour_points.size() > 1 and not item.detour_rejoins,
		"replanning an escape continuation preserves its non-graph endpoint meaning")
	for step in 100:
		view.tick(0.05, [blocker], _open_floor)
		if item.detour_points.is_empty():
			break
	_check(item.detour_points.is_empty() and item.off_graph,
		"finishing a replanned escape cannot clear static protection before reaching a graph attachment")
	fixture.world.free()
	await process_frame
	var failures := checks.filter(func(row): return not row.ok)
	var report_path := "/private/tmp/idle-temporary-recovery-%d.json" % OS.get_process_id()
	var report := FileAccess.open(report_path, FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "observations": observations}, "\t"))
	report.close()
	print("IDLE TEMPORARY RECOVERY: %s (%d/%d); report=%s" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size(), report_path])
	quit(0 if failures.is_empty() else 1)
