extends SceneTree

const CAPTURE := "res://../docs/images/captures/agents/live/current-codex-claude-village.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		_fail("Live session preview requires GUI")
		return
	var key := OS.get_environment("CHIIKAWA_LIVE_SESSION_KEY")
	if key.is_empty():
		_fail("CHIIKAWA_LIVE_SESSION_KEY is required")
		return
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline and not world.live_sessions.has(key):
		await create_timer(0.25).timeout
	if not world.live_bridge.was_open or not world.live_sessions.has(key):
		_fail("Authenticated Bridge session did not receive an actor")
		return
	var index: int = world.live_sessions[key]
	if world.registry.records[key].get("provider") != "codex":
		_fail("The requested live session is not Codex")
		return
	world.input_router.select_agent(index)
	world.monitor_panel.show_agent(key)
	if world.monitor_panel.detail_view.detail.text.find("구분: codex") == -1:
		_fail("Actual Codex detail was not shown")
		return
	await create_timer(0.5).timeout
	RenderingServer.force_draw()
	var path := ProjectSettings.globalize_path(CAPTURE)
	if root.get_texture().get_image().save_png(path) != OK:
		_fail("GUI capture failed")
		return
	print("LIVE GUI PASS: %s actor=%d orca_connection=%s capture=%s" % [key, index, world.monitor_panel.filters.orca_connection, path])
	quit(0)


func _fail(message: String) -> void:
	push_error("LIVE GUI FAIL: " + message)
	quit(1)
