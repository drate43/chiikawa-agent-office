extends SceneTree

const OUTPUT := "/private/tmp/chiikawa-gpt-gathering-cast.png"
const CAST := ["momonga", "kurimanju", "rakko", "shisa", "kani"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Gathering cast preview requires GUI rendering")
		quit(1)
		return
	root.size = Vector2i(900, 820)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	world.set_process(false)
	main.hide()
	var canvas := CanvasLayer.new()
	canvas.layer = 100
	root.add_child(canvas)
	var background := ColorRect.new()
	background.color = Color("#d9eec1")
	background.size = root.size
	canvas.add_child(background)
	for row in range(CAST.size()):
		var actor: CharacterBody2D
		for entry in world.agents:
			if entry.behavior_profile.character_id == CAST[row]:
				actor = entry
				break
		if actor == null:
			push_error("Missing gathering actor: " + CAST[row])
			quit(1)
			return
		for column in range(3):
			var animation: String = "idle_S" if column == 0 else actor.action_animation_for("grass_pull", "S") if column == 1 else actor.action_animation_for("gathering", "S")
			if not actor.sprite.sprite_frames.has_animation(animation):
				push_error("Missing clip: " + CAST[row] + " " + animation)
				quit(1)
				return
			actor.sprite.play(animation)
			var sprite := AnimatedSprite2D.new()
			sprite.sprite_frames = actor.sprite.sprite_frames
			sprite.animation = animation
			sprite.frame = mini(1, sprite.sprite_frames.get_frame_count(animation) - 1)
			sprite.scale = actor._base_sprite_scale()
			sprite.position = Vector2(215 + column * 250, 105 + row * 150) + actor._base_sprite_position()
			canvas.add_child(sprite)
			var label := Label.new()
			label.text = CAST[row] + " / " + ["idle", "pull", "berry"][column]
			label.position = Vector2(142 + column * 250, 158 + row * 150)
			label.add_theme_color_override("font_color", Color("#334b2b"))
			canvas.add_child(label)
	for _frame in range(5):
		await process_frame
	RenderingServer.force_draw()
	if root.get_texture().get_image().save_png(OUTPUT) != OK:
		push_error("Gathering cast preview capture failed")
		quit(1)
		return
	print("GPT GATHERING CAST GUI PASS: ", OUTPUT)
	quit(0)
