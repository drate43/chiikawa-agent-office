extends SceneTree
# Isolated candidate fixture. Does not change any character index or live state.

const CANDIDATE := "res://assets/candidates/rakko_grass_pull_dir05_20261030/"
const ANIMATION := "clip_rakko_dir05_grass_pull_S"
var world
var actor
var controller
var output := CANDIDATE + "captures/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("DIR-05 preview requires GUI; use --check-only for syntax validation")
		quit(1)
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	DisplayServer.window_set_title("DIR-05 Rakko candidate · isolated Mock · 1x")
	var requested := OS.get_environment("CHIIKAWA_PREVIEW_OUTPUT")
	if not requested.is_empty():
		output = requested
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.map_settings_path = "/private/tmp/dir05_map_%d.cfg" % OS.get_process_id()
	world.restoration_fixture_mode = true
	world.restoration_save_path = "/private/tmp/dir05_restoration_%d.json" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	world.mock_demo.scenario_remaining = -1.0
	for frame in range(8):
		await physics_frame
	world.set_process(false)
	world.day_night.set_phase(0.0)
	world.camera_director.follow_selected = false
	world.camera.zoom = Vector2.ONE
	main.get_node("CanvasLayer").hide()
	for label in world.agent_labels + world.agent_badges:
		label.hide()
	var actor_index := -1
	for index in range(world.agents.size()):
		world.controllers[index].clear_assignment()
		world.cast.stop_waiting_roam(index)
		if world.agents[index].behavior_profile.character_id == "rakko":
			actor_index = index
			actor = world.agents[index]
			controller = world.controllers[index]
		else:
			world.agents[index].hide()
			world.agents[index].set_physics_process(false)
			world.controllers[index].set_process(false)
	if actor_index < 0:
		push_error("DIR-05 Rakko actor not found")
		quit(1)
		return
	# Candidate selection is confined to this in-memory fixture instance.
	actor.clips._load_clip(CANDIDATE, "action.json")
	actor.sprite.sprite_frames = actor.sprite.sprite_frames.duplicate(true)
	actor.clips.merge_into(actor.sprite.sprite_frames)
	actor.clips.by_variant["grass_pull"] = [{
		"id": "rakko_dir05_grass_pull", "directions": {"S": ANIMATION}, "required_props": []
	}]
	actor.clips.by_behavior["grass_pull"] = {"S": ANIMATION}
	actor.facing = "S"
	actor.clear_reaction()
	if not await _capture("01_idle"):
		return
	world.cast.assign_agent_state(actor_index, "coding")
	# Use the normal reservation and navigation path, without teleporting the actor.
	if not await _wait_pose(false):
		return
	if not await _capture("02_low_grip"):
		return
	if not await _wait_pose(true):
		return
	if not await _capture("03_inspect"):
		return
	controller.clear_assignment()
	controller.set_process(false)
	actor.velocity = Vector2.ZERO
	actor.facing = "S"
	actor.clear_reaction()
	for frame in range(3):
		await physics_frame
	if not await _capture("04_idle_return"):
		return
	print("DIR05_GUI_CAPTURE PASS: idle -> low grip -> inspection -> idle at camera zoom 1.0; ", output)
	quit(0)


func _wait_pose(inspect: bool) -> bool:
	for frame in range(2400):
		await physics_frame
		if controller.action_point != null and controller.action_point.animation_state == "working" and actor.sprite.animation == ANIMATION:
			if (actor.sprite.frame >= 2) == inspect:
				return true
	push_error("DIR-05 preview did not reach requested working pose")
	quit(1)
	return false


func _capture(name: String) -> bool:
	world.camera.global_position = actor.global_position
	world.camera.force_update_scroll()
	for frame in range(2):
		await process_frame
	RenderingServer.force_draw()
	var path := ProjectSettings.globalize_path(output.path_join(name + ".png"))
	if root.get_texture().get_image().save_png(path) != OK:
		push_error("DIR-05 capture failed: " + path)
		quit(1)
		return false
	return true
