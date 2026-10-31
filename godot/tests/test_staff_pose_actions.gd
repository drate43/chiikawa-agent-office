extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(6):
		await physics_frame
	var armor = world.staff_npcs.figures.labor_armor.node
	var records: int = world.registry.records.size()
	for pose in ["paper", "point", "reward"]:
		if not armor.pose_textures.get(pose) is Texture2D:
			return _fail("Missing labor armor pose: " + pose)
	armor.idle_elapsed = 6.1
	armor._process(0.0)
	if armor.pose != "paper":
		return _fail("Idle staff did not check paperwork")
	world.staff_npcs.on_arrival("waiting_approval", "central")
	if armor.pose != "point":
		return _fail("Approval arrival did not use the board gesture")
	world.staff_npcs.on_arrival("completed", "central")
	if armor.pose != "reward":
		return _fail("Completion arrival did not present the reward")
	await create_timer(1.2).timeout
	if armor.pose != "idle" or world.registry.records.size() != records:
		return _fail("Gesture did not return to idle or changed agent records")
	print("STAFF POSE ACTIONS PASS: paperwork idle, approval gesture, reward, reset, NPC isolation")
	quit(0)


func _fail(message: String) -> void:
	push_error("STAFF POSE ACTIONS FAIL: " + message)
	quit(1)
