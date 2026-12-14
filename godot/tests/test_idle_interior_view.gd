extends SceneTree

const VILLAGE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func _click(viewport: Viewport, at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = down
		viewport.push_input(event, true)


func _key(viewport: Viewport, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	viewport.push_input(event, true)


func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1440, 810)
	root.add_child(viewport)
	var world := VILLAGE.instantiate()
	world.save_path = "/tmp/idle-interior-%d.json" % OS.get_process_id()
	world.settings_path = world.save_path + ".cfg"
	world.live_bridge_enabled = false
	viewport.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	# Only a rendered house should intercept a click at a resident's home coordinate.
	for resident: Dictionary in world.content.residents:
		_check(world._home_contains(resident, world._point(resident.home)) == resident.has("home_visual"),
			"%s uses the visible home artwork" % resident.id)
	for spot in [Vector2(900, 291), Vector2(907, 510), Vector2(1096, 665), Vector2(985, 144)]:
		_click(viewport, viewport.canvas_transform * spot)
		_check(not world.venue_panel.visible, "bare ground stays outdoors at %s" % spot)
	var actor: Node2D = world.resident_nodes[0]
	var state: Dictionary = world.resident_states[0]
	world.environment_elapsed_offset = 560
	state.action = "home"
	state.phase = "travel"
	state.route = PackedVector2Array([actor.position])
	state.route_index = 0
	world._tick_resident(0, 0.25)
	var door: Vector2 = world._point(world.content.residents[0].home)
	world.camera_controller.move_to(door)
	var camera: Camera2D = world.camera_controller.camera
	camera.force_update_scroll()
	await process_frame
	_click(viewport, viewport.canvas_transform * door)
	_check(world.venue_panel.visible and world.venue_selector.selected == 1, "Home door opens its room")
	_check(world.venue_actors.size() == 1 and world.venue_actors[0].animation == actor.sleep_animation(), "Night arrival lies down inside")
	for window_size in [Vector2i(800, 500), Vector2i(640, 640), Vector2i(1440, 810)]:
		viewport.size = window_size
		for i in 3: await process_frame
		var bounds := Rect2(Vector2.ZERO, Vector2(window_size)).grow(0.1)
		var image_rect: Rect2 = world.venue_image.get_global_rect()
		_check(bounds.encloses(image_rect) and image_rect.size.x > 500, "Full room fits %s" % window_size)
		var note: Label = world.venue_actors[0].get_node("RoomMessage")
		_check(note.visible and note.text == actor.cue_label.text and image_rect.encloses(note.get_global_rect()), "Life cue fits above sleeper")
	_click(viewport, world.venue_panel.details_button.get_global_rect().get_center())
	_check(world.venue_panel.details.visible, "Request details open")
	var camera_position := camera.global_position
	var camera_zoom := camera.zoom
	_key(viewport, KEY_ESCAPE)
	_check(not world.venue_panel.visible and not world.venue_panel.details.visible, "Escape returns to the map")
	_check(camera_position == camera.global_position and camera_zoom == camera.zoom, "Room exit preserves camera")
	var counter: Vector2 = world._point(world.content.activities.eat.goal)
	world.camera_controller.move_to(counter)
	camera.force_update_scroll()
	await process_frame
	_click(viewport, viewport.canvas_transform * counter)
	_check(world.venue_panel.visible and world.venue_selector.selected == 0, "Ramen entrance opens correct venue")
	_click(viewport, world.venue_panel.close_button.get_global_rect().get_center())
	_check(not world.venue_panel.visible, "Return button responds to pointer")
	# Reproduce a face behind the bottom-left decor button in a manually framed view.
	world.venue_visits.cancel("chiikawa")
	actor.show()
	var button_rect: Rect2 = world.decor_button.get_global_rect()
	var face_offset: Vector2 = actor.sprite_bounds().get_center() - actor.position
	actor.position = viewport.canvas_transform.affine_inverse() * button_rect.get_center() - face_offset
	_check(button_rect.has_point(viewport.canvas_transform * actor.sprite_bounds().get_center()), "Decor HUD covers resident in fixture")
	camera_position = camera.global_position
	_key(viewport, KEY_H)
	_check(not world.decor_button.visible and camera.global_position == camera_position, "Observation mode uncovers face without moving camera")
	_key(viewport, KEY_H)
	_check(world.decor_button.visible, "Returning restores the decor button")
	state.action = "home"
	state.phase = "travel"
	state.route = PackedVector2Array([actor.position])
	state.route_index = 0
	world._tick_resident(0, 0.25)
	world.venue_selector.select(1)
	world._open_venue_panel()
	world.live_sessions.on_connection(true)
	world.live_sessions.on_snapshot([])
	world.live_sessions.on_session({"key": "codex:room-fixture", "provider": "codex",
		"sessionId": "room-fixture", "eventSequence": 1, "lastEvent": "turn_started",
		"lifecycle": "running", "currentActivity": "coding", "connected": true,
		"taskProgress": {"startedAt": 1}})
	_check(world.venue_actors.is_empty() and not world.venue_visits.snapshot().has("chiikawa"),
		"A provider assignment ends the visit and clears the indoor cue")
	_check(actor.visible and actor.session_badge_label.visible and "AI · Codex" in actor.session_badge_label.text,
		"Assigned resident carries the provider badge back outside")
	var save_path: String = world.save_path
	viewport.free()
	for suffix in ["", ".tmp", ".bak", ".cfg"]:
		DirAccess.remove_absolute(save_path + suffix)
	print("IDLE INTERIOR VIEW ", "PASS" if failures == 0 else "%d FAIL" % failures)
	quit(0 if failures == 0 else 1)
