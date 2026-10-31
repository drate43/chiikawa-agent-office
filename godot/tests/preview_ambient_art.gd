extends SceneTree

# Standalone art review: no World, Bridge, registry, catalog, or actor mutations.
const FOLDERS := ["ambient_chiikawa_sing_20261029", "ambient_usagi_bundle_20261029", "ambient_hachiware_listen_20261029", "ambient_rakko_coffee_20261029", "ambient_gray_walk_e_20261029"]
var review_sprites: Array = []
var elapsed := 0.0

func _initialize() -> void:
	call_deferred("_build")

func _build() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Ambient art preview needs GUI; use --check-only for syntax")
		quit(1)
		return
	root.size = Vector2i(1280, 540)
	var folders: Array = Array(FOLDERS)
	var gray_only := OS.get_cmdline_user_args().has("gray")
	if gray_only:
		folders.clear()
		for direction in ["s", "se", "e", "ne", "n", "nw", "w", "sw"]:
			folders.append("ambient_gray_walk_" + direction + "_20261029")
		root.size = Vector2i(1280, 920)
	DisplayServer.window_set_size(root.size)
	var bg := ColorRect.new()
	bg.size = Vector2(root.size)
	bg.color = Color("#dceacb")
	root.add_child(bg)
	for i in range(folders.size()):
		var column: int = i % 4 if gray_only else i
		var row: int = i / 4 if gray_only else 0
		var panel_x := column * (320 if gray_only else 250)
		var panel_y := row * 460
		var folder: String = "res://assets/candidates/" + String(folders[i]) + "/"
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "frame_metrics.json"))
		var origin := Vector2(panel_x + 125, panel_y + 180)
		var title := Label.new()
		title.text = String(data.character_id) + " / " + String(data.action_id)
		title.position = Vector2(panel_x + 8, panel_y + 12)
		title.add_theme_font_size_override("font_size", 13)
		title.add_theme_color_override("font_color", Color("#263426"))
		root.add_child(title)
		var sprite := Sprite2D.new()
		sprite.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(folder + "sheet.png")))
		sprite.hframes = 4
		sprite.position = origin - Vector2(0, 50)
		root.add_child(sprite)
		var large := Sprite2D.new()
		large.texture = sprite.texture
		large.hframes = 4
		large.scale = Vector2(2, 2)
		large.position = Vector2(panel_x + 125, panel_y + 355)
		root.add_child(large)
		review_sprites.append({"normal": sprite, "large": large, "fps": float(data.fps)})
		var label := Label.new()
		label.text = "top: 1x; bottom: 2x / temporary candidate"
		label.position = Vector2(panel_x + 8, panel_y + 215)
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_color_override("font_color", Color("#263426"))
		root.add_child(label)
	print("AMBIENT ART PREVIEW: %d loops at display scale 1.0; visual review remains manual" % folders.size())

func _process(delta: float) -> bool:
	elapsed += delta
	for item in review_sprites:
		var frame_index := floori(elapsed * item.fps) % 4
		item.normal.frame = frame_index
		item.large.frame = frame_index
	return false
