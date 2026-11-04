extends SceneTree

const OUTPUT := "res://../docs/images/captures/world/rest_rakko_20261104/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("This visual fixture requires a GUI renderer")
		quit(1)
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/rakko_rest_map_%d.cfg" % OS.get_process_id()
	world.restoration_fixture_mode = true
	world.restoration_save_path = "/private/tmp/rakko_rest_%d.json" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(8):
		await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	world.mock_demo.set_process(false)
	world.day_night.set_phase(0.0)
	main.get_node("CanvasLayer").hide()
	for index in range(world.agents.size()):
		world.controllers[index].clear_assignment()
		world.controllers[index].set_process(false)
		world.agents[index].set_physics_process(false)
		if index != 5:
			world.agents[index].hide()
	var actor = world.agents[5]
	actor.show()
	actor.global_position = world.ZONE_INFO.rest.interactionPositions[1]
	actor.facing = "S"
	actor.sprite.play(actor.action_animation_for("resting", "S"))
	world.camera.global_position = world.ZONES.rest
	world.camera.zoom = Vector2(1.3, 1.3)
	world.camera.force_update_scroll()
	world.social_effects[5].text = "잠깐 쉬자!"
	world.social_effects[5].set_meta("event_cue", world.social_effects[5].text)
	world.overview.refresh_overview()
	if not world.agent_badges[5].text.is_empty():
		push_error("Event cue did not fold the routine badge")
		quit(1)
		return
	await _capture("rest_event_cue")
	world.social_effects[5].text = ""
	world.social_effects[5].set_meta("event_cue", false)
	world.overview.refresh_overview()
	await _capture("rest_coffee")
	print("RAKKO REST GUI PASS: rest scenery, distinct rest clip, nearby event cue")
	quit(0)


func _capture(label: String) -> void:
	for _frame in range(3):
		await process_frame
	RenderingServer.force_draw()
	var path := ProjectSettings.globalize_path(OUTPUT.path_join(label + ".png"))
	if root.get_texture().get_image().save_png(path) != OK:
		push_error("Could not capture " + path)
		quit(1)
