extends SceneTree

const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const OUTPUT := "res://../docs/images/captures/characters/cast/idle_walk_transition_20261029/"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Preview requires GUI")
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
	main.hide()
	main.get_node("CanvasLayer").hide()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for live in [false, true]:
		for index in range(world.agents.size()):
			var actor = world.agents[index]
			if live:
				world.cast.apply_codex_pet_walk_art(index)
			var canvas := CanvasLayer.new()
			root.add_child(canvas)
			var backdrop := ColorRect.new()
			backdrop.color = Color("#dceacb")
			backdrop.size = Vector2(1280, 900)
			canvas.add_child(backdrop)
			for row in range(DIRECTIONS.size()):
				var direction: String = DIRECTIONS[row]
				var label := Label.new()
				label.text = "%s  idle / walk frames" % direction
				label.position = Vector2(8, row * 110 + 44)
				label.add_theme_color_override("font_color", Color("#263426"))
				canvas.add_child(label)
				var frames: SpriteFrames = actor.sprite.sprite_frames
				var walk: String = "walk_" + direction
				var count := frames.get_frame_count(walk)
				for column in range(count + 1):
					var sprite := Sprite2D.new()
					sprite.texture = frames.get_frame_texture("idle_" + direction, 0) if column == 0 else frames.get_frame_texture(walk, column - 1)
					sprite.scale = actor._base_sprite_scale() * 0.7
					sprite.position = Vector2(190 + column * 130, row * 110 + 55)
					canvas.add_child(sprite)
			await process_frame
			RenderingServer.force_draw()
			var mode := "live" if live else "startup"
			var path := OUTPUT + String(actor.behavior_profile.character_id) + "-" + mode + ".png"
			if root.get_texture().get_image().save_png(ProjectSettings.globalize_path(path)) != OK:
				push_error("Preview save failed: " + path)
				quit(1)
				return
			canvas.queue_free()
			await process_frame
	print("CAST IDLE/WALK PREVIEW PASS")
	quit()
