extends Node2D

const GROUND_TEXTURE := preload("res://assets/candidates/village_ground_v1/ground.png")
const FOREST_TEXTURE := preload("res://assets/candidates/village_forest_floor_canon_style_v1/forest_floor.png")
const FLORA_TEXTURE := preload("res://assets/candidates/village_meadow_flora_anime_ref_v1/flora.png")
const BENCH_TEXTURE := preload("res://assets/candidates/village_bench_canon_style_v1/bench.png")
const FOREST_OFFSETS: Array[Vector2] = [
	Vector2(-190, -105), Vector2(-120, -125), Vector2(-35, -132), Vector2(55, -126), Vector2(145, -115), Vector2(194, -68),
	Vector2(-202, -5), Vector2(202, 18), Vector2(-193, 84), Vector2(190, 96), Vector2(-160, 132), Vector2(142, 132),
]
const FLORA_OFFSETS: Array[Vector2] = [
	Vector2(-170, -83), Vector2(-113, -112), Vector2(-42, -123), Vector2(42, -119), Vector2(119, -104), Vector2(174, -72),
	Vector2(-184, -24), Vector2(187, 7), Vector2(-171, 65), Vector2(166, 77), Vector2(-119, 109), Vector2(92, 112),
]

var ground_layer: TileMapLayer
var road_layer: TileMapLayer
var forest_layer: TileMapLayer
var flora_layer: TileMapLayer
var furniture_layer: TileMapLayer
var painted_zones: Array[String] = []


func _ready() -> void:
	ground_layer = _add_layer("GroundTexture", -9)
	road_layer = _add_layer("RoadTexture", -4)
	forest_layer = _add_layer("ForestFloor", -4)
	flora_layer = _add_layer("MeadowFlora", -3)
	furniture_layer = _add_layer("Furniture", -4)
	_build_tile_sets()


func configure(zones: Dictionary, paths: Array[PackedVector2Array], world_size: Vector2i, zone_info: Dictionary = {}) -> void:
	ground_layer.clear()
	road_layer.clear()
	forest_layer.clear()
	flora_layer.clear()
	furniture_layer.clear()
	for y in range(ceili(float(world_size.y) / 128.0)):
		for x in range(ceili(float(world_size.x) / 128.0)):
			ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(x, y))
	# The continuous lane surface belongs to VillageArt. Rotated road stamps made
	# a second, snapped road over it and caused seams at curves and junctions.
	for zone_name in ["forest", "battle", "east_trail"]:
		if not zones.has(zone_name) or painted_zones.has(zone_name):
			continue
		for index in range(FOREST_OFFSETS.size()):
			var point: Vector2 = zones[zone_name] + FOREST_OFFSETS[index]
			if not Rect2(Vector2.ZERO, Vector2(world_size)).encloses(Rect2(point - Vector2(88, 48), Vector2(176, 96))):
				continue
			if _near_path(point, paths, 92.0) or _overlaps_work_area(forest_layer.map_to_local(forest_layer.local_to_map(point)), Vector2(110, 56), zone_info, zone_name):
				continue
			forest_layer.set_cell(forest_layer.local_to_map(point), 0, Vector2i(index % 2, 0))
	for zone_name in ["meadow", "forest", "east_trail"]:
		if not zones.has(zone_name) or painted_zones.has(zone_name):
			continue
		for offset in FLORA_OFFSETS:
			var point: Vector2 = zones[zone_name] + offset
			if not Rect2(Vector2.ZERO, Vector2(world_size)).encloses(Rect2(point - Vector2(80, 32), Vector2(160, 64))):
				continue
			if _near_path(point, paths, 80.0) or _overlaps_work_area(flora_layer.map_to_local(flora_layer.local_to_map(point)), Vector2(104, 34), zone_info, zone_name):
				continue
			flora_layer.set_cell(flora_layer.local_to_map(point), 0, Vector2i.ZERO)
	furniture_layer.set_cell(furniture_layer.local_to_map(zones["rest"] + Vector2(230, 100)), 0, Vector2i.ZERO)
	# Left of the ramen booth: the old (-35, -42) spot sits under the enlarged booth art.
	furniture_layer.set_cell(furniture_layer.local_to_map(zones["east_trail"] + Vector2(-150, -60)), 0, Vector2i.ZERO)
	if zones.has("outer_living"):
		furniture_layer.set_cell(furniture_layer.local_to_map(zones.outer_living + Vector2(0, 125)), 0, Vector2i.ZERO)


func _add_layer(layer_name: String, depth: int) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.z_index = depth
	add_child(layer)
	return layer


func _build_tile_sets() -> void:
	var ground_image := GROUND_TEXTURE.get_image()
	ground_image.convert(Image.FORMAT_RGBA8)
	ground_image.resize(2304, 1280, Image.INTERPOLATE_BILINEAR)
	var ground_atlas := Image.create(2304, 1280, false, Image.FORMAT_RGBA8)
	ground_atlas.blit_rect(ground_image, Rect2i(Vector2i.ZERO, ground_image.get_size()), Vector2i.ZERO)
	ground_layer.tile_set = _make_tile_set(ground_atlas, Vector2i(128, 128), Vector2i(18, 10))
	ground_layer.modulate = Color(0.98, 0.99, 0.92, 1.0)

	var forest_image := FOREST_TEXTURE.get_image().get_region(Rect2i(44, 75, 1769, 729))
	forest_image.resize(100, 48, Image.INTERPOLATE_BILINEAR)
	var forest_atlas := Image.create(320, 80, false, Image.FORMAT_RGBA8)
	forest_atlas.blit_rect(forest_image, Rect2i(0, 0, 100, 48), Vector2i(30, 16))
	forest_image.flip_x()
	forest_atlas.blit_rect(forest_image, Rect2i(0, 0, 100, 48), Vector2i(190, 16))
	forest_layer.tile_set = _make_tile_set(forest_atlas, Vector2i(16, 16), Vector2i(2, 1), Vector2i(160, 80))
	forest_layer.modulate.a = 0.55

	var flora_image := FLORA_TEXTURE.get_image().get_region(Rect2i(25, 285, 1735, 425))
	flora_image.resize(100, 26, Image.INTERPOLATE_BILINEAR)
	var flora_atlas := Image.create(144, 48, false, Image.FORMAT_RGBA8)
	flora_atlas.blit_rect(flora_image, Rect2i(0, 0, 100, 26), Vector2i(22, 11))
	flora_layer.tile_set = _make_tile_set(flora_atlas, Vector2i(16, 16), Vector2i.ONE, Vector2i(144, 48))
	flora_layer.modulate.a = 0.60

	var bench_image := BENCH_TEXTURE.get_image().get_region(Rect2i(368, 324, 983, 451))
	bench_image.convert(Image.FORMAT_RGBA8)
	bench_image.resize(84, 40, Image.INTERPOLATE_BILINEAR)
	var bench_atlas := Image.create(96, 48, false, Image.FORMAT_RGBA8)
	bench_atlas.blit_rect(bench_image, Rect2i(0, 0, 84, 40), Vector2i(6, 4))
	furniture_layer.tile_set = _make_tile_set(bench_atlas, Vector2i(16, 16), Vector2i.ONE, Vector2i(96, 48))


func _make_tile_set(atlas: Image, cell_size: Vector2i, count: Vector2i, region_size: Vector2i = Vector2i.ZERO) -> TileSet:
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(atlas)
	source.texture_region_size = cell_size if region_size == Vector2i.ZERO else region_size
	for y in range(count.y):
		for x in range(count.x):
			source.create_tile(Vector2i(x, y))
	var tile_set := TileSet.new()
	tile_set.tile_size = cell_size
	tile_set.add_source(source, 0)
	return tile_set


func _near_path(point: Vector2, paths: Array[PackedVector2Array], width: float) -> bool:
	for path in paths:
		for index in range(path.size() - 1):
			var start := path[index]
			var end := path[index + 1]
			var factor := clampf((point - start).dot(end - start) / (end - start).length_squared(), 0.0, 1.0)
			if point.distance_to(start.lerp(end, factor)) < width:
				return true
	return false


func _overlaps_work_area(center: Vector2, footprint: Vector2, zone_info: Dictionary, decoration_zone: String) -> bool:
	# Include the complete painted tile and a small margin outside the work bounds.
	var painted_rect := Rect2(center - footprint * 0.5, footprint)
	for zone_name in zone_info:
		var info: Dictionary = zone_info[zone_name]
		if info.get("supportedActivities", []).is_empty():
			continue
		if zone_name == decoration_zone:
			for action_position in info.get("interactionPositions", []):
				if painted_rect.grow(22.0).has_point(action_position):
					return true
			continue
		var bounds: Rect2 = info["bounds"]
		if painted_rect.intersects(bounds.grow(24.0)):
			return true
	return false
