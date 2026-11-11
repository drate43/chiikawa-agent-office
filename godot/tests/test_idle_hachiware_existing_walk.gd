extends SceneTree

const CONTENT := "res://data/idle_game/village.json"
const CHIIKAWA_LEGACY_WALK := "res://assets/candidates/chiikawa_walk_v2_runtime/walk.res"
const IdleResident := preload("res://scripts/idle_game/idle_resident.gd")


func _initialize() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONTENT))
	var hachiware: Dictionary = content.residents[1]
	var frames: SpriteFrames = load(String(hachiware.walk))
	var chiikawa_definition: Dictionary = content.residents[0]
	if String(chiikawa_definition.walk) != CHIIKAWA_LEGACY_WALK:
		push_error("Chiikawa must keep the legacy runtime walk resource")
		quit(1)
		return
	var chiikawa: SpriteFrames = load(String(chiikawa_definition.walk))
	if String(hachiware.id) != "hachiware" or frames == null:
		push_error("Hachiware walk resource is missing")
		quit(1)
		return
	for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		var animation: String = "walk_" + direction
		if not frames.has_animation(animation) or frames.get_frame_count(animation) != 4:
			push_error("Expected four existing Hachiware frames for " + animation)
			quit(1)
			return
		if not chiikawa.has_animation(animation) or chiikawa.get_frame_count(animation) != 4:
			push_error("Expected four legacy runtime Chiikawa frames for " + animation)
			quit(1)
			return
	var chiikawa_actor := IdleResident.new()
	root.add_child(chiikawa_actor)
	chiikawa_actor.configure("chiikawa", "치이카와", String(chiikawa_definition.walk),
		content.action_clip_ids)
	for movement in [
		{"direction": Vector2.UP, "animation": "walk_N"},
		{"direction": Vector2.DOWN, "animation": "walk_S"},
	]:
		chiikawa_actor.play_action("walk", movement.direction)
		if String(chiikawa_actor.sprite.animation) != String(movement.animation):
			push_error("Expected %s for vertical walk" % movement.animation)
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
		if actor.sprite.sprite_frames.get_frame_count("walk_" + direction) != 4:
			push_error("Expected existing Hachiware front/back frames for " + direction)
			quit(1)
			return
	print("IDLE V1 WALK REUSE: PASS")
	quit()
