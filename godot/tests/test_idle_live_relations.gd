extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("IDLE LIVE RELATIONS FAIL: " + message)


func _record(provider: String, session: String, agent: Variant, parent: Variant) -> Dictionary:
	return {"provider": provider, "sessionId": session, "agentId": agent,
		"parentAgentId": parent, "lifecycle": "completed", "lastEvent": "turn_completed",
		"connected": true, "eventSequence": 1}


func _run() -> void:
	var village := SCENE.instantiate()
	village.save_path = "/private/tmp/idle-live-relations-%d.json" % OS.get_process_id()
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.live_sessions.records = {
		"codex:a-decoy": _record("codex", "parent-agent", "other-agent", null),
		"codex:z-parent": _record("codex", "parent-session", "parent-agent", null),
		"codex:child": _record("codex", "child-session", "child-agent", "parent-agent"),
		"claude:parent": _record("claude", "parent-session", "parent-agent", null),
	}
	village.selected_session_key = "codex:child"
	_check(village._related_session_key(true) == "codex:z-parent",
		"a different session ID cannot impersonate the confirmed parent agent")
	village.selected_session_key = "codex:a-decoy"
	_check(village._related_session_key(false).is_empty(),
		"a session ID collision cannot claim another agent's child")
	village.selected_session_key = "claude:parent"
	_check(village._related_session_key(false).is_empty(), "relations never cross providers")
	village.selected_session_key = "codex:child"
	village.live_sessions.records.erase("codex:z-parent")
	_check(village._related_session_key(true).is_empty(), "missing parent stays unavailable")
	village.live_sessions.records = {
		"claude:main": _record("claude", "main", null, null),
		"claude:main:worker": _record("claude", "main:worker", "worker", "main"),
	}
	village.selected_session_key = "claude:main:worker"
	_check(village._related_session_key(true) == "claude:main",
		"the Bridge root-session fallback works when agentId is absent")
	village.live_detail_panel.show()
	village.live_history_limit = 20
	village.live_session_search.text = "hidden by filter"
	var materials: int = village.materials
	var journal_before: int = village.journal.entry_count()
	village._select_related_session(true)
	_check(village.selected_session_key == "claude:main" and village.live_history_limit == 5,
		"parent navigation resets history display to the new selection")
	_check(village.live_session_search.text.is_empty() and village.live_session_list.item_count == 2,
		"related navigation exposes the chosen record without changing source data")
	village.live_history_limit = 20
	village._select_related_session(false)
	_check(village.selected_session_key == "claude:main:worker" and village.live_history_limit == 5,
		"child navigation resets history display too")
	_check(village.materials == materials and village.journal.entry_count() == journal_before
		and village.live_requests.is_empty(), "relation browsing never grants rewards or creates assignments")
	var save_path: String = village.save_path
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE LIVE RELATIONS: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
