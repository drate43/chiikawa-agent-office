extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0
var sent_keys: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE LIVE BRIDGE E2E FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-live-bridge-e2e-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.settings_path = save_path + ".cfg"
	root.add_child(village)
	village.set_process(false)
	for attempt in range(40):
		if village.live_bridge.was_open and not village.live_sessions.awaiting_snapshot:
			break
		await create_timer(0.1).timeout
	_check(village.live_bridge.was_open and not village.live_sessions.awaiting_snapshot,
		"the isolated Bridge snapshot reaches the idle village")
	if failures > 0:
		await _finish(village, save_path)
		return
	_check("dispatch-idle-fixture" in village.orca_history_view.output.text
		and "succeeded" in village.orca_history_view.output.text
		and "private fixture prompt" not in village.orca_history_view.output.text,
		"stored Orca worker history reaches the app through the isolated WebSocket")
	_check(village.live_sessions.snapshot().records.is_empty() and village.live_sessions.snapshot().slots.is_empty(),
		"historical Orca workers do not become active assignments")
	var assignments: Array[String] = []
	village.live_sessions.control_requested.connect(func(_slot: int, key: String, _state: Dictionary):
		assignments.append(key))
	for id in ["one", "two", "three", "four"]:
		var key: String = "codex:idle-e2e-" + id
		sent_keys.append(key)
		await _send(village, "idle-e2e-" + id, "tool_started", "fileChange")
	var live: Node = village.live_sessions
	_check(live.records.size() == 4 and live.slots.size() == 4 and live.queue.is_empty()
		and assignments == sent_keys, "four Bridge sessions are immediately assigned to four residents")
	_check("4개 진행" in village.live_queue_label.text and "배정 대기" not in village.live_queue_label.text,
		"the HUD shows running sessions without a spurious waiting count")
	if failures > 0:
		await _finish(village, save_path)
		return
	var owners: Dictionary = live.slots.duplicate(true)
	for slot in owners:
		var badge: Label = village.resident_nodes[slot].session_badge_label
		_check(badge.visible and badge.text.begins_with("AI · Codex"), "every assigned resident has a Bridge badge")
	await _send(village, "idle-e2e-four", "approval", "")
	await _send(village, "idle-e2e-three", "input_required", "")
	await _send(village, "idle-e2e-four", "approval", "")
	_check("승인 필요 1건" in village.live_queue_label.text and "입력 필요 1건" in village.live_queue_label.text
		and live.queue.is_empty() and _has_badge(village, sent_keys[3], "승인 대기")
		and _has_badge(village, sent_keys[2], "입력 대기"), "approval and input replace the original badges immediately")
	var saw_manager := false
	var attention_visited_manager := false
	var other_slot: int = village.resident_nodes.size() - 1
	var other_start: Vector2 = village.resident_nodes[other_slot].position
	for step in range(800):
		village.tick_game(0.25)
		for slot in owners:
			if village.resident_states[slot].phase == "live_manager":
				if owners[slot].key in [sent_keys[2], sent_keys[3]]:
					attention_visited_manager = true
				else:
					saw_manager = true
		if sent_keys.all(func(key): return _presenting(village, key)):
			break
	_check(saw_manager and sent_keys.all(func(key): return _presenting(village, key)),
		"the labor intake and four simultaneous assignments reach their actual stations")
	_check(not attention_visited_manager, "pending requests do not invent labor assignments")
	village.tick_game(12.0)
	_check(village.resident_nodes[other_slot].position != other_start or int(village.resident_states[other_slot].visits) > 0,
		"an unassigned resident continues autonomous life")
	_check(assignments == sent_keys and live.slots.size() == 4 and live.queue.is_empty(),
		"elapsed time and repeated requests never rotate or duplicate the owners")
	for slot in owners:
		_check(live.slots.get(slot, {}).get("key") == owners[slot].key,
			"each session keeps its own resident across tool and request changes")
	await _send(village, "idle-e2e-four", "session_idle", "")
	await _send(village, "idle-e2e-three", "session_idle", "")
	_check("승인 필요" not in village.live_queue_label.text and "입력 필요" not in village.live_queue_label.text,
		"idle notifications clear both action requests")
	village.tick_game(2.25)
	_check(live.slots.size() == 2 and _presenting(village, sent_keys[0]) and _presenting(village, sent_keys[1])
		and not _has_badge(village, sent_keys[2], "AI") and not _has_badge(village, sent_keys[3], "AI"),
		"only residents whose sessions returned to idle are released")
	var before_reconnect: Dictionary = live.slots.duplicate(true)
	village.live_bridge.socket.close()
	var saw_closed := false
	for attempt in range(60):
		if not village.live_bridge.was_open:
			saw_closed = true
		if saw_closed and village.live_bridge.was_open and not village.live_sessions.awaiting_snapshot:
			break
		await create_timer(0.1).timeout
	_check(saw_closed and village.live_bridge.was_open and not village.live_sessions.awaiting_snapshot,
		"Bridge reconnect restores an authoritative snapshot")
	_check(assignments == sent_keys and live.slots == before_reconnect and live.queue.is_empty(),
		"reconnect preserves the two running assignments without replaying idle sessions")
	for id in ["one", "two", "three", "four"]:
		await _send(village, "idle-e2e-" + id, "session_end", "")
	for attempt in range(40):
		village.tick_game(0.25)
		if village.live_sessions.snapshot().slots.is_empty() and "실제 세션 0개" in village.live_queue_label.text:
			break
		await create_timer(0.05).timeout
	_check(village.live_sessions.snapshot().slots.is_empty() and village.live_queue_label.visible
		and "실제 세션 0개" in village.live_queue_label.text,
		"session end clears live roles and shows the authoritative zero state")
	_check(village.resident_nodes.all(func(actor: Node2D) -> bool: return not actor.session_badge_label.visible),
		"all session badges clear after the last Bridge assignment ends")
	_check(not village.activity_log.any(func(entry): return entry.get("action") == "live"),
		"Bridge transitions create no virtual reward entry")
	var fixture_marker := OS.get_environment("CHIIKAWA_BRIDGE_TOKEN_PATH").get_base_dir().path_join("activate-orca")
	var marker := FileAccess.open(fixture_marker, FileAccess.WRITE)
	_check(marker != null, "the isolated Orca fixture can be activated")
	if marker != null:
		marker.close()
		for attempt in range(80):
			if village.live_sessions.snapshot().records.has("orca:dispatch_one"):
				break
			await create_timer(0.1).timeout
		var records: Dictionary = village.live_sessions.snapshot().records
		var worker: Dictionary = records.get("orca:dispatch_one", {})
		_check(worker.get("lastEvent") == "input_required" and not records.has("orca:dispatch_hidden"),
			"a newly polled Orca worker raises its observed question and excludes other projects")
		_check("dispatch_one" in village.orca_history_view.output.text
			and "dispatch_hidden" not in village.orca_history_view.output.text,
			"new Orca observations arrive in the separate history")
	sent_keys.clear()
	await _finish(village, save_path)


func _send(village: Node, id: String, kind: String, tool: String) -> void:
	var key := "codex:" + id
	var before: int = int(village.live_sessions.records.get(key, {}).get("eventSequence", 0))
	var request := HTTPRequest.new()
	root.add_child(request)
	var token_path := OS.get_environment("CHIIKAWA_BRIDGE_TOKEN_PATH")
	var token := FileAccess.get_file_as_string(token_path).strip_edges()
	var body := JSON.stringify({"provider": "codex", "sessionId": id, "kind": kind, "tool": tool})
	var endpoint := "http://%s/event" % String(village_endpoint())
	var code := request.request(endpoint,
		["Authorization: Bearer " + token, "Content-Type: application/json"],
		HTTPClient.METHOD_POST, body)
	_check(code == OK, "an isolated HTTP event can be sent")
	if code == OK:
		var response: Array = await request.request_completed
		_check(int(response[1]) == 204, "the Bridge accepts the synthetic event")
		# HTTP acceptance and WebSocket delivery can occur in different frames.
		for attempt in range(40):
			if int(village.live_sessions.records.get(key, {}).get("eventSequence", 0)) > before:
				break
			await create_timer(0.05).timeout
		_check(int(village.live_sessions.records.get(key, {}).get("eventSequence", 0)) > before
			and village.live_sessions.records[key].lastEvent == kind, "Bridge delivers " + kind + " for " + id)
	request.queue_free()


func _has_badge(village: Node, key: String, caption: String) -> bool:
	for slot in village.live_requests:
		if village.live_requests[slot].key == key:
			var badge: Label = village.resident_nodes[slot].session_badge_label
			return badge.visible and caption in badge.text
	return false


func _presenting(village: Node, key: String) -> bool:
	for slot in village.live_requests.keys():
		if String(village.live_requests[slot].key) == key and village.resident_states[slot].phase == "live_act":
			return true
	return false


func village_endpoint() -> String:
	return "127.0.0.1:%s" % OS.get_environment("CHIIKAWA_BRIDGE_PORT")


func _finish(village: Node, save_path: String) -> void:
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak", ".cfg"]:
		DirAccess.remove_absolute(save_path + suffix)
	print("IDLE LIVE BRIDGE E2E: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
