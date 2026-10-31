extends SceneTree

const OUTPUT := "res://../docs/images/captures/world/events_20261029/"
var world
var tested := 0

func _initialize() -> void:
	call_deferred("_run")

func _show(index: int, point: Vector2) -> void:
	var actor = world.agents[index]
	actor.position = point
	actor.visible = true
	actor.controlled = false
	actor.get_node("CollisionShape2D").disabled = false
	actor.set_physics_process(true)
	world.controllers[index].agent_activity = "idle"
	actor.task_state = "idle"

func _reset() -> void:
	world.world_events.cancel_all("fixture_reset")
	world.world_events.global_cooldown = 0.0
	for index in range(world.agents.size()):
		world.cast.stop_waiting_roam(index)
		world.controllers[index].clear_assignment()
		world.controllers[index].set_process(false)
		world.controllers[index].agent_activity = "idle"
		world.agents[index].clear_reaction()
		world.agents[index].set_sleeping(false)
		world.agents[index].assign_task("idle", PackedVector2Array())
		world.agents[index].hide()
		world.agents[index].set_physics_process(false)
		world.agent_labels[index].hide()
		world.agent_badges[index].hide()
	world.social_director.end_social()
	world.social_director.social_cooldown = 9999.0

func _capture(name: String) -> void:
	world.camera.force_update_scroll()
	await process_frame
	RenderingServer.force_draw()
	if root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUTPUT + name + ".png")) != OK:
		push_error("Event GUI capture failed")
		quit(1)

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Requires GUI")
		quit(1)
		return
	root.size = Vector2i(1000, 700)
	DisplayServer.window_set_size(root.size)
	var main = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://world_events_preview_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(5): await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	world.day_night.set_phase(0.0)
	main.get_node("CanvasLayer").hide()
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var caption := Label.new()
	caption.position = Vector2(14, 12)
	caption.add_theme_color_override("font_color", Color("#273c30"))
	layer.add_child(caption)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for id in ["A", "B", "C", "D", "E", "F", "G", "H"]:
		if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has(id): continue
		_reset()
		var center := Vector2(1060, 915)
		match id:
			"A":
				_show(3, Vector2(1655, 545)); _show(1, Vector2(1735, 475)); center = Vector2(1690, 555)
			"B":
				_show(1, world.interactions.rest[0].action_position)
				var actor = world.agents[1]
				var controller = world.controllers[1]
				controller.dwell_remaining = 0.0
				world.cast.assign_agent_state(1, "idle")
				var rest = controller.action_point
				actor.position = rest.action_position
				actor._arrive()
				controller._process(0.5)
				controller._process(10.2)
				actor._physics_process(0.016)
				center = actor.position
			"C": _show(0, Vector2(1000, 915)); _show(1, Vector2(1120, 915))
			"D":
				_show(0, Vector2(250, 830)); _show(5, Vector2(370, 830)); center = Vector2(310, 830)
				world.agents[5].assign_task("idle", PackedVector2Array([Vector2(490, 830)]))
			"E":
				_show(6, Vector2(1655, 545)); _show(4, Vector2(1735, 475)); center = Vector2(1690, 555)
			"F":
				_show(2, Vector2(960, 470)); _show(0, Vector2(850, 470)); center = Vector2(930, 560)
				world.agents[2].assign_task("idle", PackedVector2Array([Vector2(960, 900)]))
			"G": _show(1, Vector2(1000, 915))
			"H": _show(5, Vector2(250, 830)); center = Vector2(250, 830)
		world.camera.zoom = Vector2.ONE
		world.camera.position = center
		world.camera.reset_smoothing()
		caption.text = "FIXTURE · Live NOT_TESTED · " + id + " · actual runtime art"
		await physics_frame
		if id == "F":
			for frame in range(12):
				if world.agents[2].velocity.y > 1.0: break
				await physics_frame
		if not world.world_events.try_start(id):
			for index in range(world.agents.size()):
				if world.agents[index].visible:
					print("EVENT FIXTURE GATE ", id, " ", index, " ", world.world_events._state(index), " position=", world.agents[index].position)
			for event in world.world_events.catalog.events:
				if event.id == id:
					for index in range(world.agents.size()):
						if world.agents[index].visible: print("PLACE ", index, " ", world.world_events._place_allowed(world.agents[index], event))
			push_error("WORLD EVENT GUI FAIL: could not start " + id)
			quit(1)
			return
		for frame in range(95):
			world.world_events._process(1.0 / 60.0)
			await physics_frame
		if world.world_events.active.is_empty():
			push_error("WORLD EVENT GUI FAIL: early cancellation " + id)
			quit(1)
			return
		await _capture(id + "-action")
		for frame in range(600):
			world.world_events._process(1.0 / 60.0)
			await physics_frame
			if world.world_events.active.is_empty(): break
		await _capture(id + "-end")
		print("WORLD EVENT GUI PASS: ", id)
		tested += 1
	print("WORLD EVENTS GUI PASS: ", tested, " real scene event visuals and cleanup; fixture only")
	quit(0)
