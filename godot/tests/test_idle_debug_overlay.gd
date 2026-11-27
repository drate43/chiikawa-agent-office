extends SceneTree

const Scene := preload("res://scenes/idle_village.tscn")
const Overlay := preload("res://scripts/idle_game/idle_debug_overlay.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE DEBUG FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-debug-test-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := Scene.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	var overlay := Overlay.new()
	village.get_node("UI").add_child(overlay)
	overlay.configure(village)
	_check(not overlay.help_panel.visible and not overlay.debug_panel.visible, "panels start closed")
	overlay.toggle_help()
	_check(overlay.help_panel.visible, "help opens")
	overlay.toggle_help()
	_check(not overlay.help_panel.visible, "help closes")
	var sessions = village.live_sessions
	sessions.on_connection(true)
	sessions.on_snapshot([])
	sessions.on_session({"key": "codex:test", "provider": "codex", "lifecycle": "running", "currentActivity": "coding", "lastEvent": "approval", "lastEventAt": 1, "eventSequence": 1, "rawPrompt": "SECRET_PROMPT", "command": "SECRET_COMMAND", "output": "SECRET_OUTPUT"})
	var before: Dictionary = village.game_snapshot()
	overlay.toggle_debug()
	var content: String = overlay.debug_text.text
	_check(overlay.debug_panel.visible, "debug opens")
	_check(content.contains("[실제 Provider 수신]") and content.contains("[가상 게임 연출]") and content.contains("codex") and content.contains("가상 재료"), "real and virtual sources are separated")
	_check(content.contains("approval") and content.contains("coding"), "history metadata appears")
	_check(not content.contains("SECRET_"), "raw prompt, command and output never appear")
	sessions.on_session({"key": "codex:test", "provider": "codex", "lifecycle": "completed", "currentActivity": "testing", "lastEvent": "turn_completed", "lastEventAt": 2, "eventSequence": 2})
	overlay.refresh()
	_check(overlay.debug_text.text.contains("turn_completed") and overlay.debug_text.text.contains("testing"), "refresh reads updated state")
	overlay.toggle_debug()
	_check(not overlay.debug_panel.visible, "debug closes")
	_check(village.game_snapshot() == before and not FileAccess.file_exists(save_path), "overlay does not alter game state or save")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	if failures == 0:
		print("IDLE DEBUG OVERLAY PASS")
	quit(1 if failures else 0)
