extends SceneTree

const CONTENT := "res://data/idle_game/village.json"


func _initialize() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONTENT))
	var hachiware: Dictionary = content.residents[1]
	var frames: SpriteFrames = load(String(hachiware.walk))
	var previous: SpriteFrames = load("res://assets/candidates/hachiware_actions_v2/walk_placeholder.res")
	if String(hachiware.id) != "hachiware" or frames == null:
		push_error("Hachiware walk resource is missing")
		quit(1)
		return
	for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		var animation: String = "walk_" + direction
		if not frames.has_animation(animation) or frames.get_frame_count(animation) != 4:
			push_error("Expected four existing frames for " + animation)
			quit(1)
			return
		var expected_height := previous.get_frame_texture(animation, 0).get_image().get_used_rect().size.y
		for index in range(4):
			var actual_height := frames.get_frame_texture(animation, index).get_image().get_used_rect().size.y
			if absi(actual_height - expected_height) > 4:
				push_error("Walk size changed for " + animation)
				quit(1)
				return
	print("IDLE HACHIWARE EXISTING WALK: PASS")
	quit()
