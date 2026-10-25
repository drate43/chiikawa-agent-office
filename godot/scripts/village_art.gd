extends Node2D

const GRASS := Color("#b6d894")
const GRASS_LIGHT := Color("#c9e3a6")
const GRASS_DARK := Color("#87b97b")
const SOIL := Color("#e7d3a4")
const SOIL_EDGE := Color("#a9c98b")

var zones: Dictionary
var paths: Array[PackedVector2Array]
var map_size := Vector2i(1600, 960)
var meadow_dots: Array[Vector2] = []
var flowers: Array[Vector2] = []
var pebble_dots: Array[Vector2] = []
var wind := 0.0
var request_board := {}


func configure(zone_positions: Dictionary, road_paths: Array[PackedVector2Array], world_size: Vector2i, board: Dictionary = {}) -> void:
	request_board = board
	zones = zone_positions
	paths = road_paths
	map_size = world_size
	meadow_dots.clear()
	flowers.clear()
	pebble_dots.clear()
	var random := RandomNumberGenerator.new()
	random.seed = 54092
	for index in range(860):
		var point := Vector2(random.randf_range(26.0, 2560 - 26.0), random.randf_range(30.0, 960 - 30.0))
		if _near_path(point, 36.0):
			continue
		if index % 7 == 0:
			flowers.append(point)
		else:
			meadow_dots.append(point)
	for index in range(205):
		var point := Vector2(random.randf_range(28.0, 2560 - 28.0), random.randf_range(28.0, 960 - 28.0))
		if _near_path(point, 17.0):
			pebble_dots.append(point)
	queue_redraw()


func _process(delta: float) -> void:
	wind += delta
	queue_redraw()


func _draw() -> void:
	# Large uneven patches break the tile grid without drawing hard circular work areas.
	for patch in [
		[Vector2(290, 565), Vector2(270, 200), GRASS_LIGHT],
		[Vector2(390, 225), Vector2(300, 190), GRASS_DARK.lightened(0.14)],
		[Vector2(1120, 305), Vector2(240, 185), GRASS_LIGHT],
		[Vector2(1290, 665), Vector2(250, 200), GRASS_DARK.lightened(0.12)],
		[Vector2(870, 795), Vector2(230, 125), GRASS_LIGHT],
		[Vector2(1765, 575), Vector2(260, 170), GRASS_LIGHT],
		[Vector2(2330, 515), Vector2(195, 180), GRASS_DARK.lightened(0.18)],
	]:
		_blob(patch[0], patch[1], patch[2], 18, 0.11)
	for road in paths:
		draw_polyline(road, SOIL_EDGE, 67.0, true)
		for point in road:
			draw_circle(point, 33.5, SOIL_EDGE)
		draw_polyline(road, SOIL, 53.0, true)
		for point in road:
			draw_circle(point, 26.5, SOIL)
	# Irregular earth clearings blend into each road, with no isolated circle hubs.
	for zone in zones:
		var center: Vector2 = zones[zone]
		var radius := Vector2(111, 77)
		var clearing := SOIL
		if zone == "meadow":
			radius = Vector2(145, 103)
			clearing = Color("#c6dfa3")
		elif zone == "forest":
			radius = Vector2(137, 99)
			clearing = Color("#9dc98a")
		elif zone == "east_trail":
			radius = Vector2(125, 95)
			clearing = Color("#d7e3ac")
		elif zone == "battle":
			clearing = Color("#d0d6a0")
		_blob(center, radius + Vector2(9, 7), SOIL_EDGE if clearing == SOIL else clearing.darkened(0.06), 22, 0.09)
		_blob(center, radius, clearing, 22, 0.10)
	for point in meadow_dots:
		var sway := sin(wind * 1.3 + point.x * 0.041) * 2.0
		draw_line(point, point + Vector2(sway, -7), Color("#75ad68", 0.82), 1.5)
		draw_line(point + Vector2(0, -2), point + Vector2(-3 + sway, -5), Color("#75ad68", 0.82), 1.0)
	for point in flowers:
		var tint := Color("#fff2d6") if int(point.x) % 3 == 0 else Color("#f4bac2")
		draw_circle(point + Vector2(0, -2), 2.8, tint)
		draw_circle(point + Vector2(0, -2), 1.0, Color("#e4b35c"))
	for point in pebble_dots:
		draw_circle(point, 1.3, Color("#baa981", 0.52))
	_draw_landmarks()


func _blob(center: Vector2, radii: Vector2, color: Color, count: int, wobble: float) -> void:
	var polygon := PackedVector2Array()
	for index in range(count):
		var angle := TAU * float(index) / float(count)
		var ripple := 1.0 + sin(angle * 5.0 + center.x * 0.01) * wobble + cos(angle * 7.0 + center.y * 0.01) * wobble * 0.42
		polygon.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y) * ripple)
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


func _draw_landmarks() -> void:
	# Low, readable silhouettes leave the activity objects and character sprites in front.
	var study: Vector2 = zones["study"] + Vector2(58, -58)
	_draw_table(study, Color("#a57455"))
	var exam: Vector2 = zones["exam"] + Vector2(70, -44)
	_draw_table(exam, Color("#9d7856"))
	for offset in [Vector2(-21, -8), Vector2(13, 3)]:
		draw_rect(Rect2(exam + offset, Vector2(13, 18)), Color("#fbf1d9"))
	var rest: Vector2 = zones["rest"] + Vector2(43, -54)
	_draw_bench(rest)
	var plaza: Vector2 = zones["central"] + Vector2(46, -39) # gap between central_02 and central_03 markers
	_draw_sign(plaza, "생활 광장")
	var reward: Vector2 = zones["central"] + Vector2(144, -65)
	_draw_table(reward + Vector2(0, 10), Color("#c49b6e"))
	draw_circle(reward + Vector2(1, -2), 9.0, Color("#e8c66d"))
	draw_circle(reward + Vector2(1, -2), 5.0, Color("#fff0b8"))
	_draw_sign(reward + Vector2(0, -34), "보수 수령")
	if request_board.has("position"):
		var board: Vector2 = request_board.position
		_draw_sign(board, "의뢰 게시판")
		for note in [Vector2(-30, 14), Vector2(-4, 18), Vector2(20, 12)]:
			draw_rect(Rect2(board + note, Vector2(10, 13)), Color("#fbf1d9"))
			draw_line(board + note + Vector2(5, 0), board + note + Vector2(5, -3), Color("#b5524a"), 2.0)
	if zones.has("outer_living"):
		var outer: Vector2 = zones.outer_living
		var homes: Array = preload("res://world/village_district_candidate.tres").zone_info.outer_living.homeOffsets
		for index in range(homes.size()):
			_draw_cottage(outer + homes[index], Color("#d59c7c") if index == 0 else Color("#b998b7"))
		_draw_sign(outer + Vector2(0, -130), "외곽 주거지 후보")
		_draw_bench(outer + Vector2(0, -32))
	var hamlet: Vector2 = zones["hamlet"]
	_draw_cottage(hamlet + Vector2(-100, -91), Color("#d59c7c"))
	_draw_cottage(hamlet + Vector2(95, -105), Color("#b998b7"))
	_draw_sign(hamlet + Vector2(0, -91), "마을 주거지")
	if zones.has("east_trail"):
		var trail: Vector2 = zones["east_trail"]
		_draw_sign(trail + Vector2(-70, -100), "동쪽 산책길")
		for offset in [Vector2(-120, -48), Vector2(-90, -65), Vector2(100, 60), Vector2(75, 80), Vector2(125, 40)]:
			var flower: Vector2 = trail + offset
			draw_line(flower, flower + Vector2(0, -9), GRASS_DARK, 2.0)
			for petal in [Vector2(-3, -9), Vector2(3, -9), Vector2(0, -12), Vector2(0, -6)]:
				draw_circle(flower + petal, 3.0, Color("#fff2d6"))
			draw_circle(flower + Vector2(0, -9), 2.0, Color("#e4b35c"))
	_draw_sign(zones["meadow"] + Vector2(-85, -76), "잡초 뽑기")
	_draw_sign(zones["battle"] + Vector2(75, -83), "토벌 숲")
	for point in [Vector2(470, 226), Vector2(320, 305), Vector2(1330, 580), Vector2(1410, 710)]:
		_blob(point, Vector2(26, 13), Color("#6fa763"), 12, 0.16)
		_blob(point + Vector2(-7, -5), Vector2(14, 8), Color("#8fbd75"), 12, 0.12)


func _draw_table(center: Vector2, wood: Color) -> void:
	draw_rect(Rect2(center + Vector2(-39, 6), Vector2(7, 20)), Color("#795a43"))
	draw_rect(Rect2(center + Vector2(32, 6), Vector2(7, 20)), Color("#795a43"))
	draw_colored_polygon(PackedVector2Array([center + Vector2(-49, -14), center + Vector2(39, -14), center + Vector2(48, 6), center + Vector2(-40, 6)]), wood)
	draw_line(center + Vector2(-40, -5), center + Vector2(39, -5), wood.lightened(0.19), 2.0)


func _draw_bench(center: Vector2) -> void:
	for y in [-14, -5, 4]:
		draw_line(center + Vector2(-42, y), center + Vector2(42, y), Color("#af805c"), 6.0, true)
	for x in [-31, 31]:
		draw_line(center + Vector2(x, 7), center + Vector2(x, 20), Color("#765d45"), 4.0)


func _draw_cottage(center: Vector2, roof: Color) -> void:
	draw_rect(Rect2(center + Vector2(-39, -14), Vector2(78, 58)), Color("#f5e9c9"))
	draw_colored_polygon(PackedVector2Array([center + Vector2(-48, -14), center + Vector2(0, -51), center + Vector2(48, -14)]), roof)
	draw_rect(Rect2(center + Vector2(-8, 12), Vector2(16, 32)), Color("#a77d5e"))
	for x in [-27, 19]:
		draw_rect(Rect2(center + Vector2(x, -3), Vector2(9, 10)), Color("#9fcbd0"))


func _draw_sign(center: Vector2, caption: String) -> void:
	draw_rect(Rect2(center + Vector2(-3, -10), Vector2(6, 37)), Color("#8e694d"))
	draw_rect(Rect2(center + Vector2(-42, -29), Vector2(84, 25)), Color("#b68c66"))
	draw_rect(Rect2(center + Vector2(-39, -26), Vector2(78, 19)), Color("#f6e7bf"))
	draw_string(ThemeDB.fallback_font, center + Vector2(-35, -11), caption, HORIZONTAL_ALIGNMENT_CENTER, 70, 12, Color("#5a6746"))
