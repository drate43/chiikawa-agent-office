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
		"historical Orca workers do not become active visits")
	var presentations: Array[String] = []
	village.live_sessions.control_requested.connect(func(_slot: int, key: String, _state: Dictionary):
		presentations.append(key))
	for id in ["one", "two", "three", "four"]:
		var key: String = "codex:idle-e2e-" + id
		sent_keys.append(key)
		await _send("idle-e2e-" + id, "tool_started", "fileChange")
	for attempt in range(40):
		if village.live_sessions.snapshot().queue.size() == 3:
			break
		await create_timer(0.05).timeout
	_check(village.live_sessions.snapshot().records.size() == 4
		and village.live_sessions.snapshot().slots.size() == 1
		and village.live_sessions.snapshot().queue.size() == 3,
		"four real Bridge events create one visit and three presentation waits")
	_check("4개 진행" in village.live_queue_label.text and "3건" in village.live_queue_label.text,
		"the visible count separates live sessions from screen visits")
	await _send("idle-e2e-four", "approval", "")
	await _send("idle-e2e-three", "input_required", "")
	await _send("idle-e2e-four", "approval", "")
	for attempt in range(40):
		if "승인 필요 1건" in village.live_queue_label.text and "입력 필요 1건" in village.live_queue_label.text:
			break
		await create_timer(0.05).timeout
	_check("승인 필요 1건" in village.live_queue_label.text
		and "입력 필요 1건" in village.live_queue_label.text
		and village.live_sessions.snapshot().queue == [sent_keys[3], sent_keys[2], sent_keys[1]],
		"a queued session's approval and input are immediately visible and prioritized once per key")
	if failures > 0:
		await _finish(village, save_path)
		return
	var first_slot: int = int(village.live_sessions.snapshot().slots.keys()[0])
	var badge: Label = village.resident_nodes[first_slot].session_badge_label
	_check(badge.visible and badge.text.begins_with("AI · Codex"),
		"the assigned resident shows the AI badge on receipt of the Bridge event")
	var other_slot := 1 - first_slot
	var saw_manager := false
	var saw_work := false
	var other_lived := false
	var resolved_approval := false
	var resolved_input := false
	var attention_visited_manager := false
	for step in range(1600):
		var phase: String = String(village.resident_states[first_slot].phase)
		if phase == "live_manager":
			saw_manager = true
		if phase == "live_act":
			saw_work = true
		if int(village.resident_states[other_slot].visits) > 0:
			other_lived = true
		for live_slot in village.live_requests.keys():
			if String(village.live_requests[live_slot].key) in [sent_keys[2], sent_keys[3]] \
					and String(village.resident_states[live_slot].phase).begins_with("live_manager"):
				attention_visited_manager = true
		village.tick_game(0.25)
		if not resolved_approval and _presenting(village, sent_keys[3]):
			_check(_has_badge(village, sent_keys[3], "승인 대기"), "Bridge approval appears on the assigned resident")
			await _send("idle-e2e-four", "session_idle", "")
			resolved_approval = true
			_check(not "승인 필요" in village.live_queue_label.text or "승인 필요 0건" in village.live_queue_label.text,
				"resolved approval clears from the live HUD")
		if not resolved_input and _presenting(village, sent_keys[2]):
			_check(_has_badge(village, sent_keys[2], "입력 대기"), "Bridge input wait appears on the assigned resident")
			await _send("idle-e2e-three", "session_idle", "")
			resolved_input = true
			_check(not "입력 필요" in village.live_queue_label.text or "입력 필요 0건" in village.live_queue_label.text,
				"resolved input clears from the live HUD")
		if presentations.size() == 4 and village.live_sessions.snapshot().slots.is_empty():
			break
	_check(saw_manager and saw_work, "the first confirmed work visits labor armor before the workstation")
	_check(other_lived, "the other resident continues its independent idle life")
	_check(presentations == [sent_keys[0], sent_keys[3], sent_keys[2], sent_keys[1]],
		"Bridge transitions receive four short visits without skipped or duplicate presentations")
	_check(resolved_approval and resolved_input, "both actionable states were resolved after their safe visits")
	_check(not attention_visited_manager, "approval and input visits do not invent labor assignments")
	_check(village.live_sessions.snapshot().records.size() == 4
		and village.live_sessions.snapshot().slots.is_empty()
		and village.live_sessions.snapshot().queue.is_empty(),
		"residents return to life while actual Provider records remain running")
	_check(village.resident_nodes.all(func(actor: Node2D) -> bool: return not actor.session_badge_label.visible),
		"AI badges clear when Bridge presentation leases are returned")
	var provider_reward := false
	for entry in village.activity_log:
		if String(entry.get("action", "")) == "live":
			provider_reward = true
	_check(not provider_reward, "Bridge transitions create no virtual reward entry")
	var shown_before_reconnect := presentations.size()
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
	_check(presentations.size() == shown_before_reconnect
		and village.live_sessions.snapshot().queue.is_empty(),
		"reconnect snapshot does not replay old work visits")
	for id in ["one", "two", "three", "four"]:
		await _send("idle-e2e-" + id, "session_end", "")
	for attempt in range(40):
		village.tick_game(0.25)
		if village.live_sessions.snapshot().slots.is_empty() and "실제 세션 0개" in village.live_queue_label.text:
			break
		await create_timer(0.05).timeout
	_check(village.live_sessions.snapshot().slots.is_empty() and village.live_queue_label.visible
		and "실제 세션 0개" in village.live_queue_label.text,
		"session end clears live roles and shows the authoritative zero state")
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


func _send(id: String, kind: String, tool: String) -> void:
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
	DirAccess.remove_absolute(save_path)
	print("IDLE LIVE BRIDGE E2E: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
