extends SceneTree

const OUTPUT := "/private/tmp/chiikawa-gpt-gathering-world.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Gathering world preview requires GUI rendering")
		quit(1)
		return
	root.size = Vector2i(900, 600)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	world.mock_demo.scenario_remaining = -1.0
	for _frame in range(8):
		await physics_frame
	for index in range(world.controllers.size()):
		world.controllers[index].clear_assignment()
		if index != 3:
			world.agents[index].hide()
	world.cast.assign_agent_state(3, "researching")
	var actor: CharacterBody2D = world.agents[3]
	var controller = world.controllers[3]
	if controller.action_point == null or controller.action_point.kind != "GatheringBush":
		push_error("Momonga did not select a gathering bush")
		quit(1)
		return
	actor.route_index = maxi(0, actor.route.size() - 1)
	actor.global_position = controller.action_point.action_position
	for _frame in range(60):
		await physics_frame
		if controller.action_point.animation_state == "working" and actor.sprite.animation == "clip_gathering_S" and actor.sprite.frame == 1:
			break
	if actor.sprite.animation != "clip_gathering_S":
		push_error("Momonga did not play the new gathering clip")
		quit(1)
		return
	world.camera_director.follow_selected = false
	world.camera.zoom = Vector2.ONE * 1.5
	world.camera.global_position = actor.global_position
	world.camera.force_update_scroll()
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	for _frame in range(10):
		await process_frame
	RenderingServer.force_draw()
	if root.get_texture().get_image().save_png(OUTPUT) != OK:
		push_error("Gathering world capture failed")
		quit(1)
		return
	print("GPT GATHERING WORLD GUI PASS: ", OUTPUT)
	quit(0)
