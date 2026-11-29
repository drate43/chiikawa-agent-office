extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const CLAUDE_KEY := "claude:provider-ingestion-claude"
const CODEX_KEY := "codex:11111111-2222-4333-8444-555555555555"
var checks: Array[Dictionary] = []
var received: Array[Dictionary] = []
var badges: Dictionary = {}
var temporary := ""
var village: Node
var progress: Array


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks.append({"ok": ok, "message": message})
	if not ok:
		push_error("PROVIDER INGESTION FAIL: " + message)


func _wait(predicate: Callable, attempts: int = 100) -> bool:
	for attempt in attempts:
		if predicate.call():
			return true
		await create_timer(0.05).timeout
	return predicate.call()


func _request(stage: String, key: String, event: String) -> bool:
	var count := received.size()
	var file := FileAccess.open(temporary.path_join("request"), FileAccess.WRITE)
	file.store_string(stage)
	file.close()
	var seen: bool = await _wait(func():
		return received.slice(count).any(func(row): return row.key == key and row.event == event))
	_check(seen, stage + " arrives from raw Provider ingestion through WebSocket as " + event)
	if seen:
		village.selected_session_key = key
		village._refresh_live_detail()
		var visible_text: String = str(village.live_sessions.snapshot()) + village.live_detail_contents.text + village.live_queue_label.text
		visible_text += village._selected_session_copy_text()
		for actor in village.resident_nodes:
			visible_text += actor.cue_label.text + actor.session_badge_label.text
		_check(not "SYNTHETIC_PRIVATE_BODY_INGESTION" in visible_text and not "/synthetic-private-input/" in visible_text,
			stage + " exposes no raw prompt, tool input or transcript path in records/detail/HUD/copy/cues/badges")
	return seen


func _check_badge(stage: String, key: String, expected: String, expected_color: Color) -> void:
	for slot in village.live_requests:
		if village.live_requests[slot].key != key:
			continue
		var badge: Label = village.resident_nodes[slot].session_badge_label
		var background: StyleBoxFlat = badge.get_theme_stylebox("normal")
		badges[stage] = {"text": badge.text, "visible": badge.visible, "rgb": background.bg_color.to_html(false)}
		_check(badge.visible and expected in badge.text and background.bg_color.is_equal_approx(expected_color),
			stage + " shows the expected resident badge and background")
		return
	_check(false, stage + " needs an assigned resident badge")


func _live_tick() -> void:
	village.game_seconds += 0.1
	village.live_sessions.tick(0.1)
	for slot in village.live_requests.keys():
		village._tick_resident(int(slot), 0.1)


func _reach_work(key: String) -> bool:
	var seen := false
	var working_slot := -1
	for step in 1000:
		for slot in village.live_requests:
			if village.live_requests[slot].key == key and village.resident_states[slot].phase == "live_act":
				seen = true
				working_slot = int(slot)
		if seen:
			break
		_live_tick()
	_check(seen, key + " physically reaches its real work presentation")
	if seen:
		var cue: String = village.resident_nodes[working_slot].cue_label.text
		var estimated: bool = village.live_sessions.records[key].get("activitySource", {}).get("confidence", "") == "heuristic"
		_check("코드 작성" in cue and ("추정" in cue) == estimated,
			key + " assigned world actor's speech shows coding and its actual confidence label")
	return seen


func _return_to_life(key: String) -> void:
	for step in 1000:
		if village.live_requests.is_empty() and village.live_sessions.slots.is_empty():
			break
		_live_tick()
	_check(village.live_requests.is_empty() and village.live_releases.is_empty() and village.live_sessions.slots.is_empty(), key + " releases presentation ownership and returns to life")
	_check([village.materials, village.discovered_scenes, village.journal.entry_count()] == progress,
		key + " actual task/terminal facts do not grant virtual materials, album or diary completion")


func _run() -> void:
	temporary = OS.get_environment("CHIIKAWA_PROVIDER_E2E_DIR")
	if temporary.is_empty():
		push_error("Run through tools/test_idle_provider_ingestion_e2e.mjs for isolated inputs")
		quit(1)
		return
	village = SCENE.instantiate()
	village.save_path = temporary.path_join("game-save.json")
	village.settings_path = temporary.path_join("settings.cfg")
	root.add_child(village)
	village.set_process(false)
	village.set_physics_process(false)
	for state in village.resident_states:
		state.phase = "dwell"
		state.remaining = 10000.0
	progress = [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]
	village.live_sessions.records_changed.connect(func():
		for record in village.live_sessions.records.values():
			var row := {"key": record.key, "event": record.get("lastEvent", ""), "sequence": record.get("eventSequence", 0)}
			if not received.has(row):
				received.append(row))
	var connected: bool = await _wait(func(): return village.live_bridge.was_open and not village.live_sessions.awaiting_snapshot)
	_check(connected and village.live_sessions.records.is_empty(), "isolated Bridge begins with empty authoritative snapshot")
	if connected:
		if await _request("claude_work", CLAUDE_KEY, "tool_started"):
			_check(village.live_sessions.records[CLAUDE_KEY].currentActivity == "coding", "Claude Edit hook is classified as actual coding")
			if not _reach_work(CLAUDE_KEY):
				_finish()
				return
		if await _request("claude_approval", CLAUDE_KEY, "approval"):
			_check_badge("claude_approval", CLAUDE_KEY, "승인 대기", Color("#643600"))
			_check("승인 필요" in village.live_queue_label.text, "raw PermissionRequest appears in actionable approval HUD")
		if await _request("claude_after_approval", CLAUDE_KEY, "tool_started"):
			_check_badge("claude_after_approval", CLAUDE_KEY, "코드 작성", Color("#143c65"))
		if await _request("claude_input", CLAUDE_KEY, "input_required"):
			_check_badge("claude_input", CLAUDE_KEY, "입력 대기", Color("#55255e"))
			_check("입력 필요" in village.live_queue_label.text, "raw AskUserQuestion is input waiting, not permission approval")
		if await _request("claude_resume", CLAUDE_KEY, "tool_started"):
			_check_badge("claude_resume", CLAUDE_KEY, "Claude", Color("#143c65"))
		if await _request("claude_failed", CLAUDE_KEY, "tool_failed"):
			var record: Dictionary = village.live_sessions.records[CLAUDE_KEY]
			_check(record.get("testResult") == "failed" and record.lifecycle == "running", "failed tool is shown as test failure without inventing terminal task failure")
		await _request("claude_completed", CLAUDE_KEY, "turn_completed")
		_return_to_life(CLAUDE_KEY)
		if await _request("codex_work", CODEX_KEY, "tool_started"):
			var record: Dictionary = village.live_sessions.records[CODEX_KEY]
			_check(record.currentActivity == "coding" and record.activitySource.confidence == "heuristic", "raw rollout work preserves its heuristic observation confidence")
			if not _reach_work(CODEX_KEY):
				_finish()
				return
		if await _request("codex_input", CODEX_KEY, "input_required"):
			_check_badge("codex_input", CODEX_KEY, "입력 대기", Color("#55255e"))
			_check("입력 필요" in village.live_queue_label.text, "raw request_user_input is shown as input waiting")
		if await _request("codex_after_input", CODEX_KEY, "tool_started"):
			_check_badge("codex_after_input", CODEX_KEY, "코드 작성", Color("#143c65"))
		if await _request("codex_approval", CODEX_KEY, "approval"):
			_check_badge("codex_approval", CODEX_KEY, "승인 대기", Color("#643600"))
			_check("승인 필요" in village.live_queue_label.text, "raw request_approval is independently shown as permission approval")
		if await _request("codex_resume", CODEX_KEY, "tool_started"):
			_check_badge("codex_resume", CODEX_KEY, "Codex", Color("#143c65"))
		await _request("codex_completed", CODEX_KEY, "turn_completed")
		_check(await _wait(func(): return village.live_sessions.records[CODEX_KEY].lastEvent == "session_end", 400),
			"unregistered rollout completion also emits its observed session end")
		_return_to_life(CODEX_KEY)
		await _request("codex_second", CODEX_KEY, "tool_started")
		if not _reach_work(CODEX_KEY):
			_finish()
			return
		if await _request("codex_cancel_wait", CODEX_KEY, "approval"):
			_check_badge("codex_cancel_wait", CODEX_KEY, "승인 대기", Color("#643600"))
		await _request("codex_interrupted", CODEX_KEY, "turn_interrupted")
		await _wait(func(): return village.live_sessions.records[CODEX_KEY].lastEvent == "session_end")
		_return_to_life(CODEX_KEY)
	_finish()


func _finish() -> void:
	var failures := checks.filter(func(row): return not row.ok)
	var report := FileAccess.open(temporary.path_join("result.json"), FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "badges": badges, "received": received, "scope": "real scene with idle actors held for deterministic Provider-only reward isolation; actual work routes and lifecycle ticks"}, "\t"))
	report.close()
	village.free()
	print("IDLE PROVIDER INGESTION E2E: %s (%d/%d checks)" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size()])
	quit(0 if failures.is_empty() else 1)
