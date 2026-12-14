extends "res://tests/test_idle_live_queue_world.gd"


func _click_status(village: Node) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = village.live_queue_label.get_global_rect().get_center()
		event.global_position = event.position
		root.push_input(event, true)


func _run() -> void:
	root.size = Vector2i(1024, 768)
	var village := SCENE.instantiate()
	village.save_path = "/private/tmp/idle-live-attention-%d.json" % OS.get_process_id()
	village.settings_path = village.save_path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var live: Node = village.live_sessions
	live.on_connection(true)
	live.on_snapshot([])
	live.on_session(_record("a-working", 1))
	village._open_live_sessions()
	village.live_session_search.text = "a-working"
	village.live_status_filter.select(1)
	village.live_detail_panel.hide()
	village.settings.connection_status_visible = false
	if not village.observation_mode:
		village._toggle_observation_mode()
	live.on_session(_record("z-request", 1, "approval"))
	await process_frame
	_check(village.live_queue_label.visible and village.live_attention_button.is_visible_in_tree(), "attention is reachable in observation mode")
	var before: Dictionary = live.snapshot()
	var game: Dictionary = village.game_snapshot()
	_click_status(village)
	_check(village.live_detail_panel.visible and village.selected_session_key == "codex:z-request", "the alert opens the pending session even with an older selection")
	_check(village.live_session_search.text.is_empty() and village.live_status_filter.selected == 0, "old filters cannot hide the request")
	_check(before == live.snapshot() and game == village.game_snapshot(), "opening the alert never answers a request or spends village resources")
	village.live_detail_panel.hide()
	live.on_session(_record("z-request", 2))
	_check(not village.live_attention_button.visible, "no invisible click target after resuming work")
	live.on_session(_record("z-input", 1, "input_required"))
	await process_frame
	_click_status(village)
	_check(village.selected_session_key == "codex:z-input", "input requests use the same shortcut")
	village.live_detail_panel.hide()
	live.on_connection(false)
	village._open_pending_session()
	_check(not village.live_attention_button.visible and not village.live_detail_panel.visible, "disconnect removes stale shortcuts")
	village.queue_free()
	await process_frame
	if failures == 0:
		print("IDLE LIVE ATTENTION PASS")
	quit(1 if failures else 0)
