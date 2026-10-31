extends SceneTree

const ROOT := "res://assets/candidates/gray_mob_gpt_v1/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Gray mob candidate preview requires a GUI display")
		quit(1)
		return
	root.size = Vector2i(800, 420)
	DisplayServer.window_set_size(root.size)
	var backdrop := ColorRect.new()
	backdrop.color = Color("#f4f0e1")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	var frames: SpriteFrames = load(ROOT + "sprite_frames.tres")
	for index in range(2):
		var animation := "idle_S" if index == 0 else "walk_S_candidate"
		var actor := AnimatedSprite2D.new()
		actor.sprite_frames = frames
		actor.animation = animation
		actor.position = Vector2(250 + index * 300, 170)
		actor.scale = Vector2(3.0, 3.0)
		backdrop.add_child(actor)
		actor.play()
		var label := Label.new()
		label.text = "정면 기본 후보" if index == 0 else "걷기 첫 프레임: 보폭 불합격"
		label.position = Vector2(140 + index * 300, 340)
		label.add_theme_color_override("font_color", Color("#4c3d37"))
		backdrop.add_child(label)
	for _frame in range(3):
		await process_frame
	RenderingServer.force_draw()
	var path := ProjectSettings.globalize_path(ROOT + "previews/godot_candidate_compare.png")
	if root.get_texture().get_image().save_png(path) != OK:
		push_error("Gray mob candidate capture failed: " + path)
		quit(1)
		return
	print("GRAY MOB CANDIDATE GUI PASS: " + path)
	quit(0)
