extends SceneTree

const View := preload("res://scripts/idle_game/idle_temporary_role_view.gd")
const Policy := preload("res://scripts/idle_game/idle_temporary_roles.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE TEMP VIEW FAIL: " + message)


func _run() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var graph := AStar2D.new()
	graph.add_point(0, Vector2.ZERO)
	graph.add_point(1, Vector2(100, 0))
	graph.add_point(2, Vector2(100, 100))
	graph.add_point(3, Vector2(200, 0))
	graph.connect_points(0, 1)
	graph.connect_points(1, 2)
	graph.connect_points(1, 3)
	var view := View.new()
	world.add_child(view)
	view.configure(world, graph, 0, [2, 3])
	var policy := Policy.new()
	var records := {"codex:a": {"provider": "codex", "agentId": "a", "parentAgentId": "p", "lifecycle": "running", "lastEvent": "working"}, "codex:b": {"provider": "codex", "agentId": "b", "parentAgentId": "p", "lifecycle": "running", "lastEvent": "approval"}}
	var source := {"records": records, "slots": {}, "connected": true, "awaiting_snapshot": false}
	view.sync(policy.reconcile(source), records, [], [], {2: true, 3: true})
	_check(view.snapshot().is_empty(), "temporary roles wait when both work points are reserved by residents")
	var resident := Node2D.new()
	world.add_child(resident)
	view.sync(policy.reconcile(source), records, [], [], {}, {}, [resident])
	_check(view.snapshot().is_empty(), "an assistant does not appear on top of a resident at the entrance")
	resident.position = Vector2(-100, 0)
	view.sync(policy.reconcile(source), records, [])
	_check(view.snapshot().size() == 1, "simultaneous arrivals leave the second assistant waiting")
	view.tick(1.5)
	view.sync(policy.reconcile(source), records, [])
	_check(view.snapshot().size() == 2 and view.reserved_destination_ids().size() == 2,
		"the second assistant enters after the first clears the doorway")
	for item: Dictionary in view.snapshot().values():
		var actor: Node2D = item.actor
		_check(actor.sprite.sprite_frames.get_frame_count("walk_E") == 8 and
			actor.clips.animation_ids.has(actor.character_id + "_v1_signature_reaction"),
			"temporary roles use the resident's eight-step walk and personal clips")
	var first: Node2D = view.snapshot()["codex:a"].actor
	_check(first.position.is_equal_approx(Vector2(100, 20)), "walk follows graph corner")
	view.tick(3.0)
	_check(view.snapshot()["codex:a"].phase == "active", "arriving role becomes active")
	records["codex:a"].lifecycle = "completed"
	view.sync(policy.reconcile(source), records, [])
	_check(view.snapshot()["codex:a"].phase == "leaving", "completed role exits")
	view.tick(0.5)
	_check(first.position.is_equal_approx(Vector2(100, 60)), "exit follows graph")
	view.tick(3.0)
	_check(not view.snapshot().has("codex:a"), "finished role disappears after exit")
	view.sync(policy.reconcile(source), records, ["codex:b"])
	_check(view.snapshot().is_empty(), "resident lease removes duplicate immediately")
	records.erase("codex:b")
	records["codex:a"].lifecycle = "running"
	resident.position = Vector2(60, 0)
	view.sync(Policy.new().reconcile(source), records, [], [], {}, {}, [resident])
	var walker: Node2D = view.snapshot()["codex:a"].actor
	var minimum := INF
	for step in range(200):
		view.tick(0.05, [resident], func(_from: Vector2, _to: Vector2) -> bool: return true)
		minimum = minf(minimum, walker.position.distance_to(resident.position))
		if view.snapshot()["codex:a"].phase == "active":
			break
	_check(minimum >= 39.9 and walker.position.is_equal_approx(Vector2(100, 100)),
		"the assistant detours around a stationary resident and still reaches its assignment")
	# A temporary actor has one live badge. Privacy and departures clear it immediately.
	records["codex:a"].lastEvent = "approval"
	var request := Policy.new().reconcile(source)
	view.sync(request, records, [])
	_check(walker.session_badge_label.text == "Codex 승인 대기" and not walker.cue_label.visible,
		"the seated assistant shows one live state")
	records["codex:a"].lastEvent = "input_required"
	view.sync(request, records, [])
	_check(walker.session_badge_label.text == "Codex 입력 대기", "the same assistant follows changes of state")
	view.sync(request, records, [], [], {}, {"codex:a": true})
	_check(not walker.session_badge_label.visible and not walker.cue_label.visible,
		"a hidden session leaves no provider or activity over the assistant")
	resident.position = Vector2.ZERO
	var before := world.get_child_count()
	view.sync(request, records, [], View.CHARACTERS, {}, {}, [resident])
	_check(not walker.visible and view.snapshot().is_empty() and view.walking_actors().is_empty()
		and view.reserved_destination_ids().is_empty() and world.get_child_count() == before,
		"a roster takeover releases the work point without spawning a sign at the blocked gate")
	records["codex:b"] = records["codex:a"].duplicate()
	request = Policy.new().reconcile(source)
	view.sync(request, records, [], ["momonga"])
	_check(request.slots.size() == 2 and view.snapshot().size() == 1 and view.walking_actors().size() == 1
		and view.walking_actors()[0].character_id == "shisa" and view.reserved_destination_ids().size() == 1,
		"one available character takes one seat while the other session stays in the list")
	view.tick(3.0)
	view.sync(request, records, [])
	_check(view.snapshot().size() == 2 and view.walking_actors().size() == 2
		and view.actors["codex:b"].actor.character_id == "momonga",
		"the waiting session can still be cast when the second character becomes available")
	view.sync({}, {}, [])
	_check(view.reserved_destination_ids().is_empty() and view.walking_actors().all(
		func(actor: Node2D) -> bool: return not actor.session_badge_label.visible and not actor.cue_label.visible),
		"leaving assistants release their seats and have no lingering work captions")
	world.queue_free()
	await process_frame
	if failures == 0:
		print("IDLE TEMPORARY ROLE VIEW PASS")
	quit(1 if failures else 0)
