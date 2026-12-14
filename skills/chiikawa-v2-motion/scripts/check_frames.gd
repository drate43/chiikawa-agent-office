extends SceneTree

# Inspect packed pixels, not the full-resolution Blender intermediates.
const FACINGS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const VILLAGE := preload("res://data/idle_game/village.json")
const EXTRA := preload("res://data/idle_game/roster_additions.json")
const ROOMS := preload("res://assets/candidates/v2_venue_poses/SOURCE.json")
const PERSONAL := preload("res://assets/candidates/v2_personal_motion/SOURCE.json")

var issues := 0
var checked := 0
var margin := 10000


func _invalid(message: String) -> void:
	issues += 1
	push_error(message)


func _check_frame(image: Image, label: String, foot_y := -1) -> void:
	checked += 1
	var rect := image.get_used_rect()
	var space := mini(mini(rect.position.x, rect.position.y),
		mini(image.get_width() - rect.end.x, image.get_height() - rect.end.y))
	margin = mini(margin, space)
	if rect.size.x < 2 or rect.size.y < 2 or space <= 0 or (foot_y >= 0 and rect.end.y != foot_y):
		_invalid("%s has bounds %s, expected a clear margin%s" % [
			label, rect, " and foot at %d" % foot_y if foot_y >= 0 else ""])


# Review the packed tail against the foot pivot, including the venue close-ups.
func _momonga_back(image: Image, facing: String, label: String) -> void:
	if facing not in ["N", "NE", "NW"]:
		return
	var bounds := image.get_used_rect()
	var plume := Rect2i()
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.9 and pixel.b > 0.88 and pixel.b - pixel.r > 0.12:
				if not plume.has_area():
					plume = Rect2i(x, y, 1, 1)
				else:
					plume = plume.merge(Rect2i(x, y, 1, 1))
	var dx := (plume.get_center().x - image.get_width() * 0.5) / float(maxi(1, bounds.size.x))
	var width := plume.size.x / float(maxi(1, bounds.size.x))
	if not plume.has_area() or plume.position.y <= bounds.position.y or plume.end.y >= bounds.end.y:
		_invalid("%s tail should leave the ears and feet visible (%s)" % [label, plume])
	elif facing == "N" and (absf(dx) > 0.09 or width < 0.35 or width > 0.62):
		_invalid("%s tail is off centre or too wide/narrow (%.2f, %.2f)" % [label, dx, width])
	elif (facing == "NE" and dx >= -0.10) or (facing == "NW" and dx <= 0.10):
		_invalid("%s tail should follow behind the turn (%.2f)" % [label, dx])


func _sheet(path: String, side: int, columns: int, rows := 1) -> void:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null or image.get_size() != Vector2i(columns, rows) * side or columns < 1 or rows < 1:
		_invalid("Missing or inconsistent sheet size for " + path)
		return
	for y in rows:
		for x in columns:
			var cell := Rect2i(x * side, y * side, side, side)
			var frame := image.get_region(cell)
			var label := "%s[%d,%d]" % [path, x, y]
			_check_frame(frame, label)
			if path.get_base_dir().get_file() == "momonga" and path.get_file().begins_with("idle_"):
				_momonga_back(frame, path.get_file().get_basename().trim_prefix("idle_"), label)


func _resident(person: Dictionary) -> void:
	var walk := load(person.walk) as SpriteFrames
	if walk == null:
		_invalid("No walk resource for " + String(person.id))
		return
	for direction in FACINGS:
		for prefix in ["walk_", "idle_"]:
			var animation: String = prefix + direction
			if not walk.has_animation(animation) or walk.get_frame_count(animation) == 0:
				_invalid("No frames for %s %s" % [person.id, animation])
				continue
			for i in walk.get_frame_count(animation):
				var texture := walk.get_frame_texture(animation, i)
				var label := "%s %s[%d]" % [person.id, animation, i]
				if texture == null:
					_invalid("Empty texture for " + label)
				else:
					var frame := texture.get_image()
					_check_frame(frame, label, 114)
					if person.id == "momonga":
						_momonga_back(frame, direction, label)
	var folder := String(person.action_index).get_base_dir()
	var index := load(person.action_index) as JSON
	if index == null or index.data.clips.is_empty():
		_invalid("No actions for " + String(person.id))
		return
	for entry: String in index.data.clips:
		var path := folder.path_join(entry)
		var metadata := load(path) as JSON
		if metadata == null:
			_invalid("Missing clip " + path)
			continue
		var clip: Dictionary = metadata.data
		_sheet(path.get_base_dir().path_join(clip.sheet_path), int(clip.frame_size),
			int(clip.frames_per_direction), clip.directions.size())


func _initialize() -> void:
	for person: Dictionary in VILLAGE.data.residents + EXTRA.data.residents:
		_resident(person)
	for manifest: JSON in [ROOMS, PERSONAL]:
		for sheet: Dictionary in manifest.data.sprites:
			_sheet(sheet.path, int(manifest.data.frame_size), int(sheet.frames))
	print("Packed frames: %d, minimum margin: %d px, issues: %d" % [checked, margin, issues])
	quit(1 if issues > 0 or checked == 0 else 0)
