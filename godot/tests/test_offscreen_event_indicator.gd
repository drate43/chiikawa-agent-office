extends SceneTree


func _initialize() -> void:
	OS.set_environment("CHIIKAWA_BRIDGE_PORT", "18797")
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	world.set_process(false)
	var actor: Node2D = world.agents[0]
	actor.global_position = Vector2(180, 180)
	world.camera.zoom = Vector2.ONE * 1.55
	world.camera.global_position = world.world_size - Vector2i(180, 180)
	world.world_events.active = {"id": "indicator_fixture", "event": {"title": "숲의 짧은 사건"}, "participants": [{"actor": actor}], "observers": []}
	world.camera_director.update_event_indicator()
	var indicator: Button = world.camera_director.event_indicator
	if indicator == null or not indicator.visible or not indicator.tooltip_text.contains("숲의 짧은 사건"):
		_fail("An offscreen event did not show its location marker: size=%s, camera=%s, projected=%s, screen=%s" % [world.world_size, world.camera.global_position, root.get_canvas_transform() * actor.global_position, world.camera_director.group_world_screen_rect()])
		return
	indicator.pressed.emit()
	if world.camera.global_position.distance_to(world.camera_director.clamp_to_world(actor.global_position)) > 1.0:
		_fail("Clicking the event marker did not focus its actor")
		return
	world.camera_director.update_event_indicator()
	if indicator.visible:
		_fail("The event marker remained after focusing its actor")
		return
	world.world_events.active = {}
	world.camera_director.update_event_indicator()
	if indicator.visible:
		_fail("The event marker remained after the event ended")
		return
	print("OFFSCREEN EVENT INDICATOR PASS: reveal, click focus, hide")
	quit(0)


func _fail(message: String) -> void:
	push_error("OFFSCREEN EVENT INDICATOR FAIL: " + message)
	quit(1)
