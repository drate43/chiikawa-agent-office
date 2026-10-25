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
	for _frame in range(6):
		await physics_frame
	world.mock_demo.start_mock_social_demo()
	if world.social_director.social_scene.get("phase") != "greet":
		_fail("Mock greeting did not start")
		return
	if world.social_effects[0].text == world.social_effects[1].text or world.social_effects[1].text == world.social_effects[2].text:
		_fail("The three characters did not show distinct reactions")
		return
	world.camera.global_position = (world.agents[0].global_position + world.agents[1].global_position + world.agents[2].global_position) / 3.0
	await create_timer(0.25).timeout
	RenderingServer.force_draw()
	var capture := "/private/tmp/chiikawa-social-demo.png"
	if root.get_texture().get_image().save_png(capture) != OK:
		_fail("GUI capture failed")
		return
	var saw_gather := false
	var saw_celebrate := false
	var minimum_distance := INF
	for _frame in range(420):
		await physics_frame
		if world.social_director.social_scene.get("phase") == "gather":
			saw_gather = true
		if world.social_director.social_scene.get("phase") == "celebrate":
			saw_celebrate = true
		for left in range(3):
			for right in range(left + 1, 3):
				minimum_distance = minf(minimum_distance, world.agents[left].global_position.distance_to(world.agents[right].global_position))
	var collision_diameter: float = world.agents[0].get_node("CollisionShape2D").shape.radius * 2.0
	if not saw_gather or not saw_celebrate or not world.social_director.social_scene.is_empty() or minimum_distance < collision_diameter - 2.0:
		_fail("Mock sequence, return to idle, or spacing failed: distance=" + str(minimum_distance))
		return
	print("SOCIAL GUI PASS: three-character greeting/gather/confirmed Mock success/relax, spacing=" + str(minimum_distance) + ", capture=" + capture)
	quit(0)


func _fail(message: String) -> void:
	push_error("SOCIAL GUI FAIL: " + message)
	quit(1)
