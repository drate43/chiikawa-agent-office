extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail("Main scene did not load")
		return
	var main := scene.instantiate()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	if mode == null:
		_fail("Mock/Live mode control missing")
		return
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(3):
		await physics_frame
	var world := main.get_node("World")
	if world.agents.size() != world.CHARACTER_CAST.size():
		_fail("Expected every registered cast actor")
		return
	if world.get_node("Ground").get_used_cells().size() != (world.WORLD_SIZE.x / world.TILE_SIZE) * (world.WORLD_SIZE.y / world.TILE_SIZE):
		_fail("TileMapLayer ground is incomplete")
		return
	if world.get_node("NavigationRegion2D").navigation_polygon == null:
		_fail("NavigationRegion2D has no polygon")
		return
	var sprite_frames: SpriteFrames = world.agents[0].get_node("Sprite").sprite_frames
	for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		var animation: String = "walk_" + direction
		if not sprite_frames.has_animation(animation) or sprite_frames.get_frame_count(animation) < 4:
			_fail("Temporary sprite is missing four frames: " + animation)
			return
		var first_frame: PackedByteArray = sprite_frames.get_frame_texture(animation, 0).get_image().get_data()
		var has_motion := false
		for frame_index in range(1, 4):
			if sprite_frames.get_frame_texture(animation, frame_index).get_image().get_data() != first_frame:
				has_motion = true
				break
		if not has_motion:
			_fail("All four walk frames are identical: " + animation)
			return
	for state in world.STATES:
		if not world.STATE_ZONES.has(state) or not world.ZONES.has(world.STATE_ZONES[state]):
			_fail("Mock state has no valid location: " + state)
			return
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		if InputMap.action_get_events(action).size() < 2:
			_fail("Keyboard mapping missing: " + action)
			return

	var player: CharacterBody2D = world.agents[0]
	var start: Vector2 = player.global_position
	Input.action_press("move_right")
	Input.action_press("move_down")
	for _frame in range(15):
		await physics_frame
	var diagonal_speed: float = player.velocity.length()
	Input.action_release("move_right")
	Input.action_release("move_down")
	if player.global_position.x <= start.x or player.global_position.y <= start.y:
		_fail("Diagonal input did not move the player")
		return
	if diagonal_speed > player.move_speed + 1.0:
		_fail("Diagonal speed was not normalized")
		return
	if player.facing != "SE":
		_fail("Diagonal facing should be SE, got %s velocity=%s" % [player.facing, player.velocity])
		return
	var player_sprite: AnimatedSprite2D = player.get_node("Sprite")
	if player_sprite.animation != &"walk_SE" or not player_sprite.is_playing() or player_sprite.frame == 0:
		_fail("Diagonal walk animation did not advance")
		return
	await physics_frame
	if player.facing != "SE":
		_fail("Stopping changed the last facing")
		return
	if player_sprite.animation != &"idle_SE" or player_sprite.frame != 0:
		_fail("Stopping did not restore the idle pose for the last facing")
		return
	Input.action_press("move_right")
	await physics_frame
	Input.action_release("move_right")
	# Walk and idle come from the same art, so both use the cast display scale (no per-direction size fix).
	if player_sprite.animation != &"walk_E" or not player_sprite.scale.is_equal_approx(Vector2.ONE * player.display_scale):
		_fail("E walk pose did not match the idle character size")
		return
	await physics_frame
	if player_sprite.animation != &"idle_E" or not player_sprite.scale.is_equal_approx(Vector2.ONE * player.display_scale):
		_fail("E idle pose did not restore its original size")
		return

	var agent_a: CharacterBody2D = world.agents[1]
	var agent_b: CharacterBody2D = world.agents[2]
	world.cast.assign_agent_state(1, "coding")
	world.cast.assign_agent_state(2, "coding")
	if agent_a.route.size() < 3 or agent_b.route.size() < 3:
		_fail("MockAgent route was not built")
		return
	if agent_a.route[-1] == agent_b.route[-1]:
		_fail("Two agents were assigned the same work slot")
		return
	var agent_start: Vector2 = agent_a.global_position
	for _frame in range(20):
		await physics_frame
	if agent_a.global_position.distance_to(agent_start) < 2.0:
		_fail("MockAgent did not follow its route")
		return
	agent_a.route_index = agent_a.route.size() - 1
	agent_a.global_position = agent_a.route[-1]
	await physics_frame
	if not agent_a.route.is_empty() or agent_a.task_state != "coding":
		_fail("MockAgent did not start its arrival action")
		return
	print("WORLD PASS: ground, navigation, three agents, eight-way input, normalized diagonal movement, independent work slots, route and arrival")
	quit(0)


func _fail(message: String) -> void:
	push_error("WORLD FAIL: " + message)
	quit(1)
