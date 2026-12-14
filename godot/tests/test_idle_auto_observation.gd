extends "res://tests/test_idle_live_queue_world.gd"


func _run() -> void:
	var village := SCENE.instantiate()
	village.save_path = "/private/tmp/idle-quiet-%d.json" % OS.get_process_id()
	village.settings_path = village.save_path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var lifecycle: Node = village.window_lifecycle
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.on_session(_record("pending", 1, "input_required"))
	var stored: Dictionary = village.game_snapshot()
	village.settings_panel.show()
	lifecycle.tick(60)
	_check(not village.observation_mode and village.settings_panel.visible, "do not close an open panel")
	village.settings_panel.hide()
	lifecycle.on_input(InputEventMouseMotion.new())
	lifecycle.tick(44)
	_check(not village.observation_mode, "leave controls during a short pause")
	lifecycle.tick(1)
	_check(village.observation_mode and not village.album_button.visible, "quiet village after inactivity")
	_check(village.live_attention_button.is_visible_in_tree() and village.live_sessions_button.visible, "real requests stay reachable")
	lifecycle.on_input(InputEventMouseMotion.new())
	_check(not village.observation_mode and village.album_button.visible, "restore without a click")
	lifecycle.on_focus_changed(false)
	lifecycle.tick(8)
	_check(village.observation_mode, "fold while the user works in another window")
	lifecycle.on_focus_changed(true)
	_check(not village.observation_mode, "restore on return")
	village._toggle_observation_mode()
	lifecycle.on_focus_changed(false)
	lifecycle.tick(200)
	lifecycle.on_focus_changed(true)
	_check(village.observation_mode, "preserve manual H")
	village._toggle_observation_mode()
	village._toggle_settings()
	village.settings_quiet.button_pressed = false
	village.settings_panel.hide()
	lifecycle.tick(60)
	_check(not village.observation_mode, "observation can be disabled in settings")
	_check(village.game_snapshot() == stored, "display changes never change the simulation")
	village.queue_free()
	await process_frame
	if failures == 0:
		print("IDLE AUTO OBSERVATION PASS")
	quit(1 if failures else 0)
