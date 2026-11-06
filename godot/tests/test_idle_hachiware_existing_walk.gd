extends SceneTree

const CONTENT := "res://data/idle_game/village.json"
const IdleResident := preload("res://scripts/idle_game/idle_resident.gd")


func _initialize() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONTENT))
	var hachiware: Dictionary = content.residents[1]
	var frames: SpriteFrames = load(String(hachiware.walk))
	var chiikawa: SpriteFrames = load(String(content.residents[0].walk))
	if String(hachiware.id) != "hachiware" or frames == null:
		push_error("Hachiware walk resource is missing")
		quit(1)
		return
	for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		var animation: String = "walk_" + direction
		if not frames.has_animation(animation) or frames.get_frame_count(animation) != 2:
			push_error("Expected two original V1 Hachiware frames for " + animation)
			quit(1)
			return
		if not chiikawa.has_animation(animation) or chiikawa.get_frame_count(animation) != 4:
			push_error("Expected four original V1 Chiikawa frames for " + animation)
			quit(1)
			return
	var actor := IdleResident.new()
	root.add_child(actor)
	actor.configure("hachiware", "하치와레", String(hachiware.walk), content.action_clip_ids,
		hachiware.side_walk)
	for direction in ["E", "NE", "SE", "W", "NW", "SW"]:
		if actor.sprite.sprite_frames.get_frame_count("walk_" + direction) != 8:
			push_error("Expected eight original Codex pet side frames for " + direction)
			quit(1)
			return
	for direction in ["S", "N"]:
		if actor.sprite.sprite_frames.get_frame_count("walk_" + direction) != 2:
			push_error("Expected unchanged V1 front/back frames for " + direction)
			quit(1)
			return
	print("IDLE V1 WALK REUSE: PASS")
	quit()
