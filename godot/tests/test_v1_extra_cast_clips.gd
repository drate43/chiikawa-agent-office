extends SceneTree

const ActionClips := preload("res://scripts/action_clips.gd")
const EXPECTED := {"momonga": 10, "kurimanju": 9, "rakko": 9, "shisa": 9, "kani": 10}


func _initialize() -> void:
	ActionClips.set_roots(["res://assets/candidates/"])
	for character_id in EXPECTED:
		var folder := "res://assets/candidates/%s_action_clips" % character_id
		var index: Variant = _read(folder + "/index.json")
		if not index is Dictionary or String(index.get("character_id", "")) != character_id:
			_fail("bad index for " + character_id)
			return
		var original_entries := []
		for entry in index.clips:
			if String(entry).begins_with(character_id + "_v1_"):
				original_entries.append(entry)
		if original_entries.size() != EXPECTED[character_id]:
			_fail("bad original clip count for " + character_id)
			return
		var clips := ActionClips.new(character_id)
		if clips.is_empty():
			_fail("no loaded clips for " + character_id)
			return
		for entry in original_entries:
			var path: String = folder.path_join(entry)
			var manifest: Variant = _read(path)
			var image_path := path.get_base_dir().path_join(String(manifest.get("sheet_path", "")))
			var image := Image.load_from_file(ProjectSettings.globalize_path(image_path))
			var animation := "clip_%s_S" % manifest.animation_id
			if manifest.character_id != character_id or manifest.distribution_allowed != false or image == null or String(manifest.get("source_sheet_sha256", "")).length() != 64:
				_fail("bad candidate metadata " + path)
				return
			if FileAccess.get_sha256(ProjectSettings.globalize_path(image_path)) != manifest.sheet_sha256:
				_fail("sheet hash mismatch " + path)
				return
			if image.get_width() != 128 * manifest.frames_per_direction or image.get_height() != 128 or image.get_used_rect().size.x == 0:
				_fail("bad sheet size/content " + path)
				return
			if not clips.has_animation(animation) or clips.frames.get_frame_count(animation) != manifest.frames_per_direction:
				_fail("clip did not load " + path)
				return
		var walk_folder := "res://assets/candidates/%s_v1_walk_candidate" % character_id
		var candidate: Variant = _read(walk_folder + "/candidate.json")
		var walk_path := ProjectSettings.globalize_path(walk_folder + "/walk_4dir.png")
		var walk := Image.load_from_file(walk_path)
		if not candidate is Dictionary or candidate.directions_by_row != ["S", "E", "N", "W"] or walk == null:
			_fail("bad four-direction candidate for " + character_id)
			return
		if walk.get_size() != Vector2i(512, 512) or FileAccess.get_sha256(walk_path) != candidate.sheet_sha256:
			_fail("bad four-direction sheet for " + character_id)
			return
		for row in range(4):
			for column in range(4):
				if walk.get_region(Rect2i(column * 128, row * 128, 128, 128)).get_used_rect().size.x == 0:
					_fail("empty walk frame for " + character_id)
					return
		for state in ["open", "closed"]:
			var idle_entry: Dictionary = candidate["idle_" + state]
			var static_path := ProjectSettings.globalize_path(walk_folder + "/" + String(idle_entry.path))
			var static_image := Image.load_from_file(static_path)
			if static_image == null or static_image.get_size() != Vector2i(128, 128) or FileAccess.get_sha256(static_path) != idle_entry.sha256:
				_fail("bad idle candidate for " + character_id)
				return
	print("EXTRA CAST V1 ASSETS PASS: 47 action clips, five 4-direction walks and idle pairs")
	quit()


func _read(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	return null if file == null else JSON.parse_string(file.get_as_text())


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
