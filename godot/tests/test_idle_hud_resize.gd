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


func _check_village_view(viewport: Viewport, village: Node) -> void:
	var camera: Camera2D = village.camera_controller.camera
	camera.force_update_scroll()
	var screen := viewport.get_visible_rect()
	var action_row: float = village.decor_button.get_global_rect().position.y
	for slot: Array in village.content.activities.work.visual_slots:
		var foot: Vector2 = viewport.canvas_transform * village._point(slot)
		_check(screen.has_point(foot) and foot.y + 5.0 < action_row, "even the rear work slot %s remains clear of the bottom controls" % [slot])
	for label: Label in village.expanded_map_labels.get_children():
		if label.visible:
			var rect := viewport.canvas_transform * Rect2(label.position, label.size)
			_check(screen.encloses(rect), "a district name cannot be cut off: %s" % label.name)


func _check_sightlines(viewport: Viewport, village: Node) -> void:
	village._layout_resident_labels()
	_check_village_view(viewport, village)
	var actor: Node2D = village.resident_nodes[0]
	var old_position := actor.position
	actor.show_cue("손수 만든 잠옷을 보러 가요")
	actor.place_safe_labels(0)
	var neighbor: Node2D = village.resident_nodes[1]
	var previous := neighbor.position
	var shown := neighbor.visible
	neighbor.show()
	# The old coordinate is inside the ramen facade. Intersect a walking resident on the open road.
	neighbor.position = Vector2(710, 410)
	var body: Rect2 = neighbor.sprite_bounds()
	actor.position = body.get_center() - actor.cue_label.get_rect().get_center()
	_check(actor.label_rects().any(func(rect: Rect2) -> bool: return rect.intersects(body)), "fixture covers the neighbor before layout")
	village._layout_resident_labels()
	_check(not actor.label_rects().is_empty() and not actor.label_rects().any(func(rect: Rect2) -> bool: return rect.intersects(body)), "name stays clear of the passer")
	neighbor.position = previous
	neighbor.visible = shown
	_check(absf(actor.safe_label_offset) <= 42.0, "a visitor's name stays near its own body")
	actor.position = Vector2(-400, -400)
	actor.set_session_badge("승인 대기")
	village._layout_resident_labels()
	_check(actor.label_rects().is_empty() and actor.session_badge_label.text == "승인 대기", "offscreen session keeps its text but cannot leak into the viewport")
	actor.set_session_badge("")
	actor.position = old_position
	village._layout_resident_labels()
	actor.show_cue("")
	village.camera_controller.frame_area(Rect2(1545, 0, 1000, 550))
	village.camera_controller.camera.force_update_scroll()
	village._refresh_ui()
	_check(not village.restoration_label.visible and not village.restoration_button.visible, "the locked shade prompt does not cover the distant river")
	_click(viewport, village.map_button.get_global_rect().get_center())
	village.camera_controller.camera.force_update_scroll()
	village._refresh_ui()
	village._layout_resident_labels()
	_check(village.restoration_label.visible and village.restoration_button.visible, "centering restores the shade instructions")
	_check_village_view(viewport, village)


func _check_following_labels(village: Node) -> void:
	var first: Node2D = village.resident_nodes[0]
	var second: Node2D = village.resident_nodes[1]
	for actor: Node2D in village.resident_nodes:
		actor.visible = actor == first or actor == second
	first.position = Vector2(480, 490)
	second.position = Vector2(820, 490)
	for actor: Node2D in [first, second]:
		actor.play_action("walk", Vector2.RIGHT)
		actor.show_cue("일감 표를 고르러 가요")
	var lane := Vector2(74, -33)
	first.place_safe_labels(0)
	var start: Vector2 = first.name_label.position
	first.set_walking_lane(lane)
	_check(first.name_label.position.is_equal_approx(start + lane), "the name follows the visible foot during a pass")
	village.camera_controller.frame_area(Rect2(180, 100, 1010, 580))
	village.camera_controller.camera.force_update_scroll()
	village._layout_resident_labels()
	var bubbles := 0
	for actor: Node2D in [first, second]:
		_check(actor.name_label.self_modulate.a > 0.0, "both residents keep their names")
		_check(actor.cue_label.visible and actor.cue_label.text == "일감 표를 고르러 가요", "underlying speech and timer survive")
		bubbles += int(actor.cue_label.self_modulate.a > 0.0)
	_check(bubbles == 1, "only one copy of the shared errand is drawn")
	first.hide()
	village._layout_resident_labels()
	_check(second.cue_label.self_modulate.a > 0.0, "the second cue returns after the first resident leaves")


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
	_check_sightlines(viewport, village)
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
	for window_size in [Vector2i(706, 401), Vector2i(720, 406), Vector2i(720, 850), Vector2i(1280, 720), Vector2i(640, 640)]:
		viewport.size = window_size
		await process_frame
		var viewport_rect := Rect2(Vector2.ZERO, Vector2(window_size)).grow(0.01)
		var minimap_rect := minimap.get_global_rect()
		if window_size.x >= 1.75 * window_size.y:
			_check(village.album_button.get_global_rect().end.y < 0.08 * window_size.y
				and village.observation_button.get_global_rect().position.y > 0.90 * window_size.y,
				"landscape menus clear the cave and market road in %s" % window_size)
		elif window_size.x <= window_size.y:
			_check(village.compact_hud, "square and portrait layouts retain the compact menu")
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

		_click(viewport, village.album_button.get_global_rect().get_center())
		await process_frame
		_check(village.album_panel.visible and not village.album_panel.get_global_rect().intersects(
			village.album_button.get_global_rect()), "album leaves the menu accessible in %s" % window_size)
		_click(viewport, village.guide._tabs.get_child(1).get_global_rect().get_center())
		await process_frame
		var close_rect: Rect2 = village.guide.close_button.get_global_rect()
		_check(village.guide.page == 1 and village.album_panel.get_global_rect().encloses(close_rect),
			"resident gestures fit beside the close button in %s" % window_size)
		_click(viewport, close_rect.get_center())
		_check(not village.album_panel.visible and not village.guide._entries.is_processing(),
			"closing the album stops the preview in %s" % window_size)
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
		and village.live_detail_panel.position.y == 85 and not village.live_detail_panel.get_global_rect().intersects(minimap.get_global_rect().grow(10)),
		"widening the window restores the desktop positions (%s, %s, %s)" % [
			village.settings_button.position, minimap.position, village.live_detail_panel.position])
	for button: Control in [village.observation_button, village.live_sessions_button, village.decor_button] + village.prop_buttons.values():
		_check(button.get_global_rect().position.y >= 740.0,
			"desktop action row leaves the upper building facades clear: %s" % button.text)
	_check_following_labels(village)
	viewport.free()
	print("IDLE HUD RESIZE ", "PASS" if failures == 0 else "%d FAIL" % failures)
	quit(0 if failures == 0 else 1)
