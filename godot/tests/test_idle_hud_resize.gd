extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE HUD RESIZE FAIL: " + message)


func _click(viewport: Viewport, position: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.global_position = position
		event.pressed = pressed
		viewport.push_input(event, true)


func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1440, 810)
	root.add_child(viewport)
	var village := SCENE.instantiate()
	village.save_path = "/private/tmp/idle-hud-resize-%d.json" % OS.get_process_id()
	village.settings_path = village.save_path + ".cfg"
	village.live_bridge_enabled = false
	viewport.add_child(village)
	village.set_process(false)
	await process_frame
	var minimap: Control = village.camera_overlay.minimap
	var desktop_menu_position: Vector2 = village.settings_button.position
	var desktop_minimap_position := minimap.position
	var buttons: Array[Control] = [
		village.album_button, village.journal_button, village.settings_button, village.map_button,
		village.roster_button, village.observation_button, village.live_sessions_button,
		village.restoration_button, village.decor_button,
	]
	for button: Control in village.prop_buttons.values():
		buttons.append(button)
	village.orca_history_view.on_history({"entries": [{
		"source": "orca", "entityType": "run", "runId": "run_fixture",
		"receivedAt": "2026-11-19", "lifecycle": "completed",
	}]})
	var panels: Array[Control] = [
		village.album_panel, village.journal_panel, village.settings_panel, village.roster_panel,
		village.venue_panel, village.decor_panel, village.live_detail_panel, village.orca_history_view,
		village.debug_overlay.help_panel, village.debug_overlay.debug_panel,
	]
	for window_size in [Vector2i(720, 850), Vector2i(1280, 720), Vector2i(640, 640)]:
		viewport.size = window_size
		await process_frame
		var viewport_rect := Rect2(Vector2.ZERO, Vector2(window_size)).grow(0.01)
		var minimap_rect := minimap.get_global_rect()
		_check(viewport_rect.encloses(minimap_rect), "minimap stays in %s" % window_size)
		for button in buttons:
			var button_rect := button.get_global_rect()
			_check(viewport_rect.encloses(button_rect) and not minimap_rect.intersects(button_rect),
				"%s and the minimap are both reachable in %s" % [button.text, window_size])
		for panel in panels:
			panel.show()
			await process_frame
			var panel_rect := panel.get_global_rect()
			_check(viewport_rect.encloses(panel_rect) and not minimap_rect.intersects(panel_rect),
				"%s (%s) and the minimap (%s) fit in %s" % [panel, panel_rect, minimap_rect, window_size])
			panel.hide()

		_click(viewport, village.settings_button.get_global_rect().get_center())
		_check(village.settings_panel.visible, "pressing the settings button opens its panel in %s" % window_size)
		village.settings_panel.hide()
		_click(viewport, village.live_sessions_button.get_global_rect().get_center())
		_check(village.live_detail_panel.visible, "pressing the sessions button opens its panel in %s" % window_size)
		village.live_detail_panel.hide()

		var camera_controller: Node = village.camera_controller
		var camera: Camera2D = camera_controller.camera
		camera_controller.move_to(camera_controller.bounds.position)
		_click(viewport, minimap_rect.get_center())
		_check(camera.global_position.is_equal_approx(camera_controller.bounds.get_center()),
			"pressing the centre of the minimap pans to the world centre in %s" % window_size)

	viewport.size = Vector2i(1440, 810)
	await process_frame
	_check(village.hud.scale == Vector2.ONE and village.settings_button.position == desktop_menu_position
		and minimap.position == desktop_minimap_position
		and village.live_detail_panel.position == Vector2(970, 85),
		"widening the window restores the desktop positions (%s, %s, %s)" % [
			village.settings_button.position, minimap.position, village.live_detail_panel.position])
	for button: Control in [village.observation_button, village.live_sessions_button, village.decor_button] + village.prop_buttons.values():
		_check(button.get_global_rect().position.y >= 740.0,
			"desktop action row leaves the upper building facades clear: %s" % button.text)
	viewport.free()
	print("IDLE HUD RESIZE ", "PASS" if failures == 0 else "%d FAIL" % failures)
	quit(0 if failures == 0 else 1)
