extends Node2D

const DATA_PATH := "res://data/district_scenery.json"
var plates: Array[Dictionary] = []
var booths: Array[Dictionary] = []
var solid_rects: Array[Rect2] = []
var active_zones: Array[String] = []
var active_booths: Array[String] = []
var covered_rects: Array[Rect2] = []
var booth_layer: Node2D
var texture_cache: Dictionary = {}
var ground_texture: Texture2D
var ground_bounds := Rect2()
var ground_washes: Array[Dictionary] = []


func _ready() -> void:
	z_index = -6
	booth_layer = Node2D.new()
	booth_layer.name = "Booths"
	# Buildings sit above the landscape art (-2), below characters (0).
	booth_layer.z_index = 5
	add_child(booth_layer)
	booth_layer.draw.connect(_draw_booths)


func configure(zones: Dictionary, staff: Array, world_size: Vector2i) -> void:
	plates.clear()
	booths.clear()
	solid_rects.clear()
	active_zones.clear()
	active_booths.clear()
	covered_rects.clear()
	ground_washes.clear()
	for child in get_children():
		if child is StaticBody2D:
			remove_child(child)
			child.queue_free()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	ground_texture = null
	if data.has("ground"):
		ground_texture = _texture(data.ground.texture)
		ground_bounds = _rect(data.ground.rect)
	for entry in data.get("ground_washes", []):
		if zones.has(entry.zone):
			ground_washes.append({
				"center": zones[entry.zone] + Vector2(float(entry.offset[0]), float(entry.offset[1])),
				"radius": Vector2(float(entry.radius[0]), float(entry.radius[1])),
				"color": Color(entry.color, float(entry.opacity)),
				"outline": entry.outline,
			})
	for entry in data.get("plates", []):
		if not zones.has(entry.zone):
			continue
		var texture := _texture(entry.texture)
		if texture == null:
			continue
		var bounds := _rect(entry.rect)
		bounds.position += zones[entry.zone]
		bounds.position.x = clampf(bounds.position.x, 0.0, maxf(0.0, world_size.x - bounds.size.x))
		bounds.position.y = clampf(bounds.position.y, 0.0, maxf(0.0, world_size.y - bounds.size.y))
		var draw_plate: bool = entry.get("draw", true)
		var cover_plate: bool = entry.get("cover", draw_plate)
		plates.append({"texture": texture, "rect": bounds, "zone": entry.zone, "draw": draw_plate, "cover": cover_plate})
		if draw_plate:
			active_zones.append(entry.zone)
		if cover_plate:
			covered_rects.append(bounds)
		for local in entry.get("solids", []):
			var solid := _rect(local)
			solid.position += zones[entry.zone]
			_add_solid(solid, world_size)
	for entry in data.get("booths", []):
		for person in staff:
			if person.id != entry.staff:
				continue
			var texture := _texture(entry.texture)
			if texture == null:
				continue
			var size := Vector2(float(entry.size[0]), float(entry.size[1]))
			var anchor := Vector2(float(entry.anchor[0]), float(entry.anchor[1]))
			var bounds := Rect2(person.position - anchor * size, size)
			booths.append({"texture": texture, "rect": bounds, "staff": entry.staff})
			active_booths.append(entry.staff)
			covered_rects.append(bounds)
			for local in entry.get("solids", []):
				var solid := _rect(local)
				solid.position += person.position
				_add_solid(solid, world_size)
	queue_redraw()
	booth_layer.queue_redraw()


func replaces_decoration(point: Vector2) -> bool:
	for bounds in covered_rects:
		if bounds.has_point(point):
			return true
	return false


func _add_solid(bounds: Rect2, world_size: Vector2i) -> void:
	if not Rect2(Vector2.ZERO, Vector2(world_size)).encloses(bounds):
		return
	solid_rects.append(bounds)
	var body := StaticBody2D.new()
	body.position = bounds.get_center()
	body.collision_layer = 4
	body.collision_mask = 0
	var collision := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = bounds.size
	collision.shape = rectangle
	body.add_child(collision)
	add_child(body)


func _rect(value: Array) -> Rect2:
	return Rect2(float(value[0]), float(value[1]), float(value[2]), float(value[3]))


func _texture(path: String) -> Texture2D:
	if texture_cache.has(path):
		return texture_cache[path]
	if ResourceLoader.exists(path):
		var texture := load(path) as Texture2D
		texture_cache[path] = texture
		return texture
	if FileAccess.file_exists(path):
		var source := Image.load_from_file(ProjectSettings.globalize_path(path))
		var texture := ImageTexture.create_from_image(source) if source != null else null
		texture_cache[path] = texture
		return texture
	return null


func _draw() -> void:
	if ground_texture != null:
		draw_texture_rect(ground_texture, ground_bounds, false)
	for wash in ground_washes:
		_draw_ground_wash(wash)
	for plate in plates:
		if plate.draw:
			draw_texture_rect(plate.texture, plate.rect, false)


func _draw_booths() -> void:
	for booth in booths:
		booth_layer.draw_texture_rect(booth.texture, booth.rect, false)


func _draw_ground_wash(wash: Dictionary) -> void:
	# Irregular translucent edges blend each clearing into the shared landscape.
	var center: Vector2 = wash.center
	var radius: Vector2 = wash.radius
	var tint: Color = wash.color
	var edge := Color(tint, 0.0)
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	for point in wash.outline:
		var direction := Vector2(float(point[0]) * radius.x, float(point[1]) * radius.y)
		inner.append(center + direction * 0.80)
		outer.append(center + direction)
	draw_colored_polygon(inner, tint)
	for index in range(inner.size()):
		var next := (index + 1) % inner.size()
		draw_polygon(PackedVector2Array([inner[index], inner[next], outer[next], outer[index]]), PackedColorArray([tint, tint, edge, edge]))
