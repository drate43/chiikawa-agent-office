extends SceneTree

const OUTPUT := "res://../docs/images/captures/characters/cast/scale_consistency_20261029/"
const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Character scale preview requires GUI rendering")
		quit(1)
		return
	root.size = Vector2i(1280, 900)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(5):
		await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	for actor in world.agents:
		actor.set_physics_process(false)
	for controller in world.controllers:
		controller.set_process(false)
	main.get_node("CanvasLayer").hide()
	main.hide()
	Engine.max_fps = 60
	Engine.time_scale = 4.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var count := 0
	var selected := OS.get_cmdline_user_args()
	for live in [false, true]:
		for index in range(world.agents.size()):
			if not selected.is_empty() and not selected.has(String(world.agents[index].behavior_profile.character_id)):
				continue
			if live:
				world.cast.apply_codex_pet_walk_art(index)
			var actor = world.agents[index]
			var canvas := CanvasLayer.new()
			canvas.layer = 100
			root.add_child(canvas)
			var backdrop := ColorRect.new()
			backdrop.color = Color("#dceacb")
			backdrop.size = Vector2(1280, 900)
			canvas.add_child(backdrop)
			var choices: Array = []
			for prefix in ["idle_", "walk_"]:
				for direction in DIRECTIONS:
					choices.append([prefix + direction, prefix + direction])
			for behavior in ["grass_pull", "gathering", "studying", "exam", "hunting", "sticker_work", "waiting", "receive_reward", "resting", "eating", "celebrating", "surprised", "disappointed", "sleeping"]:
				var animation: String = actor.clips.animation_for(behavior, "S")
				if animation.is_empty():
					animation = actor.clips.animation_for(behavior, "E")
				choices.append([behavior, animation])
			for cell in range(choices.size()):
				var origin := Vector2((cell % 6) * 213, floori(cell / 6.0) * 180)
				var label := Label.new()
				label.text = choices[cell][0]
				label.position = origin + Vector2(8, 153)
				label.add_theme_color_override("font_color", Color("#263426"))
				canvas.add_child(label)
				var animation: String = choices[cell][1]
				if animation.is_empty():
					label.text += " (fallback motion)"
					continue
				actor.sprite.play(animation)
				var sprite := AnimatedSprite2D.new()
				sprite.sprite_frames = actor.sprite.sprite_frames
				sprite.scale = actor._base_sprite_scale()
				sprite.position = origin + Vector2(106, 143) + actor._base_sprite_position()
				canvas.add_child(sprite)
				sprite.play(animation)
			# The longest registered clip is under four seconds; cover every frame.
			var elapsed := 0.0
			while elapsed < 4.2:
				await process_frame
				elapsed += root.get_process_delta_time()
			RenderingServer.force_draw()
			var mode := "live" if live else "startup"
			var path := OUTPUT + String(actor.behavior_profile.character_id) + "-" + mode + ".png"
			if root.get_texture().get_image().save_png(ProjectSettings.globalize_path(path)) != OK:
				push_error("Character scale capture failed: " + path)
				quit(1)
				return
			count += choices.size()
			canvas.queue_free()
			await process_frame
	print("CHARACTER SCALE GUI PASS: startup/Live, %d animated pose cells over full clip cycles" % count)
	quit(0)
