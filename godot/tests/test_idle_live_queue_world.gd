extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE LIVE QUEUE WORLD FAIL: " + message)


func _record(id: String, sequence: int, event: String = "tool_started") -> Dictionary:
	var lifecycle := "running"
	if event in ["approval", "input_required", "session_idle"]:
		lifecycle = "waiting"
	elif event == "session_end":
		lifecycle = "disconnected"
	return {"key": "codex:" + id, "provider": "codex", "sessionId": id,
		"eventSequence": sequence, "lastEvent": event, "lifecycle": lifecycle,
		"currentActivity": "coding", "connected": event != "session_end", "taskProgress": {"startedAt": sequence}}


func _run() -> void:
	var save_path := "/private/tmp/idle-live-queue-world-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.settings_path = save_path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var assignments: Array[String] = []
	village.live_sessions.control_requested.connect(func(_slot: int, key: String, _state: Dictionary): assignments.append(key))
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	var before_materials: int = village.materials
	village.work_only_button.button_pressed = true
	village.live_sessions.on_session(_record("first", 1))
	_check(village.resident_nodes[0].visible and not village.resident_nodes[1].visible,
		"work-only mode shows the assigned resident on the first event")
	village._open_live_sessions()
	_check("담당 · " + village.content.residents[0].name in village.live_detail_contents.text
		and village.content.residents[0].name in village.live_session_list.get_item_text(0)
		and not village.camera_follow_button.disabled, "the list and detail identify a followable resident")
	for id in ["second", "third", "fourth"]:
		village.live_sessions.on_session(_record(id, 1))
	var live: Node = village.live_sessions
	var capacity: int = village.resident_nodes.size()
	_check(live.slots.size() == 4 and live.queue.is_empty() and live.slot_count == capacity,
		"four active sessions have four distinct residents with the full roster available")
	_check(village.materials == before_materials and village.discovered_scenes.is_empty(),
		"provider events do not award village progress")
	_check("4개 진행" in village.live_queue_label.text and "배정 대기" not in village.live_queue_label.text,
		"the UI omits an empty waiting queue")
	var other_slot := capacity - 1
	var other_start: Vector2 = village.resident_nodes[other_slot].position
	for step in range(500):
		village.tick_game(0.25)
		if live.slots.size() == 4 and live.slots.values().all(func(slot): return slot.phase == "ready"):
			break
	var goals := {}
	for slot in live.slots:
		var state: Dictionary = village.resident_states[slot]
		_check(state.phase == "live_act" and not goals.has(state.goal_id)
			and village.resident_nodes[slot].position.distance_to(village.path_graph.get_point_position(state.goal_id)) <= 1.0,
			"each simultaneous coding session reaches a separate work point: " + str(slot))
		goals[state.goal_id] = true
	_check(goals.size() == 4, "overlapping activity types never share a destination")
	var actor: Node2D = village.resident_nodes[0]
	var obstacles: Array[Rect2] = []
	village._place_resident_labels(actor, obstacles, village.map_bounds, 0, true, false)
	_check(actor.session_badge_label.self_modulate.a > 0.0 and actor.cue_label.self_modulate.a == 0.0
		and "코드 작성" in actor.cue_label.text, "the map only paints the status once and keeps the room cue")
	for sequence in range(2, 12):
		village.live_sessions.on_session(_record("first", sequence))
	village.tick_game(12.0)
	_check(assignments == ["codex:first", "codex:second", "codex:third", "codex:fourth"]
		and live.slots.get(0, {}).get("key") == "codex:first" and live.slots.size() == 4 and live.queue.is_empty(),
		"chatty tools and elapsed time neither rotate nor duplicate owners")
	_check(village.resident_nodes[other_slot].position != other_start
		or int(village.resident_states[other_slot].visits) > 0,
		"an unassigned resident continues living while other residents work")
	for slot in range(4, capacity):
		live.on_session(_record("fill-%d" % slot, 1))
	live.on_session(_record("overflow", 1))
	live.on_session(_record("priority", 1))
	live.on_session(_record("priority", 2, "approval"))
	_check(live.slots.size() == capacity and live.queue == ["codex:priority", "codex:overflow"]
		and "배정 대기 2건" in village.live_queue_label.text and "승인 필요 1건" in village.live_queue_label.text,
		"only roster overflow waits and a pending approval is prioritized immediately")
	village._select_live_session(0)
	_check(village.selected_session_key == "codex:priority" and "배정 대기 · 1번째" in village.live_detail_contents.text
		and village.camera_follow_button.disabled, "a queued approval shows its position without an unrelated follow target")
	live.on_session(_record("first", 12, "session_idle"))
	village.tick_game(2.25)
	_check(live.slots.get(0, {}).get("key") == "codex:priority" and live.queue == ["codex:overflow"]
		and "담당 · " + village.content.residents[0].name in village.live_detail_contents.text
		and not village.camera_follow_button.disabled, "the freed resident takes the approval and becomes followable")
	live.on_session(_record("overflow", 2, "session_end"))
	_check(live.queue.is_empty() and not assignments.has("codex:overflow"), "a closed waiting session never gets a resident")
	for key in assignments:
		if key != "codex:first":
			live.on_session(_record(key.get_slice(":", 1), 20, "session_end"))
	for step in range(480):
		village.tick_game(0.25)
		if live.slots.is_empty():
			break
	_check(live.slots.is_empty() and live.queue.is_empty() and village.live_requests.is_empty(),
		"all residents return once the actual sessions have stopped")
	_check(village.resident_nodes.all(func(node: Node2D) -> bool: return not node.visible),
		"work-only mode hides autonomous residents when all assignments end")
	_check("담당 주민 없음" in village.live_detail_contents.text and village.camera_follow_button.disabled,
		"the selected record stays visible without a follow target after release")
	village.work_only_button.button_pressed = false
	_check(village.resident_nodes.any(func(node: Node2D) -> bool: return node.visible),
		"leaving work-only mode restores visible autonomous residents")
	var visits_after: int = int(village.resident_states[0].visits) + int(village.resident_states[1].visits)
	village.tick_game(60.0)
	_check(int(village.resident_states[0].visits) + int(village.resident_states[1].visits) > visits_after,
		"residents resume their autonomous loop after release")
	_check(live.records.size() == capacity + 2 and live.records["codex:first"].lastEvent == "session_idle",
		"releasing residents preserves actual provider facts")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak", ".cfg"]:
		DirAccess.remove_absolute(save_path + suffix)
	print("IDLE LIVE QUEUE WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
