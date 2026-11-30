extends RefCounted

const WORLD := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const V2 := preload("res://scripts/idle_game/idle_v2_layout.gd")
const MEADOW := preload("res://assets/candidates/tv_village_ground_20261127/terrain.png")
const FULL_MEADOW := preload("res://assets/candidates/v2_village_floor_20261129/meadow.png")
const VILLAGE_GROUND := preload("res://assets/candidates/village_ground_gemini_web_20261127/ground.png")
const GROVE := preload("res://assets/candidates/district_woodland_v1/grove.png")
const NEIGHBOR_DOME := preload("res://assets/candidates/chiikawa_dome_20261127/dome.png")
const NEIGHBOR_DOME_REGION := Rect2(156, 125, 1206, 814)
const NEIGHBOR_HOMES := [Rect2(19, 416, 67, 45), Rect2(7, 495, 60, 42)]
const GROVE_SOURCE_RECT := Rect2(1980, 45, 205, 137)
const ART := {
	"seed_basket": preload("res://assets/candidates/blender_pipeline_demo/seed_basket_0001.png"),
	"flowers": preload("res://assets/candidates/village_flowering_bush_calendar_ref_v1/bush.png"),
	"bush": preload("res://assets/candidates/village_bush_canon_style_v1/bush.png"),
	"trees": preload("res://assets/candidates/village_tree_variants_v1/tall.png"),
	"rock": preload("res://assets/candidates/village_rock_canon_style_v1/rock.png"),
	"bench": preload("res://assets/candidates/village_bench_canon_style_v1/bench.png"),
}
const MEADOW_PATCH := preload("res://assets/candidates/village_meadow_ground_20261030/meadow_ground.png")
const GROUND_PATCHES := {
	"shared_shade": MEADOW_PATCH,
	"training": preload("res://assets/candidates/battle_ground_clearing_20261030/scene_muted_v2.png"),
	"riverside": preload("res://assets/candidates/village_riverside_ground_20261030/riverside_ground.png"),
	"outer_living": preload("res://assets/candidates/outer_living_ground_20261030/ground_520x347.png"),
	"meadow": preload("res://assets/candidates/village_meadow_ground_20261030/meadow_ground.png"),
	"east_walk": preload("res://assets/candidates/village_meadow_ground_20261030/meadow_ground.png"),
	"southeast_rest": preload("res://assets/candidates/outer_living_ground_20261030/ground_520x347.png"),
}
# Short door approaches and worn ground are scenery. The walking graph is independent.
const VILLAGE_TRAILS := [
	[26, [[149, 580], [193, 562], [235, 547], [270, 531]]],
	[23, [[653, 385], [694, 386], [740, 382], [800, 360], [900, 352],
		[1000, 344], [1060, 347], [1110, 344], [1150, 298], [1170, 299]]],
	[19, [[235, 547], [229, 495], [218, 450], [195, 410]]],
	[20, [[825, 217], [893, 215], [953, 221], [1018, 243], [1080, 260]]],
	[22, [[411, 265], [438, 252], [431, 224], [429, 204]]],
	[16, [[295, 429], [253, 420], [195, 410]]],
	[17, [[870, 364], [890, 347], [900, 300]]],
	[18, [[355, 535], [350, 570], [312, 601], [312, 643], [312, 687]]],
	[17, [[180, 614], [180, 653], [141, 653], [103, 653]]],
	[18, [[651, 388], [587, 346], [520, 310]]],
	[18, [[1000, 344], [1035, 306], [1080, 260]]],
	[16, [[1150, 298], [1165, 240]]],
	[18, [[382, 306], [320, 310], [310, 251], [260, 247], [205, 240]]],
	[16, [[320, 310], [311, 278], [295, 240]]],
	# The front lane leads past the shop. Two short approaches turn off the lane.
	[24, [[636, 570], [700, 630], [790, 663], [900, 681], [1000, 684], [1070, 678], [1128, 660], [1165, 640]]],
	[17, [[900, 681], [891, 651], [893, 627], [900, 602]]],
	[15, [[1128, 660], [1125, 620], [1120, 578]]],
]
const WORK_TRAILS := [
	[15, [[648, 782], [690, 815], [719, 782]]],
	[21, [[558, 840], [565, 870], [586, 897]]],
	[25, [[337, 791], [365, 815], [440, 815], [485, 805], [510, 780]]],
	[21, [[900, 681], [894, 711], [873, 742], [831, 772], [776, 792], [682, 808], [628, 807], [605, 780]]],
]
const EAST_TRAILS := [
	[18, [[1530, 329], [1585, 343], [1634, 380], [1680, 420]]],
]
const FULL_TRAILS := [
	[42, [[1998, 338], [1997, 285], [2000, 250], [2070, 250]]],
	[36, [[2100, 355], [2120, 331], [2132, 315], [2150, 305]]],
	[18, [[2357, 359], [2385, 293], [2400, 250]]],
	[16, [[2095, 640], [2100, 700], [2144, 711]]],
	[16, [[2815, 685], [2825, 701], [2850, 728], [2850, 770]]],
	[16, [[2930, 1172], [2903, 1204], [2880, 1240]]],
	[15, [[2175, 1108], [2200, 1150], [2260, 1152]]],
]
const VILLAGE_AREAS := [
	["homes", "서쪽 주거지", "돔 주택과 우사기의 쉼터가 있는 동네", [183, 511], [347, 278], "#f4e5c8"],
	["hachiware_cave", "하치와레의 동굴집", "갑옷 씨 일행이 비를 피한 집", [429, 204], [326, 264], "#a8b88b"],
	["western_stalls", "검정 공부 마당", "집 가까이에서 풀뽑기 검정을 공부", [185, 682], [280, 157], "#e2c596"],
	["market", "중앙 장터", "포셰트 진열과 헌책 구경", [981, 227], [438, 258], "#ede0bf"],
	["square", "만남의 광장", "친구를 만나 쉬거나 산책을 이어가는 곳", [853.5, 579], [340, 196], "#f2e3c3"],
	["pochette", "포셰트 잠옷 노점", "포셰트 갑옷 씨의 손수 만든 잠옷", [1080, 180], [236, 165], "#e5c69e"],
	["shared_shade", "공동 그늘막", "마당 북서쪽의 함께 쉬는 자리", [250, 190], [305, 220], "#b5cb89"],
	["work", "남서 풀뽑기 일터", "노동 접수 뒤 지정된 풀밭으로 이동", [650, 938], [600, 310], "#f1efd8"],
	["market_backyard", "상점 뒤뜰", "일터와 상점 사이를 잇는 잔디 마당", [1004, 368], [222, 150], "#b8c88d"],
	["ramen", "라멘 가게", "라멘 갑옷 씨의 가게와 시사의 조수 자리", [1054, 636], [315, 216], "#f4e2c5"],
]
# These flat ground patches distinguish places to stop from the narrow dirt branches.
const VILLAGE_STAYS := [
	["alley_rest", Vector2(390, 372), Vector2(78, 46), Color("#d8c399")],
	["ramen_service", Vector2(1120, 578), Vector2(56, 43), Color("#d7b18b")],
	["friend", Vector2(853.5, 579), Vector2(177, 70), Color("#d4b07d")],
	["temporary_roles", Vector2(377, 760), Vector2(255, 68), Color("#cfb88c")],
	["testing", Vector2(801, 225), Vector2(108, 62), Color("#d6b88a")],
	["reviewing", Vector2(713, 569), Vector2(138, 69), Color("#d3b487")],
	["labor", Vector2(558, 780), Vector2(240, 78), Color("#dbc69b")],
]
const EAST_AREAS := [
	["east_trail", "동쪽 산책길", "마을과 동쪽 들판을 잇는 산책길", [1590, 363], [330, 168], "#c1d396"],
]
const FULL_AREAS := [
	["forest", "숲", "숲 안쪽 관찰과 만남", [2040, 250], [565, 379], "#7d9e76"],
	["training", "토벌장 연습터", "라코와 발걸음 연습", [2450, 259], [366, 247], "#d8c593"],
	["meadow", "동쪽 초원", "풀밭 산책과 휴식", [2100, 800], [620, 355], "#afca8d"],
	["riverside", "강변", "마른 강변 산책", [2500, 651], [415, 286], "#dcd1ae"],
	["east_walk", "동쪽 전망 자리", "강 쪽 전망과 쉼", [2850, 770], [380, 254], "#b9d393"],
	["outer_living", "들판 쉼 자리", "자연 생활권 안의 짧은 쉼", [2300, 1150], [390, 263], "#d4cfa2"],
	["southeast_rest", "남동쪽 풀밭", "풀밭에서 잠시 쉬는 곳", [2880, 1240], [361, 247], "#bbcc94"],
	["south_meadow", "남쪽 들판", "마을 밖 산책", [560, 1235], [500, 359], "#bad08c"],
	["south_crossing", "남쪽 들판길", "외곽 쉼터로 이어지는 산책길", [1600, 1180], [610, 270], "#a9c989"],
]
const VILLAGE_LANDMARKS := [
	# Source pivot from the Blender sprite manifest, normalized against the full PNG.
	["seed_basket", [395, 1015], [80, 80], [40, 21], Vector2(0.5, 228.0 / 256.0)],
	["trees", [526, 255], [126, 157], [27, 18]],
	["rock", [570, 282], [60, 37], [23, 12]],
	["bush", [597, 295], [82, 49], [30, 14]],
	["trees", [170, 303], [142, 174], [30, 18]],
	["bush", [95, 449], [72, 40], [27, 13]],
	["trees", [514, 406], [152, 184], [29, 18]],
	["flowers", [563, 424], [96, 62], [29, 13]],
	["trees", [446, 442], [111, 140], [27, 18]],
	["bush", [472, 444], [77, 48], [23, 12]],
	["bush", [954, 445], [92, 53], [29, 13]],
	["trees", [1246, 206], [148, 176], [32, 17]],
	["flowers", [1281, 224], [92, 59], [28, 13]],
	["trees", [1320, 254], [120, 148], [28, 17]],
	["bush", [1220, 729], [97, 58], [29, 12]],
]
# Raised scenery is placed beyond the off-road walking patches or on stage edges.
const FULL_LANDMARKS := [
	["trees", [1875, 161], [106, 140], [28, 16]],
	["bush", [1907, 163], [91, 59], [26, 14]],
	["rock", [2655, 480], [68, 48], [21, 13]],
	["rock", [2350, 200], [92, 63], [26, 18]],
	["rock", [2565, 221], [104, 72], [30, 22]],
	["bush", [2591, 287], [110, 74], [42, 20]],
	["flowers", [2660, 539], [112, 74], [40, 18]],
	["bench", [2755, 632], [131, 70], [54, 17]],
	["rock", [2700, 616], [61, 44], [20, 16]],
	["flowers", [2770, 618], [88, 60], [24, 14]],
	["trees", [2138, 1032], [98, 133], [24, 14]],
	["bush", [2074, 1038], [105, 71], [47, 18]],
	["flowers", [2950, 1480], [135, 91], [30, 15]],
	["trees", [3090, 1480], [120, 161], [30, 16]],
	["rock", [3080, 1450], [80, 55], [22, 14]],
	["flowers", [2732, 571], [110, 72], [30, 14]],
	["trees", [1520, 1480], [170, 181], [33, 17]],
	["rock", [1620, 1450], [96, 62], [24, 15]],
	["bush", [1665, 1459], [108, 72], [29, 14]],
	["trees", [285, 1335], [97, 126], [22, 15]],
]
# This stretch lies northeast of the dry riverside and outside all walking patches.
const CREEK := [Vector2(2760, 0), Vector2(2760, 40), Vector2(2790, 85), Vector2(2760, 208),
	Vector2(2693, 318), Vector2(2710, 404), Vector2(2850, 470), Vector2(3000, 489),
	Vector2(3100, 453), Vector2(3160, 482), Vector2(3200, 482)]
const TRAIL_WIDTH_FACTOR := 0.61
const TRAIL_EDGE := [-1.0, -0.63, 0.0, 0.62, 1.0]
const TRAIL_ALPHA := [0.0, 0.50, 0.66, 0.53, 0.0]
const CLEARING_SHAPE := [Vector2(-0.98, -0.18), Vector2(-0.72, -0.68), Vector2(-0.14, -0.91),
	Vector2(0.37, -0.82), Vector2(0.84, -0.52), Vector2(1.0, -0.06), Vector2(0.83, 0.52),
	Vector2(0.31, 0.82), Vector2(-0.23, 0.91), Vector2(-0.76, 0.61), Vector2(-1.02, 0.26)]

static var water := _v2_points(_spline(PackedVector2Array(CREEK)))
static var grove_rect := Rect2(V2.point(Vector2(GROVE_SOURCE_RECT.get_center().x, GROVE_SOURCE_RECT.end.y))
	- Vector2(GROVE_SOURCE_RECT.size.x / 2.0, GROVE_SOURCE_RECT.size.y), GROVE_SOURCE_RECT.size)
static var _full_atlas_tiles := _make_atlas_tiles()
static var _village_stays := _build_village_stays()
static var _features := {
	"base": _build_features(VILLAGE_TRAILS + WORK_TRAILS, VILLAGE_AREAS, VILLAGE_LANDMARKS, PackedVector2Array()),
	"east": _build_features(VILLAGE_TRAILS + WORK_TRAILS + EAST_TRAILS, VILLAGE_AREAS + EAST_AREAS, VILLAGE_LANDMARKS, PackedVector2Array()),
	"full": _build_features(VILLAGE_TRAILS + WORK_TRAILS + EAST_TRAILS + FULL_TRAILS, VILLAGE_AREAS + EAST_AREAS + FULL_AREAS,
		VILLAGE_LANDMARKS + FULL_LANDMARKS, water, true),
}


# Shared read-only geometry for the terrain renderer and the minimap.
static func map_features(mode: String) -> Dictionary:
	return _features.get(mode, _features.base)


static func load_overrides(paths: Dictionary) -> Dictionary:
	var textures := {}
	var loaded := {}
	for id: String in paths:
		var path := String(paths[id])
		if not loaded.has(path):
			var texture: Texture2D
			if ResourceLoader.exists(path):
				texture = load(path) as Texture2D
			elif FileAccess.file_exists(path):
				var image := Image.load_from_file(path)
				if image != null and not image.is_empty():
					texture = ImageTexture.create_from_image(image)
			loaded[path] = texture
		if loaded[path] != null:
			textures[id] = loaded[path]
	return textures


static func draw_ground(canvas: CanvasItem, mode: String, bounds: Rect2, _ground: Texture2D,
		_zones: Dictionary, _zone_textures: Dictionary, yard_ground: Texture2D = null, overrides: Dictionary = {},
		worn_tracks: Array[Dictionary] = []) -> void:
	if not bounds.has_area():
		return
	var meadow := FULL_MEADOW if mode == "full" else MEADOW
	var texels := Vector2(meadow.get_size()) / V2.SOURCE_BOUNDS.size
	if mode == "full":
		for tile: Dictionary in _full_atlas_tiles:
			canvas.draw_texture_rect_region(meadow, tile.destination,
				Rect2(tile.source.position * texels, tile.source.size * texels))
	else:
		canvas.draw_texture_rect_region(MEADOW, bounds, Rect2(bounds.position * texels, bounds.size * texels))
	var features := map_features(mode)
	for area: Dictionary in features.areas:
		canvas.draw_mesh(area.surface, null)
		var texture: Texture2D = yard_ground if area.id == "western_stalls" else overrides.get(area.id)
		if texture != null:
			var patch: Rect2 = area.patch_rect
			var placement := Transform2D(Vector2(patch.size.x, 0), Vector2(0, patch.size.y), patch.position)
			var coverage := 0.90 if area.id in ["meadow", "east_walk"] else 1.0
			canvas.draw_mesh(_patch_mesh(patch.size, texture.get_size(), coverage), texture, placement)
		if GROUND_PATCHES.has(area.id) and (texture == null or area.id == "training"):
			var opacity := 0.30 if area.id in ["work", "shared_shade"] else 0.43
			canvas.draw_texture_rect(GROUND_PATCHES[area.id], area.patch_rect, false, Color(1, 1, 1, opacity))
	var village_patch := Rect2(-164, -104, 1740, 1100)
	var village_placement := Transform2D(Vector2(village_patch.size.x, 0), Vector2(0, village_patch.size.y), village_patch.position)
	var wash_opacity := 0.42 if mode == "full" else 0.92
	canvas.draw_mesh(_patch_mesh(village_patch.size, VILLAGE_GROUND.get_size(), 1.0, wash_opacity), VILLAGE_GROUND, village_placement)
	for stay: Dictionary in features.stays:
		for layer: PackedVector2Array in stay.wash:
			canvas.draw_colored_polygon(layer, stay.tint)
		canvas.draw_texture_rect(MEADOW_PATCH, stay.patch_rect, false, Color(1, 1, 1, 0.40))
	canvas.draw_mesh(features.trail_mesh, null)
	_draw_worn_tracks(canvas, worn_tracks, mode == "full")
	if not features.water.is_empty():
		canvas.draw_polyline(water, Color("#d9d29d"), 63, true)
		canvas.draw_polyline(water, Color("#aacdb2"), 49, true)
		canvas.draw_polyline(water, Color("#99c9c3"), 39, true)
		for index in range(3, water.size() - 1, 5):
			canvas.draw_line(water[index], water[index].lerp(water[index + 1], 0.75), Color("#d3e7d3"), 2.5, true)
	if mode == "full":
		canvas.draw_texture_rect(GROVE, grove_rect, false)
	for item: Dictionary in features.landmarks:
		canvas.draw_texture_rect(ART[item.asset], item.draw_rect, false)
	for destination: Rect2 in NEIGHBOR_HOMES:
		canvas.draw_texture_rect_region(NEIGHBOR_DOME, destination, NEIGHBOR_DOME_REGION)


static func _draw_worn_tracks(canvas: CanvasItem, tracks: Array[Dictionary], full_map: bool) -> void:
	var layers := [Vector2(12, 0.16), Vector2(5, 0.27), Vector2(0, 0.46)] if full_map else [
		Vector2(12, 0.11), Vector2(5, 0.19), Vector2(0, 0.24)]
	for track: Dictionary in tracks:
		var tint: Color = track.tint
		var points := V2.round_track(track.points)
		if full_map:
			tint = tint.lerp(Color("#b98561"), 0.42)
			points.insert(1, points[0].lerp(points[1], 0.30))
			points.insert(points.size() - 1, points[-1].lerp(points[-2], 0.30))
		for layer: Vector2 in layers:
			var colors := PackedColorArray()
			colors.resize(points.size())
			colors.fill(Color(tint, layer.y))
			if full_map:
				colors[0].a = 0.0
				colors[-1].a = 0.0
			canvas.draw_polyline_colors(points, colors, track.width + layer.x, true)


static func village_scenery_blockers() -> Array:
	return _features.base.landmarks.map(func(item: Dictionary) -> Rect2: return item.footprint)


static func housing_blockers() -> Array:
	return NEIGHBOR_HOMES.duplicate()


# The outer edge is transparent so the candidate ground blends into the meadow.
static var _ground_patch_meshes := {}


static func _patch_mesh(destination: Vector2, source: Vector2, coverage: float, opacity: float = 0.58) -> ArrayMesh:
	var ratio := snappedf(destination.aspect() / source.aspect(), 0.001)
	var key := Vector3(ratio, coverage, opacity)
	if not _ground_patch_meshes.has(key):
		var uv_size := Vector2(minf(1.0, ratio), minf(1.0, 1.0 / ratio)) * coverage
		_ground_patch_meshes[key] = _build_ground_patch_mesh(uv_size, opacity)
	return _ground_patch_meshes[key]


static func _build_ground_patch_mesh(uv_size: Vector2, opacity: float) -> ArrayMesh:
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	const GRID := [0.0, 0.16, 0.32, 0.5, 0.68, 0.84, 1.0]
	for y in GRID.size():
		for x in GRID.size():
			var point := Vector2(GRID[x], GRID[y])
			vertices.append(point)
			uvs.append(Vector2(0.5, 0.5) + (point - Vector2(0.5, 0.5)) * uv_size)
			var radius := point.distance_to(Vector2(0.5, 0.5)) * 2.0
			colors.append(Color(1, 1, 1, opacity * (1.0 - smoothstep(0.12, 0.98, radius))))
			if x > 0 and y > 0:
				var corner := y * GRID.size() + x
				var above := corner - GRID.size()
				triangles.append_array(PackedInt32Array([above - 1, corner - 1, above, above, corner - 1, corner]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# Bake one vertex-colored dirt mesh per map so the world and minimap share the
# same worn widths, grass-softened edges and tapering ends.
static func _trail_mesh(trails: Array) -> ArrayMesh:
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	var lane_count := TRAIL_EDGE.size()
	for trail: Dictionary in trails:
		var points: PackedVector2Array = trail.points
		var distance := 0.0
		var length := 0.0
		for index in range(1, points.size()):
			length += points[index].distance_to(points[index - 1])
		for index in points.size():
			var point := points[index]
			if index > 0:
				distance += point.distance_to(points[index - 1])
			var normal := points[maxi(index - 1, 0)].direction_to(points[mini(index + 1, points.size() - 1)]).orthogonal()
			var tip := smoothstep(0.0, 40.0, minf(distance, length - distance))
			var width := float(trail.width) * (0.17 + 0.83 * tip) * 0.5
			var wear := 0.84 + 0.12 * sin(distance * 0.11 + point.x * 0.041)
			var first := vertices.size()
			for lane in lane_count:
				var edge: float = TRAIL_EDGE[lane]
				var uneven := 1.0 + 0.18 * sin(distance * 0.17 + float(lane) * 2.9)
				vertices.append(point + normal * edge * width * uneven)
				var dirt := Color("#e3c791")
				dirt.a = TRAIL_ALPHA[lane] * tip * wear
				colors.append(dirt)
				if index > 0 and lane > 0:
					var current := first + lane
					var previous := current - lane_count
					triangles.append_array(PackedInt32Array([
						previous - 1, current - 1, previous, previous, current - 1, current]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _build_features(trails: Array, area_rows: Array, landmark_rows: Array, creek: PackedVector2Array,
		compact: bool = false) -> Dictionary:
	var features := {"paths": [], "areas": [], "landmarks": [], "water": creek, "stays": _village_stays}
	for row: Array in trails:
		var control := PackedVector2Array()
		for point: Array in row[1]:
			control.append(Vector2(point[0], point[1]))
		var points := _spline(control, true)
		if compact and not WORK_TRAILS.has(row):
			points = _v2_points(points)
		features.paths.append({"points": points, "width": float(row[0]) * TRAIL_WIDTH_FACTOR})
	features.trail_mesh = _trail_mesh(features.paths)
	for row: Array in area_rows:
		var center := Vector2(row[3][0], row[3][1])
		var transform_area: bool = compact and row[0] != "work"
		var size := Vector2(row[4][0], row[4][1])
		var patch_rect := Rect2(center - size * 0.45, size * 0.90)
		var area_rect := Rect2(center - size / 2.0, size)
		features.areas.append({"id": row[0], "title": row[1], "purpose": row[2],
			"center": V2.point(center) if transform_area else center,
			"size": V2.rectangle(area_rect).size if transform_area else size, "tint": Color(row[5]),
			"wash": _ground_washes(center, size, transform_area),
			"surface": _area_surface(center, size, Color(row[5]), String(row[0]), transform_area),
			"patch_rect": V2.rectangle(patch_rect) if transform_area else patch_rect})
	for row: Array in landmark_rows:
		var foot := Vector2(row[1][0], row[1][1])
		if compact and FULL_LANDMARKS.has(row):
			foot = V2.point(foot)
		var size := Vector2(row[2][0], row[2][1])
		var footprint := Vector2(row[3][0], row[3][1])
		var pivot: Vector2 = row[4] if row.size() > 4 else Vector2(0.5, 0.93)
		features.landmarks.append({"asset": row[0], "foot": foot, "footprint": Rect2(foot - footprint / 2.0, footprint),
			"draw_rect": Rect2(foot - size * pivot, size)})
	return features


static func _build_village_stays() -> Array[Dictionary]:
	var stays: Array[Dictionary] = []
	for row: Array in VILLAGE_STAYS:
		var center: Vector2 = row[1]
		var size: Vector2 = row[2]
		var tint: Color = row[3]
		tint.a = 0.24
		stays.append({"id": row[0], "center": center, "tint": tint,
			"patch_rect": Rect2(center - size * 0.45, size * 0.90), "wash": _ground_washes(center, size)})
	return stays


static func _area_surface(center: Vector2, size: Vector2, tint: Color, id: String, compact: bool) -> ArrayMesh:
	var opacity := 0.48
	if id in ["homes", "square", "ramen", "market", "work"]:
		opacity = 0.92
	elif id in ["forest", "riverside", "meadow"]:
		opacity = 0.74
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in CLEARING_SHAPE.size():
		var edge_a: Vector2 = CLEARING_SHAPE[index] * size * 0.5
		var edge_b: Vector2 = CLEARING_SHAPE[(index + 1) % CLEARING_SHAPE.size()] * size * 0.5
		var points := [edge_a, edge_b, edge_b * 0.60, edge_a, edge_b * 0.60, edge_a * 0.60,
			edge_a * 0.60, edge_b * 0.60, Vector2.ZERO]
		var alphas := [0.0, 0.0, opacity, 0.0, opacity, opacity, opacity, opacity, opacity]
		for vertex in points.size():
			var point: Vector2 = center + points[vertex]
			surface.set_color(Color(tint, alphas[vertex]))
			var position := V2.point(point) if compact else point
			surface.add_vertex(Vector3(position.x, position.y, 0))
	return surface.commit()


static func _ground_washes(center: Vector2, size: Vector2, compact: bool = false) -> Array[PackedVector2Array]:
	var wash: Array[PackedVector2Array] = []
	for band in [1.0, 0.82, 0.63]:
		var polygon := PackedVector2Array()
		for outline: Vector2 in CLEARING_SHAPE:
			polygon.append(center + outline * size / 2.0 * band)
		wash.append(_v2_points(polygon) if compact else polygon)
	return wash


static func _make_atlas_tiles() -> Array[Dictionary]:
	# Each quadrant keeps the atlas registered on its side of the two scale seams.
	var split := V2.CENTRAL_EDGE
	var corners := [Vector2.ZERO, Vector2(split.x, 0), Vector2(0, split.y), split]
	var source_size := V2.SOURCE_BOUNDS.size
	var ends := [split, Vector2(source_size.x, split.y), Vector2(split.x, source_size.y), source_size]
	var result: Array[Dictionary] = []
	for index in corners.size():
		var source := Rect2(corners[index], ends[index] - corners[index])
		result.append({"source": source, "destination": V2.rectangle(source)})
	return result


static func _v2_points(source: PackedVector2Array) -> PackedVector2Array:
	var translated := PackedVector2Array()
	for point in source:
		translated.append(V2.point(point))
	return translated


static func _spline(points: PackedVector2Array, baked: bool = false) -> PackedVector2Array:
	var curve := Curve2D.new()
	for index in points.size():
		var tangent := (points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]) / 6.0
		curve.add_point(points[index], -tangent, tangent)
	if baked:
		curve.bake_interval = 8.0
		return curve.get_baked_points()
	return curve.tessellate(5, 3.0)
