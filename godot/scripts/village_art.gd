extends Node2D

const FOREST_TREE_ART := preload("res://scripts/village_prop.gd")
const GRASS_DARK := Color("#87b97b")
const BOOKSHELF_TEXTURE := preload("res://assets/candidates/village_bookshelf_20261030/bookshelf_original.png")
const STUDY_TABLE_TEXTURE := preload("res://assets/candidates/village_study_table_v1/table.png")
const STUDY_READING_SPOT_TEXTURE := preload("res://assets/candidates/study_reading_spot_soft_20261030/spot_100x55.png")
const REST_MAT_TEXTURE := preload("res://assets/candidates/village_rest_mat_20261030/mat.png")
# Keep the woven edge/fringe; omit the source's large transparent upper/lower margins.
const REST_MAT_SOURCE := Rect2(16, 220, 1589, 610)
const ROUND_SHELTER_TEXTURE := preload("res://assets/candidates/village_round_shelter_v1/shelter.png")
const CHIIKAWA_HOME_TEXTURE := preload("res://assets/candidates/village_chiikawa_home_v1/chiikawa_home_readable.png")
const VINE_COTTAGE_TEXTURE := preload("res://assets/candidates/village_life_generated_v1/vine_cottage.png")
const GRASS_COUNTER_TEXTURE := preload("res://assets/candidates/village_life_generated_v1/grass_counter.png")
const NOODLE_COUNTER_TEXTURE := preload("res://assets/candidates/village_life_generated_v1/noodle_counter.png")
const POUCH_COUNTER_TEXTURE := preload("res://assets/candidates/village_life_generated_v1/pouch_counter.png")
const REQUEST_BOARD_TEXTURE := preload("res://assets/candidates/village_request_board_v1/board.png")
const BUSH_TEXTURE := preload("res://assets/candidates/village_bush_canon_style_v1/bush.png")
const SIGN_TEXTURE := preload("res://assets/candidates/village_sign_canon_style_v1/sign_runtime.png")
const HACHIWARE_CAVE_TEXTURE := preload("res://assets/candidates/village_life_generated_v2/hachiware_cave_exterior.png")
# Game readability scale; source crops retain their original aspect ratios.
const CHIIKAWA_HOME_SIZE := Vector2(162, 162.0 * 1105.0 / 1396.0)
const CHIIKAWA_HOME_DOOR_OFFSET := Vector2(-130, 63)
const CHIIKAWA_HOME_DOOR_ANCHOR := Vector2(0.505, 0.89)
const HACHIWARE_CAVE_SIZE := Vector2(198, 198.0 * 865.0 / 1482.0)
const HACHIWARE_CAVE_DOOR_OFFSET := Vector2(135, 63)
const HACHIWARE_CAVE_DOOR_ANCHOR := Vector2(0.59, 0.82)

var zones: Dictionary
var paths: Array[PackedVector2Array]
var path_roles: Array[String] = []
var road_junctions: Dictionary = {}
var map_size := Vector2i(1600, 960)
var meadow_dots: Array[Vector2] = []
var flowers: Array[Vector2] = []
var pebble_dots: Array[Vector2] = []
var wind := 0.0
var redraw_wait := 0.0
var request_board := {}
var reward_counter := {}
var painted_zones: Array[String] = []
var painted_booths: Array[String] = []
var painted_rects: Array[Rect2] = []
var road_surface: Texture2D
var zone_info: Dictionary = {}
var district_signs: Node2D


func configure(zone_positions: Dictionary, road_paths: Array[PackedVector2Array], world_size: Vector2i, board: Dictionary = {}, road_roles: Array[String] = [], reward: Dictionary = {}, districts: Dictionary = {}) -> void:
	if road_surface == null:
		var path := "res://assets/candidates/path_soil_material_20261029/texture.png"
		road_surface = load(path) if ResourceLoader.exists(path) else ImageTexture.create_from_image(Image.load_from_file(path))
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	reward_counter = reward
	zone_info = districts
	if district_signs == null:
		district_signs = preload("res://scripts/district_signs.gd").new()
		district_signs.name = "DistrictSigns"
		district_signs.z_as_relative = false
		district_signs.z_index = -1 # Above the ground and foliage, below characters and shops.
		add_child(district_signs)
	district_signs.configure(zone_info, world_size.y)
	request_board = board
	zones = zone_positions
	paths = road_paths.duplicate()
	# Enter between the houses, then approach their visible thresholds from the front.
	var home_entry: Vector2 = preload("res://world/village_layout.tres").zone_info.hamlet.roadEntry
	var doorstep_junction: Vector2 = zones.hamlet + Vector2(-18, 93)
	var home_door: Vector2 = zones.hamlet + CHIIKAWA_HOME_DOOR_OFFSET
	var cave_door: Vector2 = zones.hamlet + HACHIWARE_CAVE_DOOR_OFFSET
	paths.append(_doorstep_curve(home_entry, zones.hamlet + Vector2(-18, -87), doorstep_junction))
	paths.append(_doorstep_curve(doorstep_junction, Vector2(home_door.x, doorstep_junction.y), home_door))
	paths.append(_doorstep_curve(doorstep_junction, Vector2(cave_door.x, doorstep_junction.y), cave_door))
	path_roles = road_roles
	road_junctions.clear()
	var endpoint_counts := {}
	for index in range(paths.size()):
		var road := paths[index]
		if road.size() < 2:
			continue
		var width := 48.0 if index < path_roles.size() and path_roles[index] == "main" else 32.0
		for endpoint in [road[0], road[road.size() - 1]]:
			endpoint_counts[endpoint] = int(endpoint_counts.get(endpoint, 0)) + 1
			road_junctions[endpoint] = maxf(float(road_junctions.get(endpoint, 0.0)), width * 0.62)
	for endpoint in road_junctions.keys():
		if int(endpoint_counts[endpoint]) < 2:
			road_junctions.erase(endpoint)
	map_size = world_size
	meadow_dots.clear()
	flowers.clear()
	pebble_dots.clear()
	var random := RandomNumberGenerator.new()
	random.seed = 54092
	for index in range(340):
		var point := Vector2(random.randf_range(26.0, map_size.x - 26.0), random.randf_range(30.0, map_size.y - 30.0))
		if painted_rects.any(func(bounds: Rect2): return bounds.has_point(point)):
			continue
		if zone_info.has("forest_observe") and zone_info.forest_observe.bounds.has_point(point):
			continue
		if _near_path(point, 58.0):
			continue
		if index % 7 == 0:
			flowers.append(point)
		else:
			meadow_dots.append(point)
	for index in range(95):
		var point := Vector2(random.randf_range(28.0, map_size.x - 28.0), random.randf_range(28.0, map_size.y - 28.0))
		if _near_path(point, 17.0):
			pebble_dots.append(point)
	queue_redraw()


func _process(delta: float) -> void:
	wind += delta
	# Redrawing the whole ground costs ~10 ms CPU; the 2 px grass sway moves <0.4 px per 1/8 s, so 8 redraws a second look the same.
	redraw_wait -= delta
	if redraw_wait <= 0.0:
		redraw_wait = 0.125
		queue_redraw()


func _draw() -> void:
	_draw_district_ground()
	# Warm worn-earth yards are part of the lane network, not colored zone overlays.
	for zone_name in ["central", "hamlet", "rest"]:
		var center: Vector2 = zones[zone_name]
		var radius := Vector2(104, 58) if zone_name == "central" else Vector2(96, 64)
		for edge in range(3, -1, -1):
			_blob(center + Vector2(-18, -8), radius + Vector2.ONE * float(edge * 6), Color("#eee4c3", 0.10 if edge > 0 else 0.58), 64, 0.13)
	# A narrow worn-earth surface with a soft irregular grass edge; no dark road outline.
	for feather in range(3, -1, -1):
		for index in range(paths.size()):
			var road: PackedVector2Array = paths[index]
			if road.size() < 2:
				continue
			var main_road := index < path_roles.size() and path_roles[index] == "main"
			var width := (48.0 if main_road else 32.0) + float(feather * 3)
			var tint := Color("#e7ecbe", 1.0 if feather == 0 else 0.10)
			_draw_road_strip(road, width, tint, feather == 0)
		# A wider round shared node softens the inside corner of a Y junction.
		for endpoint in road_junctions:
			_draw_road_disc(endpoint, float(road_junctions[endpoint]) + float(feather * 3), Color("#e7ecbe", 1.0 if feather == 0 else 0.10), feather == 0)
	for point in meadow_dots:
		var sway := sin(wind * 1.3 + point.x * 0.041) * 2.0
		draw_line(point, point + Vector2(sway, -7), Color("#85ab68", 0.55), 1.2)
		draw_line(point + Vector2(0, -2), point + Vector2(-3 + sway, -5), Color("#85ab68", 0.55), 1.0)
	for point in flowers:
		var tint := Color("#fff2d6") if int(point.x) % 3 == 0 else Color("#f4bac2")
		draw_circle(point + Vector2(0, -2), 2.8, tint)
		draw_circle(point + Vector2(0, -2), 1.0, Color("#e4b35c"))
	for point in pebble_dots:
		draw_circle(point, 1.3, Color("#baa981", 0.52))
	_draw_district_landmarks()
	_draw_landmarks()


func _draw_district_ground() -> void:
	# Region identity comes from silhouette and material, not a repeated oval tinted
	# a different color. These shapes deliberately leave the shared paths legible.
	var region_forms := [
		["forest", [Vector2(-207, -95), Vector2(-176, -134), Vector2(-104, -126), Vector2(-53, -147), Vector2(18, -128), Vector2(92, -145), Vector2(169, -108), Vector2(207, -52), Vector2(165, -22), Vector2(111, -42), Vector2(57, -14), Vector2(-5, -34), Vector2(-71, -10), Vector2(-126, -40), Vector2(-193, -22)], Color("#97a96d", 0.22)],
		["meadow", [Vector2(-201, -62), Vector2(-157, -119), Vector2(-75, -132), Vector2(18, -119), Vector2(102, -132), Vector2(186, -99), Vector2(209, -38), Vector2(183, 25), Vector2(126, 69), Vector2(45, 89), Vector2(-38, 83), Vector2(-126, 103), Vector2(-194, 65), Vector2(-210, 8)], Color("#d6df8c", 0.25)],
		["study", [Vector2(-221, -92), Vector2(-194, -145), Vector2(-132, -151), Vector2(-83, -121), Vector2(-35, -132), Vector2(-6, -99), Vector2(-42, -59), Vector2(-98, -45), Vector2(-132, -4), Vector2(-190, -15), Vector2(-218, -51)], Color("#9eb28a", 0.22)],
		["exam", [Vector2(-198, -136), Vector2(179, -136), Vector2(198, -113), Vector2(187, 117), Vector2(166, 137), Vector2(-175, 137), Vector2(-198, 113)], Color("#e5d2a6", 0.25)],
		["review", [Vector2(-164, -72), Vector2(-128, -95), Vector2(125, -95), Vector2(164, -68), Vector2(164, 64), Vector2(128, 90), Vector2(-126, 90), Vector2(-164, 61)], Color("#ded1ad", 0.23)],
		["battle", [Vector2(-188, -42), Vector2(-143, -95), Vector2(-62, -84), Vector2(-13, -111), Vector2(67, -79), Vector2(156, -94), Vector2(197, -37), Vector2(174, 37), Vector2(121, 83), Vector2(42, 69), Vector2(-23, 104), Vector2(-111, 70), Vector2(-183, 87), Vector2(-205, 28)], Color("#aaa898", 0.24)],
		["rest", [Vector2(-210, -72), Vector2(-173, -131), Vector2(-105, -144), Vector2(-37, -122), Vector2(10, -74), Vector2(50, -89), Vector2(35, -49), Vector2(-17, -36), Vector2(-48, 10), Vector2(-48, 64), Vector2(-1, 91), Vector2(67, 84), Vector2(101, 51), Vector2(115, 87), Vector2(75, 124), Vector2(-8, 132), Vector2(-102, 117), Vector2(-176, 77), Vector2(-216, 16)], Color("#b5c990", 0.22)],
		["central", [Vector2(-260, -83), Vector2(-218, -143), Vector2(-145, -166), Vector2(134, -157), Vector2(220, -112), Vector2(258, -27), Vector2(223, 67), Vector2(163, 127), Vector2(58, 159), Vector2(-85, 150), Vector2(-197, 109), Vector2(-258, 31)], Color("#e0d1a5", 0.20)],
		["hamlet", [Vector2(-225, -54), Vector2(-191, -97), Vector2(-104, -92), Vector2(-43, -64), Vector2(10, -96), Vector2(93, -78), Vector2(192, -98), Vector2(231, -49), Vector2(218, 53), Vector2(165, 88), Vector2(83, 69), Vector2(21, 96), Vector2(-63, 65), Vector2(-157, 91), Vector2(-222, 49)], Color("#d7c69b", 0.20)],
	]
	for form in region_forms:
		var zone_name: String = form[0]
		if zone_name == "battle" or painted_zones.has(zone_name) or not zones.has(zone_name):
			continue
		var polygon := PackedVector2Array()
		for point in form[1]:
			polygon.append(zones[zone_name] + point)
		var centroid := Vector2.ZERO
		for point in polygon:
			centroid += point
		centroid /= polygon.size()
		var wash: Color = form[2]
		wash.a = 1.0 - pow(1.0 - wash.a, 1.0 / 8.0)
		for layer in range(8):
			var inset := PackedVector2Array()
			for point in polygon:
				inset.append(centroid + (point - centroid) * (1.0 - layer * 0.018))
			draw_colored_polygon(inset, wash)

	# Three small leaf-floor openings sit between the rear canopy and the picking spots.
	if not painted_zones.has("forest"):
		for clearing in [Vector2(-112, 10), Vector2(5, 70), Vector2(126, 30)]:
			_blob(zones.forest + clearing, Vector2(57, 26), Color("#c2cd89", 0.38), 28, 0.18, true)
			for leaf_index in range(9):
				var leaf: Vector2 = zones.forest + clearing + Vector2(-43 + leaf_index * 10, 10 + (leaf_index % 3) * 7)
				draw_colored_polygon(PackedVector2Array([leaf + Vector2(-3, 0), leaf + Vector2(1, -2), leaf + Vector2(4, 1), leaf + Vector2(0, 3)]), Color("#a48f5b", 0.66))

	if not painted_zones.has("meadow"):
		# Tall grass frames an open, connected field; the working center stays clear.
		for row in range(3):
			for index in range(27):
				var x := -194.0 + float(index) * 15.0
				var y := -105.0 + float(row) * 104.0 + sin(float(index) * 0.8 + float(row)) * 8.0
				var point: Vector2 = zones.meadow + Vector2(x, y)
				if _near_path(point, 34.0) or _near_work_position(point, "meadow", 38.0):
					continue
				var height := 12.0 + float(index % 4) * 2.0
				draw_line(point, point + Vector2(-2.0 + float(index % 3), -height), Color("#73995b", 0.78), 2.0)
				draw_line(point + Vector2(0, -height * 0.45), point + Vector2(5, -height), Color("#90a95e", 0.78), 1.8)


	# Local motifs reinforce each material at full-map zoom.
	if not painted_zones.has("meadow"):
		for index in range(13):
			var flower: Vector2 = zones.meadow + Vector2(-152 + (index % 5) * 68, -71 + (index / 5) * 65 + (index % 2) * 12)
			if _near_path(flower, 30.0) or _near_work_position(flower, "meadow", 30.0):
				continue
			var petal_color := Color("#fff2d6") if index % 3 == 0 else Color("#f0b6a9") if index % 3 == 1 else Color("#d9b3d0")
			draw_circle(flower, 5.2, petal_color)
			draw_circle(flower, 1.8, Color("#e1ad56"))

	if not painted_zones.has("study"):
		# Quiet shade and leaf litter identify the grove without adding another building.
		var shade: Vector2 = zones.study + Vector2(-108, 26)
		_blob(shade, Vector2(74, 46), Color("#718e69", 0.22), 32, 0.12, true)
		for index in range(17):
			var leaf: Vector2 = zones.study + Vector2(-180 + (index * 47) % 360, 79 + (index * 29) % 93)
			draw_colored_polygon(PackedVector2Array([leaf + Vector2(-4, 0), leaf + Vector2(2, -2), leaf + Vector2(5, 2), leaf + Vector2(-1, 4)]), Color("#a79768", 0.72))


	if not painted_zones.has("battle"):
		var arena: Vector2 = zones.battle
		# A broad trampled earth ring makes this read as a training clearing at map scale.
		_blob(arena + Vector2(0, 14), Vector2(210, 94), Color("#c9b28a", 0.48), 48, 0.07, true)
		_blob(arena + Vector2(4, 14), Vector2(154, 58), Color("#ad9878", 0.16), 48, 0.09, true)
		var gravel_offsets := [Vector2(-170, -50), Vector2(-143, -36), Vector2(-92, -82), Vector2(-37, -60), Vector2(31, -91), Vector2(91, -63), Vector2(157, -39), Vector2(-151, 63), Vector2(-72, 84), Vector2(18, 70), Vector2(112, 89), Vector2(169, 42)]
		for index in range(gravel_offsets.size()):
			var stone: Vector2 = arena + gravel_offsets[index]
			if _near_path(stone, 24.0):
				continue
			_blob(stone, Vector2(8 + index % 5, 4 + index % 3), Color("#a39a7f", 0.42), 12, 0.16)
		# Fissures and chips are sparse and irregular, so the clearing reads as worn terrain.
		for crack in [
			PackedVector2Array([arena + Vector2(-128, -8), arena + Vector2(-105, -3), arena + Vector2(-96, 9)]),
			PackedVector2Array([arena + Vector2(-21, -44), arena + Vector2(-5, -32), arena + Vector2(-13, -18)]),
			PackedVector2Array([arena + Vector2(63, 41), arena + Vector2(82, 34), arena + Vector2(96, 45)]),
			PackedVector2Array([arena + Vector2(134, -16), arena + Vector2(117, -5), arena + Vector2(122, 8)]),
		]:
			draw_polyline(crack, Color("#93866f", 0.34), 1.3, true)
		# A few larger perimeter stones frame the practice ground; keep the approach open.
		for stone_offset in [Vector2(-195, 18), Vector2(-150, 82), Vector2(-48, 105), Vector2(88, 101), Vector2(185, 61)]:
			var stone_center: Vector2 = arena + stone_offset
			_blob(stone_center, Vector2(15, 9), Color("#9b947e", 0.46), 12, 0.12)

	# Orderly exam rows and the learning grove remain visible above the shared ground.
	if not painted_zones.has("exam"):
		var exam: Vector2 = zones.exam
		for row in range(4):
			for column in range(10):
				var point := exam + Vector2(-181 + column * 39, -72 + row * 45)
				draw_line(point, point + Vector2(22, 0), Color("#d5c5a2", 0.42), 5.0)
				if (row + column) % 2 == 0:
					draw_circle(point + Vector2(4, 7), 1.8, Color("#b7ab91", 0.65))

	# The learning grove keeps leaf litter at its rim; the work positions stay clear.
	if not painted_zones.has("study"):
		for index in range(26):
			var point: Vector2 = zones.study + Vector2(-209 + index * 16, -113 + (index % 3) * 7)
			draw_line(point, point + Vector2(6, 2), Color("#b4ad7a", 0.7), 3.0)

func rest_mat_rect() -> Rect2:
	# The three normally visible cushions belong to slots 0..2; slot 1 is their center.
	var anchor: Vector2 = zone_info.rest.interactionPositions[1]
	return Rect2(anchor + Vector2(-125, -76), Vector2(250, 96))


func study_reading_rect() -> Rect2:
	# Match StudyBook's +34 foot-front contact, keeping the existing reserved slot.
	var anchor: Vector2 = zone_info.study.interactionPositions[5]
	return Rect2(anchor + Vector2(-35, 34 - 19.25), Vector2(70, 38.5))


func _draw_district_landmarks() -> void:
	# Landmarks occupy the unused northern strip, not the reserved work rows.
	if zones.has("forest_observe"):
		for stand in zone_info.forest_observe.interactionPositions:
			# Pale specimen patches sit below the three reserved plants; the plants and notes belong to their interaction nodes.
			var at: Vector2 = stand + Vector2(39, -2)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-35, 0), at + Vector2(-27, -8), at + Vector2(27, -7), at + Vector2(35, 0), at + Vector2(24, 6), at + Vector2(-25, 6)]), Color("#e8dfb9", 0.66))
	draw_texture_rect_region(REST_MAT_TEXTURE, rest_mat_rect(), REST_MAT_SOURCE)
	var study: Vector2 = zones.study + Vector2(-8, -162)
	draw_texture_rect_region(BOOKSHELF_TEXTURE, Rect2(study + Vector2(130, -10), Vector2(100, 61)), Rect2(337, 173, 1020, 623))
	# This reading spot belongs to an existing reserved study position.
	draw_texture_rect(STUDY_READING_SPOT_TEXTURE, study_reading_rect(), false)
	var shade_size := Vector2(102, 98)
	draw_texture_rect_region(FOREST_TREE_ART.TREE_TEXTURES[2], Rect2(study + Vector2(-194, -67), shade_size), FOREST_TREE_ART.TREE_SOURCE_RECTS[2])

	# The notice is scenery; reserved exam desks below own all writing actions.
	var exam: Vector2 = zones.exam + Vector2(0, -156)
	draw_texture_rect(REQUEST_BOARD_TEXTURE, Rect2(exam + Vector2(-214, -14), Vector2(110, 68)), false)

	# Review furniture is drawn only by reserved StickerDesk objects. The previous
	# backdrop worktop, boxes and loose sheets looked like extra usable stations.

	for side in [-1, 1]:
		for index in range(3):
			var rock: Vector2 = zones.battle + Vector2(side * 235, -45 + index * 67)
			draw_texture_rect_region(FOREST_TREE_ART.ROCK_TEXTURE, Rect2(rock + FOREST_TREE_ART.ROCK_DISPLAY_RECT.position, FOREST_TREE_ART.ROCK_DISPLAY_RECT.size), FOREST_TREE_ART.ROCK_SOURCE_RECT)


func _draw_road_strip(road: PackedVector2Array, width: float, tint: Color, textured: bool) -> void:
	# Round segment joins also handle tight doorstep curves without self-intersecting outlines.
	for index in range(road.size() - 1):
		if road[index].distance_squared_to(road[index + 1]) < 0.01:
			continue
		var polygon := _road_polygon(PackedVector2Array([road[index], road[index + 1]]), width)
		if textured:
			_draw_road_surface(polygon)
		else:
			draw_colored_polygon(polygon, tint)
	for point in road:
		_draw_road_disc(point, width * 0.5 + 4.0, tint, textured)


func _draw_road_surface(polygon: PackedVector2Array) -> void:
	var uv := PackedVector2Array()
	for point in polygon:
		uv.append(point / 256.0)
	draw_polygon(polygon, PackedColorArray([Color.WHITE]), uv, road_surface)


func _draw_road_disc(center: Vector2, radius: float, tint: Color, textured: bool) -> void:
	var polygon := PackedVector2Array()
	for vertex in range(24):
		polygon.append(center + Vector2.from_angle(TAU * vertex / 24.0) * radius)
	if textured:
		_draw_road_surface(polygon)
	else:
		draw_colored_polygon(polygon, tint)


func _road_polygon(road: PackedVector2Array, width: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for index in range(road.size()):
		var before: Vector2 = road[maxi(0, index - 1)]
		var after: Vector2 = road[mini(road.size() - 1, index + 1)]
		var tangent := (after - before).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		var point := road[index]
		# Subtle width variation follows world position and is shared at path joins.
		var half_width := width * 0.5 + sin(point.x * 0.11 + point.y * 0.05) * 2.2 + sin(point.x * 0.027 - point.y * 0.062) * 1.8
		left.append(point + normal * half_width)
		right.append(point - normal * half_width)
	right.reverse()
	left.append_array(right)
	return left


func _blob(center: Vector2, radii: Vector2, color: Color, count: int, wobble: float, feather: bool = false) -> void:
	var polygon := PackedVector2Array()
	for index in range(count):
		var angle := TAU * float(index) / float(count)
		var ripple := 1.0 + sin(angle * 5.0 + center.x * 0.01) * wobble + cos(angle * 7.0 + center.y * 0.01) * wobble * 0.42
		polygon.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y) * ripple)
	if feather:
		var wash := color
		wash.a = 1.0 - pow(1.0 - color.a, 1.0 / 8.0)
		for layer in range(8):
			var inset := PackedVector2Array()
			for point in polygon:
				inset.append(center + (point - center) * (1.0 - layer * 0.025))
			draw_colored_polygon(inset, wash)
	else:
		draw_colored_polygon(polygon, color)


func _near_path(point: Vector2, width: float) -> bool:
	for path in paths:
		for index in range(path.size() - 1):
			var a := path[index]
			var b := path[index + 1]
			var factor := clampf((point - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			if point.distance_to(a.lerp(b, factor)) < width:
				return true
	return false


func _near_work_position(point: Vector2, zone_name: String, radius: float) -> bool:
	for stand in zone_info.get(zone_name, {}).get("interactionPositions", []):
		if point.distance_to(stand) < radius:
			return true
	return false


func _doorstep_curve(start: Vector2, corner: Vector2, finish: Vector2) -> PackedVector2Array:
	var radius := minf(34.0, minf(start.distance_to(corner), finish.distance_to(corner)) * 0.4)
	var before := corner.move_toward(start, radius)
	var after := corner.move_toward(finish, radius)
	var points := PackedVector2Array([start, before])
	for step in range(1, 9):
		var t := float(step) / 8.0
		points.append(before * pow(1.0 - t, 2.0) + corner * 2.0 * (1.0 - t) * t + after * t * t)
	points.append(finish)
	return points


func chiikawa_home_rect() -> Rect2:
	var door: Vector2 = zones["hamlet"] + CHIIKAWA_HOME_DOOR_OFFSET
	return Rect2(door - CHIIKAWA_HOME_SIZE * CHIIKAWA_HOME_DOOR_ANCHOR, CHIIKAWA_HOME_SIZE)


func _hachiware_cave_rect() -> Rect2:
	var door: Vector2 = zones["hamlet"] + HACHIWARE_CAVE_DOOR_OFFSET
	return Rect2(door - HACHIWARE_CAVE_SIZE * HACHIWARE_CAVE_DOOR_ANCHOR, HACHIWARE_CAVE_SIZE)


func _draw_landmarks() -> void:
	# Low, readable silhouettes leave the activity objects and character sprites in front.
	# Work furniture belongs to the reserved interaction point, not an unrelated backdrop.
	# The visible counter faces the actual delivery stop at meadow + (55, -35).
	var grass_counter: Vector2 = zones["meadow"] + Vector2(55, -88)
	draw_texture_rect_region(GRASS_COUNTER_TEXTURE, Rect2(grass_counter + Vector2(-52, -15), Vector2(104, 53)), Rect2(210, 153, 1355, 577))
	_draw_sign(grass_counter + Vector2(0, -18), "풀 수거대")
	if reward_counter.has("position"):
		var counter: Vector2 = reward_counter.position
		draw_texture(STUDY_TABLE_TEXTURE, counter + Vector2(-48, -8))
		draw_circle(counter + Vector2(1, -2), 9.0, Color("#e8c66d"))
		draw_circle(counter + Vector2(1, -2), 5.0, Color("#fff0b8"))
		_draw_sign(counter + Vector2(0, -34), "보수 수령")
	if request_board.has("position") and not painted_booths.has("labor_armor"):
		var board: Vector2 = request_board.position
		draw_texture(REQUEST_BOARD_TEXTURE, board + Vector2(-56, -50))
		draw_string(ThemeDB.fallback_font, board + Vector2(-52, -25), "의뢰 게시판", HORIZONTAL_ALIGNMENT_CENTER, 104, 14, Color("#5a6746"))
		for note in [Vector2(-28, -17), Vector2(-4, -15), Vector2(20, -17)]:
			draw_rect(Rect2(board + note, Vector2(10, 13)), Color("#fbf1d9"))
			draw_line(board + note + Vector2(5, 0), board + note + Vector2(5, -3), Color("#b5524a"), 2.0)
	if zones.has("outer_living"):
		var outer: Vector2 = zones.outer_living
		var homes: Array = preload("res://world/village_district_candidate.tres").zone_info.outer_living.homeOffsets
		for index in range(homes.size()):
			_draw_cottage(outer + homes[index], index % 2 == 1)
		for offset in [Vector2(-120, 70), Vector2(140, 65)]:
			var bush: Vector2 = outer + offset
			draw_texture_rect_region(BUSH_TEXTURE, Rect2(bush + Vector2(-29, -39), Vector2(58, 39)), Rect2(171, 265, 1223, 590))
	var hamlet: Vector2 = zones["hamlet"]
	draw_texture_rect_region(CHIIKAWA_HOME_TEXTURE, chiikawa_home_rect(), Rect2(0, 6, 1396, 1105))
	draw_texture_rect_region(HACHIWARE_CAVE_TEXTURE, _hachiware_cave_rect(), Rect2(28, 88, 1482, 865))
	if not painted_booths.has("pochette_armor"):
		var pouch_counter := hamlet + Vector2(150, -20)
		draw_texture_rect_region(POUCH_COUNTER_TEXTURE, Rect2(pouch_counter + Vector2(-57, -34), Vector2(114, 66)), Rect2(68, 175, 1487, 678))

	if zones.has("east_trail"):
		var trail: Vector2 = zones["east_trail"]
		if not painted_booths.has("ramen_armor"):
			var noodle_counter := trail + Vector2(90, -132)
			draw_texture_rect_region(NOODLE_COUNTER_TEXTURE, Rect2(noodle_counter + Vector2(-57, -35), Vector2(114, 66)), Rect2(234, 143, 1168, 679))

		for offset in [Vector2(-120, -48), Vector2(-90, -65), Vector2(100, 60), Vector2(75, 80), Vector2(125, 40)]:
			var flower: Vector2 = trail + offset
			draw_line(flower, flower + Vector2(0, -9), GRASS_DARK, 2.0)
			for petal in [Vector2(-3, -9), Vector2(3, -9), Vector2(0, -12), Vector2(0, -6)]:
				draw_circle(flower + petal, 3.0, Color("#fff2d6"))
			draw_circle(flower + Vector2(0, -9), 2.0, Color("#e4b35c"))
	for point in [zones.hamlet + Vector2(-255, 35)]:
		draw_texture_rect_region(BUSH_TEXTURE, Rect2(point + Vector2(-29, -39), Vector2(58, 39)), Rect2(171, 265, 1223, 590))


func _draw_cottage(center: Vector2, vine_variant: bool = false) -> void:
	if vine_variant:
		draw_texture_rect_region(VINE_COTTAGE_TEXTURE, Rect2(center + Vector2(-48, -51), Vector2(96, 95)), Rect2(238, 344, 777, 600))
	else:
		draw_texture_rect_region(ROUND_SHELTER_TEXTURE, Rect2(center + Vector2(-48, -51), Vector2(96, 95)), Rect2(241, 346, 780, 600))


func _draw_sign(center: Vector2, caption: String) -> void:
	draw_texture_rect(SIGN_TEXTURE, Rect2(center + Vector2(-56, -36), Vector2(112, 72)), false)
	draw_string(ThemeDB.fallback_font, center + Vector2(-52, -4), caption, HORIZONTAL_ALIGNMENT_CENTER, 104, 12, Color("#5a6746"))
