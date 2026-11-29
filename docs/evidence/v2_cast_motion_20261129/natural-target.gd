extends SceneTree

const Village := preload("res://scenes/idle_village.tscn")
const Priorities := ["rakko-work", "kurimanju-sip", "momonga-walk", "shisa-walk", "kurimanju-walk"]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	seed(34079)
	var output := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output)
	var world := Village.instantiate()
	world.save_path = output.path_join("world.json")
	world.settings_path = output.path_join("settings.cfg")
	world.live_bridge_enabled = false
	root.add_child(world)
	world.set_physics_process(false)
	world.set_process(false)
	world.observing_enabled = true
	world.window_lifecycle.focused = true
	var completed := {}
	for step in 2400:
		world.tick_game(0.25)
		for index in world.resident_states.size():
			var state: Dictionary = world.resident_states[index]
			var actor: Node2D = world.resident_nodes[index]
			var animation: String = actor.sprite.animation
			var key := ""
			if state.id == "rakko" and state.phase == "act" and state.action in ["work", "work_hard", "work_unique"]:
				key = "rakko-work"
			elif state.id == "kurimanju" and world.resident_habits._active.get("id") == "kurimanju":
				key = "kurimanju-sip"
			elif actor.current_action == "walk" and state.id in ["momonga", "shisa", "kurimanju"]:
				key = state.id + "-walk"
				if state.id == "momonga" and animation not in ["walk_E", "walk_W", "walk_NE_view", "walk_NW_view"]:
					key = ""
				elif state.id == "shisa" and animation not in ["walk_NE_view", "walk_NW_view"]:
					key = ""
				elif state.id == "kurimanju" and animation not in ["walk_SE_view", "walk_SW_view"]:
					key = ""
			if key.is_empty() or completed.has(key) or not actor.visible:
				continue
			completed[key] = world.game_seconds
			print("OBSERVED ", key, " at ", world.game_seconds, " ", state.phase, "/", state.action, " ", animation, " goal ", state.goal_id)
			if DisplayServer.get_name() != "headless":
				await _capture(world, actor, output, key)
		if completed.size() == Priorities.size():
			break
	print("NATURAL ", JSON.stringify(completed))
	world.free()
	quit()

func _capture(world: Node, actor: Node2D, output: String, key: String) -> void:
	var camera: Camera2D = world.camera_controller.camera
	camera.zoom = Vector2.ONE * 1.85
	for sample in 24:
		for tick in 3:
			world.tick_game(1.0 / 24.0)
			camera.global_position = actor.position - Vector2(0, 48)
			camera.reset_smoothing()
			camera.force_update_scroll()
			await process_frame
		RenderingServer.force_draw()
		var image := root.get_texture().get_image()
		var center: Vector2 = world.get_global_transform_with_canvas() * actor.position
		var crop := image.get_region(Rect2i(Vector2i(center) - Vector2i(160, 245), Vector2i(320, 292)))
		crop.save_png(output.path_join("%s-%02d.png" % [key, sample]))
