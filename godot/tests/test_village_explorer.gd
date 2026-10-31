extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1440, 810)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/village_explorer_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	var button: Button = main.find_child("VillageExplorerButton", true, false)
	if button == null or is_instance_valid(world.explorer.actor):
		_fail("Explorer should start only when the button or P is pressed")
		return
	button.pressed.emit()
	await physics_frame
	var player: CharacterBody2D = world.explorer.actor
	if not is_instance_valid(player) or world.agents.has(player) or not world.agents[0].manual_input_suspended or not player.controlled:
		_fail("Explorer must be separate from the Agent/Worker slots")
		return
	var resident_sprite: Sprite2D = player.get_node("VisitorResidentSprite")
	if OS.get_environment("CHIIKAWA_WALK_PREVIEW") == "1":
		if resident_sprite.visible or not player.get_node("Sprite").visible:
			_fail("Explorer preview should display the Chiikawa walk frames")
			return
	elif not resident_sprite.visible or player.get_node("Sprite").visible or resident_sprite.texture == null:
		_fail("Explorer should display the existing mob resident candidate")
		return
	if not player.get_node("Sprite").sprite_frames.has_animation("walk_SE"):
		_fail("Explorer is missing the existing eight-direction walk")
		return
	player.global_position = world.ZONES.central + Vector2(0, -120)
	var start: Vector2 = player.global_position
	Input.action_press("move_right")
	Input.action_press("move_down")
	for _frame in range(15):
		await physics_frame
	Input.action_release("move_right")
	Input.action_release("move_down")
	if player.global_position.x <= start.x or player.global_position.y <= start.y or player.facing != "SE" or player.sprite.animation != "walk_SE":
		_fail("Explorer did not walk diagonally: start=%s end=%s facing=%s animation=%s" % [start, player.global_position, player.facing, player.sprite.animation])
		return
	if player.velocity.length() > player.move_speed + 1.0:
		_fail("Explorer diagonal speed is not normalized")
		return
	Input.action_press("move_down")
	for _frame in range(15):
		await physics_frame
	Input.action_release("move_down")
	if player.facing != "S" or player.sprite.animation != "walk_S" or player.sprite.sprite_frames.get_frame_count("walk_S") != 4:
		_fail("Explorer did not play the four-frame front walk")
		return
	world.camera_director.focus_map_point(world.ZONES.east_trail)
	if world.explorer.follow_camera:
		_fail("Minimap/manual camera move should pause Explorer follow")
		return
	var follow_key := InputEventKey.new()
	follow_key.keycode = KEY_C
	follow_key.pressed = true
	world.input_router.handle_unhandled_input(follow_key)
	if not world.explorer.follow_camera:
		_fail("C should resume Explorer follow")
		return
	var toggle_key := InputEventKey.new()
	toggle_key.keycode = KEY_P
	toggle_key.pressed = true
	world.input_router.handle_unhandled_input(toggle_key)
	await physics_frame
	if is_instance_valid(world.explorer.actor) or world.agents[0].manual_input_suspended or button.text != "마을 산책 캐릭터 등장 · P":
		_fail("P should remove only the Explorer and restore manual Agent input")
		return
	print("VILLAGE EXPLORER PASS: button spawn, separate actor, eight-way walk, camera follow, P despawn")
	quit(0)


func _fail(message: String) -> void:
	Input.action_release("move_right")
	Input.action_release("move_down")
	push_error(message)
	quit(1)
