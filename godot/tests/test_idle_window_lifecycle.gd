extends SceneTree

const Scene := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE WINDOW FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-window-test-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := Scene.instantiate()
	village.save_path = save_path
	village.settings_path = save_path + ".cfg"
	village.live_bridge_enabled = false
	root.size = Vector2i(1024, 768)
	root.add_child(village)
	village.set_process(false)
	var lifecycle: Node = village.window_lifecycle
	var original_fps := Engine.max_fps
	_check(lifecycle.current_fps() == 60, "initial active FPS")
	lifecycle.tick(5.0)
	_check(lifecycle.current_fps() == 30, "idle FPS")
	lifecycle.on_input(InputEventKey.new())
	_check(lifecycle.current_fps() == 60, "input restores active FPS")
	village.activity_log.append({"resident": "usagi", "action": "east_walk", "scene_id": "east_visit"})
	village.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(lifecycle.current_fps() == 30, "unfocused FPS")
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session({"key": "codex:test", "provider": "codex", "lifecycle": "running", "lastEvent": "approval", "eventSequence": 1})
	village.tick_game(10.0)
	village.resident_states[0].action = "work"
	village._finish_action(0)
	village.resident_states[0].action = "eat"
	village._finish_action(0)
	village.activity_log.append({"resident": "hachiware", "action": "friend", "scene_id": ""})
	village.activity_log.append({"resident": "usagi", "action": "dwell", "scene_id": ""})
	lifecycle.tick(180.0)
	var before: Dictionary = village.game_snapshot()
	var sessions_before: Dictionary = village.live_sessions.snapshot()
	var exists_before := FileAccess.file_exists(save_path)
	var bytes_before := FileAccess.get_file_as_bytes(save_path) if exists_before else PackedByteArray()
	village.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	var recap: String = village.summary_label.text
	_check(lifecycle.current_fps() == 60, "focus return restores active FPS")
	_check(recap.contains("마을 관찰"), "focus return reports observed game changes")
	_check(recap.contains("치이카와 · 라멘 한 그릇"), "recap uses the latest completed resident and scene")
	_check(not recap.contains("작은 일") and not recap.contains("동쪽 산책"), "recap shows one new scene")
	_check(not recap.contains("하치와레") and not recap.contains("우사기"), "recap skips dwell and incomplete paired records")
	_check(recap.contains("생활 기록 %d건" % (before.activity_log.size() - 1)) \
		and recap.contains("가상 재료 +1 (현재 1)"), "recap counts only records and material changes during the absence")
	_check(village.journal.entry_count() == 0, "recap does not create a journal page for unfocused activity")
	_check(village.compact_hud and village.summary_label.get_line_count() == 3 \
		and village.summary_label.get_visible_line_count() == 3, "recap fits three visible lines in the compact HUD")
	_check(village.game_snapshot() == before, "return does not award or change game state")
	_check(village.live_sessions.snapshot() == sessions_before, "return preserves approval and session queue")
	_check(FileAccess.file_exists(save_path) == exists_before and (not exists_before or FileAccess.get_file_as_bytes(save_path) == bytes_before), "return does not write saves")
	_check(lifecycle.on_focus_changed(true).is_empty(), "duplicate focus does not repeat summary")
	lifecycle.on_focus_changed(false)
	village.resident_states[0].action = "eat"
	village._finish_action(0)
	lifecycle.tick(179.0)
	_check(lifecycle.on_focus_changed(true).is_empty(), "short absence does not show a recap")
	lifecycle.on_focus_changed(false)
	lifecycle.tick(180.0)
	_check(lifecycle.on_focus_changed(true).is_empty(), "old records do not cause a new recap")
	village.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	village.resident_states[0].action = "work"
	village._finish_action(0)
	village.resident_states[0].action = "river_lookout"
	village._finish_action(0)
	lifecycle.tick(180.0)
	village.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_check(village.summary_label.text.contains("치이카와 · 동쪽 산책터에서 강을 바라봐요"), "recap uses the full activity cue for visits without a scene")
	_check(village.summary_label.get_visible_line_count() == village.summary_label.get_line_count(),
		"compact HUD displays the full visit recap")
	village.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	for id in ["usagi", "chiikawa", "hachiware", "chiikawa"]:
		village.activity_log.append({"resident": id, "action": "eat", "scene_id": ""})
	lifecycle.tick(240.0)
	village.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	village.game_seconds += 10
	village._refresh_ui()
	village._toggle_journal()
	var digest: String = village.journal_contents.text
	_check(not village.summary_label.visible and "자리를 비운 동안 · 4분" in digest, "latest return survives the short HUD summary")
	_check(digest.count("치이카와") == 1 and "하치와레" in digest and "우사기" in digest,
		"digest shows distinct residents and excludes previous intervals")
	_check(village.journal.entry_count() == 0 and "codex:test" not in digest, "the digest never writes unobserved scenes or real work")
	village.journal_date_filter.add_item("2001-01-01")
	village.journal_date_filter.select(1)
	village._refresh_journal_panel()
	_check("자리를 비운 동안" not in village.journal_contents.text, "a past date never shows the recent digest")
	_check(Engine.max_fps == original_fps, "headless does not change process FPS")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(save_path + ".bak")
	if failures == 0:
		print("IDLE WINDOW LIFECYCLE PASS")
	quit(1 if failures else 0)
