extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/live-rest-roam-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.set_process(false)
	world.cast.set_process(false)
	for frame in range(6):
		await physics_frame
	var original_records: Dictionary = world.registry.records.duplicate(true)
	var actor = world.agents[0]
	world.cast.stop_waiting_roam(0)
	world.controllers[0].clear_assignment()
	actor.position = world.ZONE_INFO.rest.leisurePoints[0]
	actor.controlled = false
	world.cast.waiting_roam[0] = {"moving": true, "clearing": true, "pause": 0.0}
	world.cast._process(0.0)
	var pause: float = world.cast.waiting_roam[0].pause
	if pause < 4.0 or pause > 7.0:
		return _fail("Live rest pause not bounded: %s" % pause)
	world.cast._process(pause + 0.01)
	if actor.route.is_empty():
		return _fail("Rest visitor did not resume a walking route")
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280, 720)
		world.camera.position = actor.position + Vector2(100, 30)
		world.camera.zoom = Vector2.ONE * 1.3
		world.camera.reset_smoothing()
		world.camera.force_update_scroll()
		main.get_node("CanvasLayer").hide()
		await _capture("before")
	var origin: Vector2 = actor.position
	for frame in range(120):
		await physics_frame
	await _capture("after")
	if actor.position.distance_to(origin) < 20.0:
		return _fail("Rest visitor did not actually walk: %s -> %s" % [origin, actor.position])
	world.cast.stop_waiting_roam(0)
	actor.position = world.ZONE_INFO.hamlet.leisurePoints[0]
	world.cast.waiting_roam[0] = {"moving": true, "clearing": true, "pause": 0.0}
	world.cast._process(0.0)
	var other_pause: float = world.cast.waiting_roam[0].pause
	if other_pause < 6.0 or other_pause > 10.0:
		return _fail("Other Live clearing pause not bounded to 6-10 s: %s" % other_pause)
	world.cast.waiting_roam[0] = {"moving": true, "clearing": true, "pause": 0.0}
	world.live_mode = 1
	world.cast._process(0.0)
	world.live_mode = 0
	if world.cast.waiting_roam[0].pause < 12.0:
		return _fail("Mock clearing duration changed")
	world.cast.stop_waiting_roam(0)
	if world.registry.records != original_records:
		return _fail("Roaming changed observed session records")
	print("LIVE REST ROAM PASS: 4-7 second Live rest pause, 6-10 second other Live clearings, physical walk resumes, Mock clearings keep long pauses, registry unchanged")
	main.free()
	quit(0)
func _fail(message: String) -> void:
	push_error("LIVE REST ROAM FAIL: " + message)
	quit(1)

func _capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("/private/tmp/live_rest_roam_%s.png" % label)
