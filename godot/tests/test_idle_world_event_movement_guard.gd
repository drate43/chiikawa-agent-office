extends "res://tests/test_idle_world_event_adapter.gd"

# Reuse actor/command helpers only; the parent's _run is not invoked.
var actors := {}
var segments: Array[Dictionary] = []
var denied_id := ""
var lost_owner_id := ""
var deny_above_x := INF
var actual_origins := true
var plan_mode := "same"
var planner_calls := 0
var barrier := false


func _planner(id: String, from: Vector2, remaining: PackedVector2Array) -> PackedVector2Array:
	planner_calls += 1
	actual_origins = actual_origins and actors[id].position == from
	match plan_mode:
		"detour":
			return PackedVector2Array([Vector2(from.x, 30), Vector2(30, 30), remaining[-1]])
		"changed_destination":
			return PackedVector2Array([Vector2(40, 0)])
		"nonfinite":
			return PackedVector2Array([Vector2(INF, 0), remaining[-1]])
		"empty":
			return PackedVector2Array()
	return remaining


func _ownership_guard(id: String, points: PackedVector2Array) -> bool:
	return id != lost_owner_id and _guard(id, points)


func _step_guard(id: String, from: Vector2, to: Vector2) -> bool:
	actual_origins = actual_origins and actors[id].position == from
	var allowed := id != denied_id and to.x <= deny_above_x
	if barrier and Geometry2D.get_closest_point_to_segment(Vector2(15, 0), from, to).distance_to(Vector2(15, 0)) < 5.0:
		allowed = false
	segments.append({"actor": id, "from": str(from), "to": str(to), "allowed": allowed})
	return allowed


func _make_actor() -> Node2D:
	var actor := Actor.new()
	var frames := SpriteFrames.new()
	for direction in ["N", "S", "E", "W"]:
		frames.add_animation("walk_" + direction)
		frames.add_frame("walk_" + direction, GradientTexture2D.new())
	actor.sprite.sprite_frames = frames
	actor.add_child(actor.sprite)
	root.add_child(actor)
	return actor


func _reset(adapter: RefCounted) -> void:
	adapter.clear()
	for actor in actors.values():
		actor.position = Vector2.ZERO
	denied_id = ""
	lost_owner_id = ""
	deny_above_x = INF
	blocked = false
	barrier = false
	plan_mode = "same"


func _run() -> void:
	actors = {"chiikawa": _make_actor(), "hachiware": _make_actor()}
	var graph := AStar2D.new()
	for index in 4:
		graph.add_point(index, Vector2(index * 10, 0))
		if index > 0:
			graph.connect_points(index - 1, index)
	var adapter := Adapter.new()
	adapter.configure(actors, graph, _ownership_guard, null, _step_guard)
	var event := {"event_id": "world-event:test:1"}
	var command := _command("walk_to", 1, {"target_position": Vector2(30, 0), "timeout": 2.0})
	_check(adapter.submit([command], event)[0].status == "started", "optional step guard accepts normal walk command")
	denied_id = "chiikawa"
	var calls := segments.size()
	_check(adapter.tick(0.1).is_empty() and actors.chiikawa.position == Vector2.ZERO and segments.size() == calls + 1,
		"denied first segment leaves current position, pending path and ack unchanged")
	denied_id = ""
	_check(adapter.tick(0.1).is_empty() and actors.chiikawa.position.is_equal_approx(Vector2(8.2, 0)),
		"unblocked actor resumes original command with this tick's budget only")
	_check(adapter.tick(0.3).get(command.token) == "arrived" and actors.chiikawa.position == Vector2(30, 0),
		"resumed path acknowledges actual final arrival")
	_check(adapter.tick(0.1).is_empty(), "arrival acknowledgement is emitted once")

	_reset(adapter)
	adapter.submit([command], event)
	deny_above_x = 10.0
	calls = segments.size()
	_check(adapter.tick(0.5).is_empty() and actors.chiikawa.position == Vector2(10, 0),
		"large tick stops at first denied later segment instead of skipping waypoints")
	_check(segments.size() == calls + 2 and segments[calls].to == str(Vector2(10, 0))
		and segments[calls + 1].from == str(Vector2(10, 0)) and not segments[calls + 1].allowed,
		"each waypoint segment is independently guarded from the updated actor coordinates")
	deny_above_x = INF
	_check(adapter.tick(0.3).get(command.token) == "arrived", "later segment resumes after its occupancy clears")

	_reset(adapter)
	var both := command.duplicate(true)
	both.actor_ids = ["chiikawa", "hachiware"]
	adapter.submit([both], event)
	denied_id = "chiikawa"
	_check(adapter.tick(0.4).is_empty() and actors.chiikawa.position == Vector2.ZERO and actors.hachiware.position == Vector2(30, 0),
		"one blocked participant does not prevent another actor's guarded movement or complete the group")
	denied_id = ""
	_check(adapter.tick(0.4).get(command.token) == "arrived" and actors.chiikawa.position == Vector2(30, 0),
		"multi-actor command completes only when every actor actually arrives")
	_check(actual_origins, "all guard callbacks receive the named actor's current coordinates")
	_reset(adapter)
	adapter.submit([both], event)
	denied_id = "chiikawa"
	adapter.tick(0.4)
	lost_owner_id = "hachiware"
	_check(adapter.tick(0.01).get(command.token) == "failed" and actors.chiikawa.position == Vector2.ZERO
		and actors.hachiware.position == Vector2(30, 0),
		"AI ownership loss of an already arrived participant fails the waiting group immediately")

	_reset(adapter)
	var started: Array = adapter.submit([command], event)
	denied_id = "chiikawa"
	_check(adapter.tick(float(started[0].timeout_seconds)).is_empty() and actors.chiikawa.position == Vector2.ZERO,
		"blocked movement consumes the original timeout without fabricated arrival")
	_check(adapter.tick(0.01).get(command.token) == "failed", "original deadline expires while blocked without infinite extension")
	denied_id = ""
	_check(adapter.tick(1.0).is_empty() and actors.chiikawa.position == Vector2.ZERO, "expired job never moves after obstacle disappears")

	_reset(adapter)
	adapter.submit([command], event)
	adapter.tick(0.1)
	var stopped: Vector2 = actors.chiikawa.position
	adapter.clear()
	calls = segments.size()
	_check(adapter.tick(1.0).is_empty() and actors.chiikawa.position == stopped and segments.size() == calls,
		"clear cancels remaining movement and callbacks without teleport or acknowledgement")

	_reset(adapter)
	adapter.submit([command], event)
	blocked = true
	calls = segments.size()
	_check(adapter.tick(0.01).get(command.token) == "failed" and actors.chiikawa.position == Vector2.ZERO and segments.size() == calls,
		"route ownership loss fails immediately before dynamic occupancy handling")

	_reset(adapter)
	adapter.configure(actors, graph, _guard, null)
	adapter.submit([command], event)
	calls = segments.size()
	_check(adapter.tick(0.4).get(command.token) == "arrived" and actors.chiikawa.position == Vector2(30, 0) and segments.size() == calls,
		"existing four-argument configure keeps unguarded movement and clears previous callback")

	_reset(adapter)
	adapter.configure(actors, graph, _ownership_guard, null, _step_guard, _planner)
	plan_mode = "detour"
	var short_command := command.duplicate(true)
	short_command.timeout = 0.1
	started = adapter.submit([short_command], event)
	_check(is_equal_approx(started[0].timeout_seconds, 90.0 / 82.0 + 0.5),
		"initial planner detour contributes its actual distance to the existing timeout calculation")
	_check(actors.chiikawa.position == Vector2.ZERO and adapter.tick(0.2).is_empty()
		and actors.chiikawa.position.is_equal_approx(Vector2(0, 16.4)), "initial plan does not teleport and follows its first real segment")
	_check(adapter.tick(1.0).get(command.token) == "arrived" and actors.chiikawa.position == Vector2(30, 0), "initial detour reaches the unchanged destination before acknowledgement")

	_reset(adapter)
	adapter.submit([command], event)
	barrier = true
	plan_mode = "detour"
	calls = planner_calls
	_check(adapter.tick(0.4).is_empty() and actors.chiikawa.position == Vector2(10, 0) and planner_calls == calls + 1,
		"blocked segment plans once from current reached waypoint and does not move on its new path in that tick")
	_check(adapter.tick(0.1).is_empty() and actors.chiikawa.position.is_equal_approx(Vector2(10, 8.2)), "next tick starts validated detour without crossing the obstacle")
	_check(adapter.tick(0.9).get(command.token) == "arrived" and actors.chiikawa.position == Vector2(30, 0), "blocked replan safely reaches the original final destination")

	_reset(adapter)
	started = adapter.submit([command], event)
	denied_id = "chiikawa"
	plan_mode = "detour"
	adapter.tick(1.0)
	adapter.tick(1.0)
	_check(adapter.tick(0.01).get(command.token) == "failed" and actors.chiikawa.position == Vector2.ZERO,
		"repeated detour planning never resets elapsed time or extends original deadline")
	for mode in ["changed_destination", "nonfinite", "empty", "same"]:
		_reset(adapter)
		plan_mode = mode
		adapter.submit([command], event)
		denied_id = "chiikawa"
		_check(adapter.tick(0.1).is_empty() and actors.chiikawa.position == Vector2.ZERO, mode + " planner response cannot fabricate arrival or move a blocked actor")
		denied_id = ""
		_check(adapter.tick(0.4).get(command.token) == "arrived" and actors.chiikawa.position == Vector2(30, 0), mode + " planner response preserves original destination and pending path")
	_check(actual_origins, "initial and blocked planners use each actor's actual current coordinates")
	_reset(adapter)
	adapter.configure(actors, graph, _ownership_guard, null, _step_guard)
	var fast := command.duplicate(true)
	fast.timeout = 0.1
	var slow := fast.duplicate(true)
	slow.token = "world-event:test:1:2"
	slow.actor_ids = ["hachiware"]
	slow.speed_scale = 0.5
	started = adapter.submit([fast, slow], event)
	var group_seconds := 30.0 / 41.0 + 0.5
	_check(is_equal_approx(started[0].timeout_seconds, group_seconds) and is_equal_approx(started[1].timeout_seconds, group_seconds),
		"same-submit walking commands share the longest measured route duration once")
	denied_id = "chiikawa"
	adapter.tick(0.75)
	denied_id = ""
	_check(adapter.tick(0.4).get(fast.token) == "arrived" and actors.chiikawa.position == Vector2(30, 0),
		"shorter route may safely wait for concurrent slower actor and still finish within shared budget")
	_reset(adapter)
	adapter.submit([fast], event)
	denied_id = "chiikawa"
	adapter.tick(0.5)
	adapter.submit([slow], event)
	_check(adapter.tick(0.4).get(fast.token) == "failed", "later submission cannot extend an already running command deadline")
	_reset(adapter)
	adapter.submit([fast, slow], event)
	denied_id = "chiikawa"
	_check(adapter.tick(group_seconds + 0.01).get(fast.token) == "failed", "shared group deadline remains finite during continuous blockage")
	_reset(adapter)
	# Two approaches converge at (10, 0) before the walkers split at (20, 0).
	graph.add_point(4, Vector2(10, 10))
	graph.connect_points(4, 1)
	graph.add_point(5, Vector2(20, 10))
	graph.connect_points(2, 5)
	actors.hachiware.position = Vector2(10, 10)
	var joining := slow.duplicate(true)
	joining.target_position = Vector2(20, 10)
	started = adapter.submit([fast, joining], event)
	var merge_seconds := group_seconds + 0.5
	_check(is_equal_approx(started[0].timeout_seconds, merge_seconds) and is_equal_approx(started[1].timeout_seconds, merge_seconds),
		"two incoming lanes share a single yield allowance at submission")
	denied_id = "hachiware"
	adapter.tick(0.9)
	denied_id = ""
	_check(adapter.tick(0.75).get(joining.token) == "arrived" and actors.hachiware.position == joining.target_position,
		"the yielding walker must actually arrive after the paths merge")
	graph.remove_point(4)
	graph.remove_point(5)
	_reset(adapter)
	actors.hachiware.position = Vector2(30, 0)
	event.bindings = {"lead": {"id": "chiikawa", "position": Vector2.ZERO},
		"witness": {"id": "hachiware", "position": Vector2(-30, 0)}}
	var away := _command("walk_to", 3, {"target": "away", "distance": 10.0, "timeout": 1.0})
	adapter.submit([away], event)
	_check(adapter.tick(0.2).get(away.token) == "arrived" and actors.chiikawa.position == Vector2(-10, 0),
		"lead steps away from witness actual position rather than its own or stale binding position")
	_reset(adapter)
	actors.hachiware.position = Vector2(30, 0)
	away.actor_ids = ["hachiware"]
	away.who = "witness"
	adapter.submit([away], event)
	_check(adapter.tick(0.2).get(away.token) == "arrived" and actors.hachiware.position == Vector2(40, 0),
		"witness away retains the lead-based direction")
	_reset(adapter)
	actors.hachiware.position = Vector2(30, 0)
	away.aside = "lead"
	adapter.submit([away], event)
	_check(adapter.tick(0.2).get(away.token) == "arrived" and actors.hachiware.position.is_equal_approx(Vector2(30, 10)),
		"explicit aside retains its ninety-degree lead-relative direction")
	_reset(adapter)
	var far := Vector2(2132, 0)
	graph.add_point(40, far)
	graph.connect_points(3, 40)
	var long_walk := _command("walk_to", 40, {"target_position": far, "timeout": 1.0})
	var budget := adapter.submit([long_walk], event)
	_check(budget[0].status == "started" and budget[0].timeout_seconds <= 30.5,
		"crossing time is bounded at departure even on a 26-second walk")
	denied_id = "chiikawa"
	adapter.tick(3.5)
	denied_id = ""
	_check(adapter.tick(26.0).get(long_walk.token) == "arrived" and actors.chiikawa.position == far,
		"after yielding to passing traffic a resident can still reach the distant event")
	_reset(adapter)
	adapter.submit([long_walk], event)
	denied_id = "chiikawa"
	adapter.tick(25.0)
	_check(adapter.tick(6.0).get(long_walk.token) == "failed" and actors.chiikawa.position == Vector2.ZERO,
		"permanent obstruction cannot refresh the long walk deadline")
	adapter.clear()
	for actor in actors.values():
		actor.free()
	var evidence := "/private/tmp/idle-world-event-movement-guard-%d.json" % OS.get_process_id()
	var report := FileAccess.open(evidence, FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "failures": failures, "segments": segments}, "\t"))
	report.close()
	print("IDLE WORLD EVENT MOVEMENT GUARD: %s (%d/%d); report=%s" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks, evidence])
	quit(0 if failures == 0 else 1)
