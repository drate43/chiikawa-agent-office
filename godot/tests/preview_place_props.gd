extends SceneTree

var output := OS.get_environment("CHIIKAWA_PREVIEW_OUTPUT")
var world


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Place prop preview requires GUI rendering")
		quit(1)
		return
	if output.is_empty():
		output = "res://../docs/images/captures/world/place_props_20261030/accepted/"
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	DisplayServer.window_set_title("Place props · isolated fixture · Live not tested")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.map_settings_path = "/private/tmp/place_props_map_%d.cfg" % OS.get_process_id()
	world.restoration_fixture_mode = true
	world.restoration_save_path = "/private/tmp/place_props_restoration_%d.json" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for frame in range(6):
		await physics_frame
	world.set_process(false)
	world.day_night.set_phase(0.0)
	world.camera_director.follow_selected = false
	main.get_node("CanvasLayer").hide()
	for label in world.agent_labels + world.agent_badges:
		label.hide()
	for index in range(world.agents.size()):
		world.controllers[index].clear_assignment()
		world.cast.stop_waiting_roam(index)
		world.agents[index].route.clear()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	for spot in ["overview", "forest", "meadow", "study", "exam", "review", "battle", "rest", "central", "hamlet", "east_trail", "riverside"]:
		var overview: bool = spot == "overview"
		await _capture(spot, Vector2(world.world_size) / 2.0 if overview else world.ZONES[spot], 0.55 if overview else 1.15)
	# Exercise the normal route and reservation, rather than teleporting to a desk.
	var actor = world.agents[0]
	var controller = world.controllers[0]
	world.cast.assign_agent_state(0, "reviewing")
	var desk = controller.action_point
	for frame in range(2200):
		if controller.behavior_state == "Working":
			break
		await physics_frame
	if controller.behavior_state != "Working" or desk.animation_state != "working":
		push_error("Review route failed to reach the new workbench")
		quit(1)
		return
	await _capture("review_working", actor.position, 1.8)
	await create_timer(0.8).timeout
	await _capture("review_cycle", actor.position, 1.8)
	controller.clear_assignment()
	if desk.reserved_by != -1:
		push_error("Review desk was not released")
		quit(1)
		return
	# These two close-ups are rendering fixtures. The existing riverside/pantry
	# tests independently exercise their complete travel and item-transfer flows.
	world.riverside.visit = {"phase": "drawing"}
	world.riverside.water_phase = 0.6
	world.riverside.queue_redraw()
	await _capture("water_pail_fixture", world.ZONES.riverside, 1.5)
	world.riverside.visit = {}
	world.riverside.queue_redraw()
	world.map_switcher.apply_map_comparison(true)
	await _capture("expanded", Vector2(world.world_size) / 2.0, 0.48)
	world.restoration.credited.assign(["props_fixture_a", "props_fixture_b"])
	world.district_rest.queue_redraw()
	await _capture("pantry_empty_fixture", world.ZONES.outer_living + Vector2(90, 10), 1.5)
	world.district_rest.pantry_item = true
	world.district_rest.queue_redraw()
	await _capture("pantry_full_fixture", world.ZONES.outer_living + Vector2(90, 10), 1.5)
	print("PLACE PROPS GUI PASS: twelve views, actual review route/work/release, expanded view, pantry/pail rendering fixtures")
	quit(0)


func _capture(label: String, center: Vector2, zoom: float) -> void:
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	world.camera.position = center
	world.camera.zoom = Vector2.ONE * zoom
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	for frame in range(3):
		await process_frame
	RenderingServer.force_draw()
	var path := ProjectSettings.globalize_path(output.path_join(label + ".png"))
	assert(root.get_texture().get_image().save_png(path) == OK, "Capture failed: " + path)
