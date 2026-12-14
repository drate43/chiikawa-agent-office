extends SceneTree
# Compare the source art at the same on-screen size, before texture filtering.
const VILLAGE := preload("res://data/idle_game/village.json")
const EXTRA := preload("res://data/idle_game/roster_additions.json")
const ROOMS := preload("res://data/idle_game/room_poses.json")
const PERSONAL := preload("res://assets/candidates/v2_personal_motion/SOURCE.json")
const GEOMETRY := preload("res://scripts/frame_geometry.gd")
const ACTIONS := preload("res://scripts/action_clips.gd")
const INK := Color("#432b2a")
# Half a texel in a 4x close-up sheet, expressed at native village size.
const TOLERANCE := 0.125
var failures := 0
var total := 0


func _initialize() -> void:
	var residents: Array = VILLAGE.data.residents + EXTRA.data.residents
	for actor: Dictionary in residents:
		_check_resident(actor)
	print("Resident outlines: %d residents, %d frames, %d failures" % [residents.size(), total, failures])
	quit(1 if failures or not total else 0)


func _check_resident(actor: Dictionary) -> void:
	var id: String = actor.id
	var frames := load(actor.walk) as SpriteFrames
	var scale := GEOMETRY.fit_scale(frames)
	var actions := ACTIONS.new(id, [], actor.action_index)
	var clips := {}
	var walking := PackedFloat32Array()
	for bank: SpriteFrames in [frames, actions.frames]:
		for name in bank.get_animation_names():
			var widths := PackedFloat32Array()
			for i in bank.get_frame_count(name):
				widths.append(_measure(bank.get_frame_texture(name, i).get_image(), scale))
			if name.begins_with("walk_"):
				walking.append_array(widths)
			clips[name] = widths
	for entry: Dictionary in PERSONAL.data.sprites:
		var key := String(entry.path).get_file().get_basename()
		if key == id or key.begins_with(id + "_"):
			clips["personal/" + key] = _sheet(entry.path, scale)
	for name in ROOMS.data[id]:
		clips["room/" + name] = _sheet(ROOMS.data[id][name], scale)
	if walking.is_empty() or actions.is_empty() or not clips.has("personal/" + id):
		push_error("%s has incomplete motion banks" % id)
		failures += 1
		return
	walking.sort()
	var reference := walking[walking.size() >> 1]
	var worst := 0.0
	for name in clips:
		var widths: PackedFloat32Array = clips[name]
		total += widths.size()
		if widths.is_empty() or widths.has(0.0):
			push_error("%s/%s has an unmeasurable outline" % [id, name])
			failures += 1
			continue
		widths.sort()
		var width := widths[widths.size() >> 1]
		var delta := absf(width - reference)
		worst = maxf(worst, delta)
		if delta > TOLERANCE:
			push_error("%s/%s: %.3f px, walk %.3f px" % [id, name, width, reference])
			failures += 1
	print("%s: walk %.3f px, max clip difference %.3f px" % [id, reference, worst])


func _sheet(path: String, scale: float) -> PackedFloat32Array:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	var result := PackedFloat32Array()
	if not image or image.is_empty() or image.get_width() % image.get_height():
		return result
	var size := image.get_height()
	for column in range(0, image.get_width(), size):
		var frame := image.get_region(Rect2i(column, 0, size, size))
		result.append(_measure(frame, scale * GEOMETRY.FRAME_SIZE / size))
	return result


# Measure only shallow slopes over a flat fill. Feet, props and internal ink
# make the lower edge and narrow tips unreliable for silhouette thickness.
func _measure(image: Image, scale: float) -> float:
	var box := image.get_used_rect()
	var values := PackedFloat32Array()
	var pitch := maxi(1, roundi(1.5 / scale))
	for axis: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var jump := Vector2i.RIGHT if axis.y else Vector2i.DOWN
		var span := box.size.x if axis.y else box.size.y
		var base := box.position + Vector2i(box.size.x - 1, 0) if axis.x == -1 else box.position
		var samples: Array[Vector2] = []
		for j in range(0, span, pitch):
			samples.append(_scan(image, box, base + j * jump, axis, scale))
		for k in range(1, samples.size() - 1):
			if samples[k - 1].y <= 0 or samples[k].y <= 0 or samples[k + 1].y <= 0:
				continue
			var slope := (samples[k + 1].x - samples[k - 1].x) / (2 * pitch)
			if absf(slope) < 0.5:
				values.append(samples[k].y * scale / sqrt(1.0 + slope * slope))
	values.sort()
	return values[values.size() >> 1] if not values.is_empty() else 0.0


# Return the subpixel boundary and accumulated ink coverage along one ray.
func _scan(image: Image, box: Rect2i, start: Vector2i, axis: Vector2i, scale: float) -> Vector2:
	var p := start
	while box.has_point(p) and image.get_pixelv(p).a < 0.025:
		p += axis
	if not box.has_point(p + axis * ceili(5.0 / scale)):
		return Vector2.ZERO
	var fill := image.get_pixelv(p + axis * roundi(4.0 / scale))
	var near := image.get_pixelv(p + axis * roundi(3.0 / scale))
	var channel := 2 if fill.r < fill.b else 0
	var contrast: float = fill[channel] - INK[channel]
	if fill.a < 0.95 or near.a < 0.95 or absf(fill.v - near.v) > 0.055 or contrast < 0.25:
		return Vector2.ZERO
	var edge := Vector2(p - start).dot(Vector2(axis))
	var coverage := 0.0
	for distance in roundi(3.0 / scale) + 1:
		var pixel := image.get_pixelv(p + axis * distance)
		edge += 1.0 - pixel.a
		coverage += pixel.a * clampf((fill[channel] - pixel[channel]) / contrast, 0.0, 1.0)
	return Vector2(edge, coverage)
