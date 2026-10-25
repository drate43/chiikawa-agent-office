extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	var world = main.get_node("World")
	world.mock_demo.scenario_remaining = -1.0
	world.camera_director.follow_selected = false
	for _frame in range(5):
		await physics_frame
	for index in range(3):
		var controller = world.controllers[index]
		controller.dwell_remaining = 0.0
		world.cast.assign_agent_state(index, "coding")
		var actor = world.agents[index]
		actor.route_index = maxi(0, actor.route.size() - 1)
		actor.global_position = controller.action_point.action_position
	await physics_frame
	root.size = Vector2i(1280, 720)
	var center := Vector2.ZERO
	for actor in world.agents.slice(0, 3):
		center += actor.global_position
	world.camera.global_position = center / 3.0
	world.camera.zoom = Vector2.ONE * 1.8
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	await create_timer(4.0).timeout
	print("THREE GRASS PULL PREVIEW PASS")
	quit(0)
