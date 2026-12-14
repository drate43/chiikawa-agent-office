extends SceneTree

const CONTENT := "res://data/idle_game/village.json"
const CHIIKAWA_TOON_WALK := "res://assets/candidates/chiikawa_toon_v2/walk.res"
const IdleResident := preload("res://scripts/idle_game/idle_resident.gd")


func _initialize() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONTENT))
	var hachiware: Dictionary = content.residents[1]
	var frames: SpriteFrames = load(String(hachiware.walk))
	var chiikawa_definition: Dictionary = content.residents[0]
	if String(chiikawa_definition.walk) != CHIIKAWA_TOON_WALK:
		push_error("Chiikawa must keep the Blender walk resource")
		quit(1)
		return
	var chiikawa: SpriteFrames = load(String(chiikawa_definition.walk))
	if String(hachiware.id) != "hachiware" or frames == null:
		push_error("Hachiware walk resource is missing")
		quit(1)
		return
	for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		var animation: String = "walk_" + direction
		if not frames.has_animation(animation) or frames.get_frame_count(animation) != 8:
			push_error("Expected eight existing Hachiware frames for " + animation)
			quit(1)
			return
		if not chiikawa.has_animation(animation) or chiikawa.get_frame_count(animation) != 8:
			push_error("Expected eight Blender Chiikawa frames for " + animation)
			quit(1)
			return
	var chiikawa_actor := IdleResident.new()
	root.add_child(chiikawa_actor)
	chiikawa_actor.configure("chiikawa", "치이카와", String(chiikawa_definition.walk),
		content.action_clip_ids, {}, null, chiikawa_definition.action_index)
	for movement in [
		{"direction": Vector2.UP, "animation": "walk_N"},
		{"direction": Vector2.DOWN, "animation": "walk_S"},
		{"direction": Vector2.RIGHT, "animation": "walk_E"},
		{"direction": Vector2.LEFT, "animation": "walk_W"},
		{"direction": Vector2(1, -1), "animation": "walk_NE"},
		{"direction": Vector2(-1, -1), "animation": "walk_NW"},
		{"direction": Vector2(1, 1), "animation": "walk_SE"},
		{"direction": Vector2(-1, 1), "animation": "walk_SW"},
	]:
		chiikawa_actor.play_action("walk", movement.direction)
		if String(chiikawa_actor.sprite.animation) != String(movement.animation):
			push_error("Expected %s for walk heading %s" % [movement.animation, movement.direction])
			quit(1)
			return
	var actor := IdleResident.new()
	root.add_child(actor)
	actor.configure("hachiware", "하치와레", String(hachiware.walk), content.action_clip_ids,
		{}, null, hachiware.action_index)
	for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		if actor.sprite.sprite_frames.get_frame_count("walk_" + direction) != 8:
			push_error("Expected existing Hachiware authored frames for " + direction)
			quit(1)
			return
	var usagi: Dictionary = content.residents[2]
	var long_eared_actor := IdleResident.new()
	root.add_child(long_eared_actor)
	long_eared_actor.configure(usagi.id, usagi.name, usagi.walk, content.action_clip_ids, {}, null, usagi.action_index)
	var usagi_source: SpriteFrames = load(usagi.walk)
	for source in [[chiikawa_actor, chiikawa], [actor, frames], [long_eared_actor, usagi_source]]:
		var resident: Node2D = source[0]
		var original: SpriteFrames = source[1]
		for heading: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2(1,1), Vector2(-1,1), Vector2(1,-1), Vector2(-1,-1)]:
			resident.play_action("walk", heading)
			var animation: StringName = resident.sprite.animation
			var rendered: SpriteFrames = resident.sprite.sprite_frames
			var poses := {}
			for frame_id in 8:
				var texture := rendered.get_frame_texture(animation, frame_id)
				var actual := texture.get_image()
				poses[hash(actual.get_data())] = true
				var expected := original.get_frame_texture(animation, frame_id).get_image()
				expected.generate_mipmaps()
				var contact: float = resident.sprite.position.y + (actual.get_used_rect().end.y - 64) * resident.sprite.scale.y
				if actual.get_size() != Vector2i(128, 128) or actual.get_data() != expected.get_data() \
						or not is_equal_approx(contact, 2.0):
					push_error("Expected original grounded side profile %s %s" % [resident.character_id, animation])
					quit(1)
					return
			if poses.size() != 8:
				push_error("Duplicate walking poses %s %s" % [resident.character_id, animation])
				quit(1)
				return
		resident.play_action("walk", Vector2.DOWN)
		resident.sprite.set_frame_and_progress(3, 0.25)
		resident.face_walk(Vector2.RIGHT)
		if resident.sprite.animation != &"walk_E" or resident.sprite.frame != 3 or not is_equal_approx(resident.sprite.frame_progress, 0.25):
			push_error("A detour must not change the supporting foot")
			quit(1)
			return
		resident.walk_toward_waypoint(resident.position, resident.position, 90.0, 90.0, 1.0/60.0)
		if not is_zero_approx(resident.sprite.speed_scale):
			push_error("Held actors must stop stepping")
			quit(1)
			return
	for direction in ["NE", "NW", "SE", "SW"]:
		var animation := "walk_" + String(direction)
		var expected := 8
		if long_eared_actor.sprite.sprite_frames.get_frame_count(animation) != expected:
			push_error("Expected the front and rear Usagi diagonal sources to stay distinct")
			quit(1)
			return
	long_eared_actor.play_action("walk", Vector2.RIGHT)
	long_eared_actor.sprite.set_frame_and_progress(1, 0.5)
	long_eared_actor.walking_speed = 45.0
	long_eared_actor.sprite.speed_scale = 0.5
	long_eared_actor.play_action("walk", Vector2(1, 1))
	if long_eared_actor.sprite.animation != "walk_SE" or long_eared_actor.sprite.frame != 1 \
			or not is_equal_approx(long_eared_actor.sprite.frame_progress, 0.5) \
			or long_eared_actor.sprite.speed_scale != 0.5 or long_eared_actor.walking_speed != 45.0:
		push_error("Turning from the side to a front diagonal must preserve stride phase and speed")
		quit(1)
		return
	long_eared_actor.sprite.set_frame_and_progress(2, 0.25)
	long_eared_actor.play_action("walk", Vector2.RIGHT)
	if long_eared_actor.sprite.frame != 2 or not is_equal_approx(long_eared_actor.sprite.frame_progress, 0.25):
		push_error("The front diagonal gait must preserve its step when entering the side")
		quit(1)
		return
	long_eared_actor.play_action("rest", Vector2.RIGHT)
	if long_eared_actor.label_rects()[0].end.y > long_eared_actor.sprite_bounds().position.y - 4.0:
		push_error("The resident name must clear Usagi's upright ears")
		quit(1)
		return
	var additions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		"res://data/idle_game/roster_additions.json"))
	for definition: Dictionary in additions.residents:
		var worker := IdleResident.new()
		root.add_child(worker)
		var selected: Array = content.action_clip_ids + definition.get("action_clip_ids", [])
		worker.configure(definition.id, definition.name, definition.walk, selected, {}, null, definition.action_index)
		worker.play_action("work", Vector2.DOWN)
		var animation := "clip_rakko_dir05_grass_pull_S" if definition.id == "rakko" else "clip_%s_v1_field_work_S" % definition.id
		if worker.sprite.animation != animation or worker.sprite.sprite_frames.get_frame_count(animation) < 2:
			push_error("Expected the resident's field work clip: " + animation)
			quit(1)
			return
	print("IDLE BLENDER WALK: PASS")
	quit()
