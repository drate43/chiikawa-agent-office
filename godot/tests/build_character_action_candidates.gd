extends SceneTree

const CANDIDATES := {
	"hachiware": {"folder": "hachiware_actions_v2", "height": 85, "animation": "cheerful_grass_pull_N", "front_animation": "cheerful_grass_pull_S"},
	"usagi": {"folder": "usagi_actions_v3", "height": 112, "animation": "energetic_grass_pull_N"},
}
const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const BASELINE := 114


func _initialize() -> void:
	for character_id in CANDIDATES:
		if not _build_character(String(character_id), CANDIDATES[character_id]):
			quit(1)
			return
	print("CHARACTER ACTION CANDIDATES BUILT: hachiware, usagi")
	quit(0)


func _build_character(character_id: String, spec: Dictionary) -> bool:
	var folder: String = "res://assets/candidates/" + spec.folder + "/"
	var ready: Image = Image.load_from_file(ProjectSettings.globalize_path(folder + "raw/rear_ready.png"))
	if ready == null or ready.is_empty():
		push_error("Missing rear ready image: " + folder)
		return false
	var ready_rect := _alpha_rect(ready)
	if ready_rect.size == Vector2i.ZERO:
		push_error("Empty ready image: " + folder)
		return false
	var scale: float = float(spec.height) / float(ready_rect.size.y)
	var action_frames := SpriteFrames.new()
	var action_name: String = spec.animation
	action_frames.add_animation(action_name)
	action_frames.set_animation_loop(action_name, true)
	for source_name in ["rear_ready", "rear_grip", "rear_tug", "rear_ready"]:
		var raw: Image = Image.load_from_file(ProjectSettings.globalize_path(folder + "raw/" + source_name + ".png"))
		if raw == null or raw.is_empty():
			push_error("Missing image: " + folder + source_name)
			return false
		var frame := _normalize(raw, scale)
		if frame == null:
			push_error("Invalid frame: " + folder + source_name)
			return false
		var frame_index: int = action_frames.get_frame_count(action_name)
		if frame.save_png(ProjectSettings.globalize_path(folder + "frame_%d.png" % frame_index)) != OK:
			return false
		action_frames.add_frame(action_name, ImageTexture.create_from_image(frame))
	if spec.has("front_animation"):
		var front_keypose := Image.load_from_file(ProjectSettings.globalize_path(folder + "raw/front_grass_pull.png"))
		if front_keypose == null or front_keypose.is_empty() or not front_keypose.detect_alpha():
			push_error("Missing transparent front keypose: " + folder)
			return false
		var front_frame := _normalize(front_keypose, float(spec.height) / float(maxi(1, _alpha_rect(front_keypose).size.y)))
		if front_frame == null or front_frame.save_png(ProjectSettings.globalize_path(folder + "frame_S.png")) != OK:
			return false
		var front_name: String = spec.front_animation
		action_frames.add_animation(front_name)
		action_frames.add_frame(front_name, ImageTexture.create_from_image(front_frame))
	if ResourceSaver.save(action_frames, folder + "actions.res") != OK:
		return false
	var front_raw := Image.load_from_file(ProjectSettings.globalize_path(folder + "raw/front_idle.png"))
	var side_raw := Image.load_from_file(ProjectSettings.globalize_path(folder + "raw/side_idle.png"))
	var front := _normalize(front_raw, float(spec.height) / float(max(1, _alpha_rect(front_raw).size.y)))
	var side := _normalize(side_raw, float(spec.height) / float(max(1, _alpha_rect(side_raw).size.y)))
	var rear := _normalize(ready, scale)
	if front == null or side == null or rear == null:
		return false
	var left: Image = side.duplicate()
	left.flip_x()
	var views := {"N": rear, "NE": rear, "E": side, "SE": side, "S": front, "SW": left, "W": left, "NW": rear}
	var movement := SpriteFrames.new()
	for direction in DIRECTIONS:
		var view: Image = views[direction]
		var idle_name: String = "idle_" + direction
		var walk_name: String = "walk_" + direction
		movement.add_animation(idle_name)
		movement.add_frame(idle_name, ImageTexture.create_from_image(view))
		movement.add_animation(walk_name)
		movement.set_animation_speed(walk_name, 6.0)
		movement.add_frame(walk_name, ImageTexture.create_from_image(view))
		var lifted := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		lifted.fill(Color.TRANSPARENT)
		lifted.blit_rect(view, Rect2i(Vector2i.ZERO, Vector2i(128, 128)), Vector2i(0, -2))
		movement.add_frame(walk_name, ImageTexture.create_from_image(lifted))
	if ResourceSaver.save(movement, folder + "walk_placeholder.res") != OK:
		return false
	print(character_id + ": 4 action frames + 8-direction movement placeholders")
	return true


func _alpha_rect(image: Image) -> Rect2i:
	var min_x := image.get_width()
	var min_y := image.get_height()
	var max_x := -1
	var max_y := -1
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a < 0.08:
				continue
			min_x = mini(min_x, x)
			min_y = mini(min_y, y)
			max_x = maxi(max_x, x)
			max_y = maxi(max_y, y)
	if max_x < min_x:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


func _normalize(source: Image, scale: float) -> Image:
	if source == null or source.is_empty():
		return null
	source.convert(Image.FORMAT_RGBA8)
	var crop_rect := _alpha_rect(source)
	if crop_rect.size == Vector2i.ZERO:
		return null
	var actual_scale := minf(scale, minf(120.0 / float(crop_rect.size.x), 112.0 / float(crop_rect.size.y)))
	var size := Vector2i(roundi(crop_rect.size.x * actual_scale), roundi(crop_rect.size.y * actual_scale))
	var crop := source.get_region(crop_rect)
	crop.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var result := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	result.fill(Color.TRANSPARENT)
	result.blit_rect(crop, Rect2i(Vector2i.ZERO, size), Vector2i((128 - size.x) / 2, BASELINE - size.y))
	for y in range(128):
		for x in range(128):
			if result.get_pixel(x, y).a < 0.04:
				result.set_pixel(x, y, Color.TRANSPARENT)
	return result
