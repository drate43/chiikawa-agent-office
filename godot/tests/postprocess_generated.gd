extends SceneTree
# Generated-image postprocess: N poses on a white (soft-shadow) sheet -> N transparent 128x128 PNGs on the contract foot pivot.
# godot --headless --path godot --script res://tests/postprocess_generated.gd -- res://path/to/postprocess_spec.json
# Spec keys: input (JPG/PNG), output_dir, name_pattern (e.g. "walk_S_%d.png", index from 0, row-major),
# columns, rows (default 1), target_height (mean body height in px), body_fill ([r,g,b], default cream 248,247,245),
# body_tolerance (7), shadow_luma_min (180), chroma_max (14), speck_min_area (40).
# Background = flood fill from the image border through near-white and low-chroma grey (shadow) pixels, never through
# body_fill-coloured pixels, so the cream body survives gaps in the outline. Outputs are unapproved candidates.

const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const ALPHA_FLOOR := 16


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		_fail("Usage: -- <res://path/to/postprocess_spec.json>")
		return
	var file := FileAccess.open(args[0], FileAccess.READ)
	var spec = null if file == null else JSON.parse_string(file.get_as_text())
	if not spec is Dictionary or not spec.has_all(["input", "output_dir", "name_pattern", "columns", "target_height"]):
		_fail("Spec could not load or lacks input/output_dir/name_pattern/columns/target_height")
		return
	var image := Image.load_from_file(ProjectSettings.globalize_path(spec.input))
	if image == null:
		_fail("Input could not load: " + String(spec.input))
		return
	image.convert(Image.FORMAT_RGBA8)
	var width := image.get_width()
	var height := image.get_height()
	var data := image.get_data()
	_remove_background(data, width, height, spec)
	_remove_specks(data, width, height, int(spec.get("speck_min_area", 40)))
	image = Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, data)

	var columns := int(spec.columns)
	var rows := int(spec.get("rows", 1))
	var crops: Array[Image] = []
	for row in range(rows):
		for column in range(columns):
			var cell := Rect2i(column * width / columns, row * height / rows, width / columns, height / rows)
			var used := image.get_region(cell).get_used_rect()
			if used.size.x == 0:
				_fail("Cell %d,%d has no pose after background removal" % [column, row])
				return
			crops.append(image.get_region(Rect2i(cell.position + used.position, used.size)))
	var mean_height := 0.0
	for crop in crops:
		mean_height += crop.get_height()
	mean_height /= crops.size()
	var factor := float(spec.target_height) / mean_height # one factor for every pose
	var outline := _outline_color(crops)

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(spec.output_dir))
	var size := FrameGeometry.FRAME_SIZE
	for index in range(crops.size()):
		var crop: Image = crops[index]
		# Transparent pixels take the outline colour so resampling never bleeds white into the edge.
		var pixels := crop.get_data()
		for offset in range(0, pixels.size(), 4):
			if pixels[offset + 3] == 0:
				pixels[offset] = int(outline.r8)
				pixels[offset + 1] = int(outline.g8)
				pixels[offset + 2] = int(outline.b8)
		crop = Image.create_from_data(crop.get_width(), crop.get_height(), false, Image.FORMAT_RGBA8, pixels)
		crop.resize(maxi(1, roundi(crop.get_width() * factor)), maxi(1, roundi(crop.get_height() * factor)), Image.INTERPOLATE_LANCZOS)
		var placed := _place_on_pivot(crop)
		if placed == null:
			_fail("Pose %d does not fit the %dpx frame at target_height %s" % [index, size, spec.target_height])
			return
		var path := ProjectSettings.globalize_path(String(spec.output_dir).path_join(String(spec.name_pattern) % index))
		if placed.save_png(path) != OK:
			_fail("Could not save " + path)
			return
		print("POSTPROCESS pose %d: body %dx%d -> %s" % [index, crop.get_width(), crop.get_height(), placed.get_used_rect()])
	print("POSTPROCESS PASS: %d poses, factor %.3f, outline %s" % [crops.size(), factor, outline.to_html(false)])
	quit(0)


# Flood fill from the border; background pixels get alpha 0 (data is RGBA8 bytes).
func _remove_background(data: PackedByteArray, width: int, height: int, spec: Dictionary) -> void:
	var fill: Array = spec.get("body_fill", [248, 247, 245])
	var tolerance_sq := pow(float(spec.get("body_tolerance", 7)), 2)
	var luma_min := int(spec.get("shadow_luma_min", 180))
	var chroma_max := int(spec.get("chroma_max", 14))
	var background := PackedByteArray()
	background.resize(width * height)
	var stack := PackedInt32Array()
	for x in range(width):
		stack.append(x)
		stack.append((height - 1) * width + x)
	for y in range(height):
		stack.append(y * width)
		stack.append(y * width + width - 1)
	while not stack.is_empty():
		var at := stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if background[at] == 1:
			continue
		var offset := at * 4
		var r: int = data[offset]
		var g: int = data[offset + 1]
		var b: int = data[offset + 2]
		var mx := maxi(r, maxi(g, b))
		var mn := mini(r, mini(g, b))
		var distance_sq := pow(r - int(fill[0]), 2) + pow(g - int(fill[1]), 2) + pow(b - int(fill[2]), 2)
		if distance_sq <= tolerance_sq or mx - mn > chroma_max or (r * 299 + g * 587 + b * 114) / 1000 < luma_min:
			continue
		background[at] = 1
		var x := at % width
		if x > 0:
			stack.append(at - 1)
		if x < width - 1:
			stack.append(at + 1)
		if at >= width:
			stack.append(at - width)
		if at < width * (height - 1):
			stack.append(at + width)
	for at in range(width * height):
		if background[at] == 1:
			data[at * 4 + 3] = 0


# Drops opaque 8-connected islands smaller than min_area (JPEG specks, shadow remnants).
func _remove_specks(data: PackedByteArray, width: int, height: int, min_area: int) -> void:
	var seen := PackedByteArray()
	seen.resize(width * height)
	for start in range(width * height):
		if seen[start] == 1 or data[start * 4 + 3] == 0:
			continue
		var island := PackedInt32Array([start])
		var stack := PackedInt32Array([start])
		seen[start] = 1
		while not stack.is_empty():
			var at := stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			var x := at % width
			var y := at / width
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx := x + dx
					var ny := y + dy
					if nx < 0 or ny < 0 or nx >= width or ny >= height:
						continue
					var next := ny * width + nx
					if seen[next] == 0 and data[next * 4 + 3] != 0:
						seen[next] = 1
						stack.append(next)
						island.append(next)
		if island.size() < min_area:
			for at in island:
				data[at * 4 + 3] = 0


# Average colour of the dark outline pixels across all poses.
func _outline_color(crops: Array[Image]) -> Color:
	var sum := Vector3.ZERO
	var count := 0
	for crop in crops:
		var pixels := crop.get_data()
		for offset in range(0, pixels.size(), 4):
			if pixels[offset + 3] != 0 and (pixels[offset] * 299 + pixels[offset + 1] * 587 + pixels[offset + 2] * 114) / 1000 < 90:
				sum += Vector3(pixels[offset], pixels[offset + 1], pixels[offset + 2])
				count += 1
	return Color.from_rgba8(roundi(sum.x / count), roundi(sum.y / count), roundi(sum.z / count)) if count > 0 else Color.BLACK


# Feet bottom on the pivot row (last opaque row = pivot.y - 1, as the existing walk frames), alpha mass centre on pivot.x.
func _place_on_pivot(pose: Image) -> Image:
	var width := pose.get_width()
	var height := pose.get_height()
	var pixels := pose.get_data()
	var mass := 0.0
	var weight := 0.0
	for y in range(height):
		for x in range(width):
			var alpha: int = pixels[(y * width + x) * 4 + 3]
			if alpha < ALPHA_FLOOR:
				pixels[(y * width + x) * 4 + 3] = 0
			else:
				mass += x * alpha
				weight += alpha
	pose = Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, pixels)
	var used := pose.get_used_rect()
	var size := FrameGeometry.FRAME_SIZE
	var left := int(FrameGeometry.FOOT_PIVOT.x) - roundi(mass / weight)
	var top := int(FrameGeometry.FOOT_PIVOT.y) - (used.position.y + used.size.y)
	if used.size.x == 0 or left + used.position.x < 0 or left + used.end.x > size or top + used.position.y < 0:
		return null
	var frame := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	frame.blit_rect(pose, Rect2i(0, 0, width, height), Vector2i(left, top))
	return frame


func _fail(message: String) -> void:
	push_error("POSTPROCESS FAIL: " + message)
	quit(1)
