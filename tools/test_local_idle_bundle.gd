extends SceneTree
## Run with the bundled Godot binary, --headless --path <bundled project> --script <this file>.

const Neighborhood := preload("res://scripts/idle_game/idle_v2_neighborhood_actor.gd")
const Poses := preload("res://scripts/idle_game/idle_kurimanju_poses.gd")
const Room := preload("res://scripts/idle_game/idle_ramen_room.gd")
const Clips := preload("res://scripts/action_clips.gd")


func _initialize() -> void:
	var failures: Array[String] = []
	for path: String in Neighborhood.ATLAS_PATHS.values():
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK or image.get_size() != Neighborhood.ATLAS_SIZE * Vector2i(8, 5):
			failures.append(path)
	for path: String in [Poses.SHEET, Poses.SIP_SHEET, Room.BACKGROUND]:
		if load(path) as Texture2D == null:
			failures.append(path)
	if Poses.sip_frame(5) == null:
		failures.append("kurimanju sip atlas")
	for id: String in ["kani", "rakko", "kurimanju", "momonga", "shisa"]:
		var clip_id := id + ("_v1_serve" if id == "shisa" else "_v1_field_work")
		if Clips.new(id, [clip_id]).is_empty():
			failures.append(clip_id)
	var styles := "res://data/behavior_styles.json"
	if not JSON.parse_string(FileAccess.get_file_as_string(styles)) is Dictionary:
		failures.append(styles)
	if FileAccess.file_exists("res://scenes/main.tscn"):
		failures.append("unexpected V1 scene")
	if not failures.is_empty():
		push_error(", ".join(failures))
	else:
		print("PASS local idle bundle assets")
	quit(0 if failures.is_empty() else 1)
