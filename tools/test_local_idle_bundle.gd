extends SceneTree
## Run with the bundled Godot binary, --headless --path <bundled project> --script <this file>.

const Passer := preload("res://scripts/idle_game/idle_market_neighbor.gd")
const Flight := preload("res://scripts/idle_game/idle_flight_portrait.gd")
const Roster := preload("res://scripts/idle_game/idle_roster.gd")
const Poses := preload("res://scripts/idle_game/idle_kurimanju_poses.gd")
const Room := preload("res://scripts/idle_game/idle_ramen_room.gd")
const Clips := preload("res://scripts/action_clips.gd")


func _initialize() -> void:
	var failures: Array[String] = []
	for model: Dictionary in Passer.MODELS:
		for suffix: String in [".png", "_idle.png"]:
			var path: String = Passer.FOLDER + model.id + suffix
			var sheet := load(path) as Texture2D
			var columns := Passer.STEPS if suffix == ".png" else 1
			if sheet == null or sheet.get_size() != Vector2(columns, Passer.ROWS.size()) * Passer.CELL:
				failures.append(path)
	for id: String in ["chiikawa", "hachiware", "usagi"]:
		var path := Flight.ART + id + ".png"
		if load(path) as Texture2D == null:
			failures.append(path)
	const HUNT := "res://assets/candidates/hachiware_hunt_v2/"
	if load(HUNT + "walk.res") as SpriteFrames == null or Clips.new("hachiware", ["hunting"], HUNT + "index.json").is_empty():
		failures.append("hachiware hunt")
	for path: String in [Poses.SHEET, Poses.SIP_SHEET, Room.BACKGROUND]:
		if load(path) as Texture2D == null:
			failures.append(path)
	if Poses.sip_frame(5) == null:
		failures.append("kurimanju sip atlas")
	for id: String in Roster.DEFAULT_IDS:
		var room := "res://assets/candidates/v2_interior_models/%s_room.png" % id
		if load(room) as Texture2D == null:
			failures.append(room)
		var index := "res://assets/candidates/%s_toon_v2/index.json" % id
		var manifest = JSON.parse_string(FileAccess.get_file_as_string(index))
		var clips := Clips.new(id, [], index)
		if clips.is_empty() or not manifest is Dictionary or clips.animation_ids.size() != manifest.clips.size():
			failures.append(index)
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
