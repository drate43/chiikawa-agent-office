extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "user://day_night_map_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(12):
		await physics_frame
	world.live_bridge.set_process(false)
	var cycle = world.day_night
	_check(cycle.cycling and cycle.phase < 0.01, "starts in daytime and cycles by default")
	# District scenery and its booth layer tint too; props under a painted plate are not spawned (district_scenery.json).
	var scenery = world.get_node("DistrictScenery")
	var spawned_props: int = world.PROP_CANDIDATES.filter(func(item): return item[0] == "rest_petals" or not scenery.replaces_decoration(item[1])).size()
	_check(cycle.environment_items.size() == 3 + 2 + world.get_node("VillageTileBackground").get_child_count() + spawned_props + _interaction_count(world), "ground, background tile layers, art, dust, district scenery and existing environment renderers registered")
	_check(world.ground.get_used_cells().size() == (world.WORLD_SIZE.x / world.TILE_SIZE) * (world.WORLD_SIZE.y / world.TILE_SIZE), "existing 2048x1152 ground is complete")
	_check(world.modulate == Color.WHITE and world.self_modulate == Color.WHITE, "world parent remains untinted")
	var camera_position: Vector2 = world.camera.position
	var camera_zoom: Vector2 = world.camera.zoom
	var records: Dictionary = world.registry.records.duplicate(true)
	cycle.set_phase(cycle.DAY_PHASE)
	cycle._process(100.0)
	_check(cycle.phase == cycle.DAY_PHASE and not cycle.cycling, "phase override holds for preview")
	cycle.cycling = true
	cycle._process(cycle.CYCLE_SECONDS * cycle.EVENING_PHASE)
	_check(is_equal_approx(cycle.phase, cycle.EVENING_PHASE), "elapsed game time reaches evening")
	cycle._process(cycle.CYCLE_SECONDS * (1.0 - cycle.EVENING_PHASE))
	_check(is_zero_approx(cycle.phase), "one full cycle returns to day")
	cycle.set_phase(-0.22)
	_check(is_equal_approx(cycle.phase, cycle.NIGHT_PHASE), "phase wraps safely")
	# Check the slow transition and smooth wrap, not just representative stills.
	cycle.set_phase(0.45)
	var previous: Color = world.ground.self_modulate
	cycle.cycling = true
	cycle._process(1.0)
	_check(previous != world.ground.self_modulate and _color_distance(previous, world.ground.self_modulate) < 0.01, "one second changes gently")
	cycle.set_phase(0.99999)
	var before_wrap: Color = world.ground.self_modulate
	cycle.cycling = true
	cycle._process(cycle.CYCLE_SECONDS * 0.00002)
	_check(_color_distance(before_wrap, world.ground.self_modulate) < 0.0001, "night to day wrap is continuous")
	_check(world.registry.records == records, "phase changes do not alter monitoring records")
	_check(world.camera.position == camera_position and world.camera.zoom == camera_zoom, "phase changes do not alter camera")
	# Keep the three starting characters in the unobstructed part of the fixture.
	world.camera.position.x -= 150.0
	world.camera.force_update_scroll()
	# Freeze only the fixture so captures differ by environmental tint alone.
	paused = true
	var day_image: Image
	for sample in [["day", cycle.DAY_PHASE], ["evening", cycle.EVENING_PHASE], ["night", cycle.NIGHT_PHASE]]:
		cycle.set_phase(sample[1])
		var tint: Color = world.ground.self_modulate
		for item in cycle.environment_items:
			_check(item.self_modulate.is_equal_approx(tint), "environment follows " + sample[0])
		for agent in world.agents:
			_check(agent.modulate == Color.WHITE and agent.self_modulate == Color.WHITE, "character preserved " + sample[0])
		for ui in [world.minimap, world.monitor_panel, world.control_panel.controls_host, world.status_label, world.agent_badges[0]]:
			_check(ui.modulate == Color.WHITE and ui.self_modulate == Color.WHITE, "UI preserved " + sample[0])
		_check(world.social_effects[0].modulate == Color.WHITE and world.social_effects[0].self_modulate.a == 0.0, "empty event cue stays hidden " + sample[0])
		if sample[0] == "day":
			_check(tint == Color.WHITE, "day restores original artwork")
		elif sample[0] == "evening":
			_check(tint.r > tint.g and tint.g > tint.b and tint.b >= 0.7, "restrained warm evening")
		else:
			_check(tint.b > tint.g and tint.g > tint.r and tint.r >= 0.55, "readable cool night")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			_check(image.get_size() == Vector2i(900, 600), "actual GUI render size")
			var path: String = "/private/tmp/chiikawa-day-night-%s-900x600.png" % sample[0]
			_check(image.save_png(path) == OK, "capture " + path)
			if sample[0] == "day":
				day_image = image
			else:
				# Existing panel is 94% opaque: allow only the underlying world's
				# 6% blend, while fully covered white text must stay identical.
				var ui_rect: Rect2i = Rect2i(world.control_panel.controls_panel.get_global_rect()).grow(-12).intersection(Rect2i(0, 0, 900, 600))
				var max_ui_difference := 0.0
				var solid_text_pixels := 0
				var solid_text_unchanged := true
				for y in range(ui_rect.position.y, ui_rect.end.y):
					for x in range(ui_rect.position.x, ui_rect.end.x):
						var original := day_image.get_pixel(x, y)
						var current := image.get_pixel(x, y)
						max_ui_difference = maxf(max_ui_difference, _color_distance(original, current))
						if original.r == 1.0 and original.g == 1.0 and original.b == 1.0:
							solid_text_pixels += 1
							solid_text_unchanged = solid_text_unchanged and original == current
				_check(max_ui_difference <= 17.0 / 255.0, "rendered panel retains original opacity " + sample[0])
				_check(solid_text_pixels > 50 and solid_text_unchanged, "rendered solid UI text stays identical " + sample[0])
			print("DAY NIGHT GUI CAPTURE: " + path)
	paused = false
	cycle.set_phase(cycle.NIGHT_PHASE)
	world.controllers[0].set_process(false)
	var player = world.agents[0]
	player.controlled = true
	for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		player.position = Vector2(1024, 480)
		player.route.clear()
		var start: Vector2 = player.position
		var actions: Array[String] = []
		if "N" in direction:
			actions.append("move_up")
		if "S" in direction:
			actions.append("move_down")
		if "W" in direction:
			actions.append("move_left")
		if "E" in direction:
			actions.append("move_right")
		for action in actions:
			Input.action_press(action)
		for _frame in range(6):
			await physics_frame
		_check(player.position.distance_to(start) > 1.0 and player.facing == direction, "night movement " + direction)
		_check(player.sprite.animation == StringName("walk_" + direction) and player.sprite.is_playing(), "night walk animation " + direction)
		_check(player.velocity.length() <= player.move_speed + 1.0, "normalized night movement " + direction)
		for action in actions:
			Input.action_release(action)
		await physics_frame
	cycle.set_phase(0.0)
	if failures == 0:
		print("DAY NIGHT PASS: 12-minute elapsed-time cycle, smooth transitions/wrap, phase preview, environment scope, original art/UI/characters/camera/monitoring preserved, night eight-way input/animation")
	quit(1 if failures else 0)


func _interaction_count(world: Node) -> int:
	var count := 0
	for items in world.interactions.values():
		count += items.size()
	return count


func _color_distance(a: Color, b: Color) -> float:
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("DAY NIGHT FAIL: " + message)
