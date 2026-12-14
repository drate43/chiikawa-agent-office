extends RefCounted

const WORLD := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const V2 := preload("res://scripts/idle_game/idle_v2_layout.gd")
const FIELD_DETAILS := preload("res://scripts/idle_game/idle_field_details.gd")
const MEADOW := preload("res://assets/candidates/v2_nature_models/field.png")
const GROVE := preload("res://assets/candidates/v2_nature_models/tree.png")
const TREES := [GROVE, preload("res://assets/candidates/v2_nature_models/pear.png"),
	preload("res://assets/candidates/v2_nature_models/elm.png")]
const GRASSES := [preload("res://assets/candidates/v2_nature_models/tuft.png"),
	preload("res://assets/candidates/v2_nature_models/sprig.png"),
	preload("res://assets/candidates/v2_nature_models/sedge.png")]
const GROVE_SOURCE_RECT := Rect2(1980, 45, 205, 137)
const BLOSSOM := preload("res://assets/candidates/v2_nature_models/blossom.png")
const ART := {
	"seed_basket": preload("res://assets/candidates/v2_object_models/seed_basket.png"),
	"flowers": preload("res://assets/candidates/v2_nature_models/flowers.png"),
	"bush": preload("res://assets/candidates/v2_nature_models/bush.png"),
	"trees": GROVE,
	"rock": preload("res://assets/candidates/v2_nature_models/rock.png"),
	"bench": preload("res://assets/candidates/v2_object_models/bench.png"),
}
# Paint doorsteps and curved approaches here. V2.worn_tracks owns the connecting
# roads; parallel walking or waiting positions share one worn surface.
const VILLAGE_TRAILS := [
	[25, [[135, 560], [155, 565], [183, 579], [227, 580], [267, 578]]],
	[27, [[653, 385], [698, 385], [740, 382], [800, 360],
		[910, 408], [1000, 344], [1060, 344], [1110, 344], [1150, 298]]],
	[20, [[246, 225], [250, 260], [273, 290], [303, 302], [335, 307]]],
	[16, [[775, 282], [786, 230], [803, 172]], Color("#dfc8a5bd")],
	[18, [[183, 579], [180, 614], [180, 653], [145, 658], [103, 653]]],
	[24, [[335, 307], [420, 306], [510, 314], [575, 317], [610, 318], [690, 306], [775, 282]]],
	[16, [[1049, 318], [1058, 297], [1066, 278]], Color("#dfc8a5bd")],
	[17, [[1150, 298], [1186, 278], [1200, 255]], Color("#dfc8a5bd")],
	[16, [[610, 318], [610, 297], [610, 283]], Color("#dfc8a5bd")],
	[29, [[846, 665], [900, 681], [1000, 684], [1070, 678], [1128, 660], [1165, 640]]],
	[19, [[900, 681], [899, 642], [900, 602]], Color("#dfc8a5bd")],
	[20, [[1128, 660], [1130, 630], [1120, 578]], Color("#dfc8a5bd")],
]
const WORK_TRAILS := [
	[28, [[350, 806], [450, 806], [523, 791], [617, 791], [740, 796], [810, 806], [945, 806]]],
	[23, [[268, 660], [295, 687], [319, 720], [335, 774], [350, 806]]],
]
const EAST_TRAILS := [
	[27, [[1455, 310], [1532, 324], [1600, 350], [1645, 382], [1680, 420]]],
]
const FULL_TRAILS := [
	# One entrance per clearing. Other positions are reached over grass.
	[22, [[2000, 420], [2049, 387], [2100, 345], [2150, 305]], Color("#dad19acf")],
	[22, [[2100, 700], [2115, 794], [2150, 975], [2200, 1150]]],
	[18, [[2800, 1370], [2850, 1305], [2880, 1240]], Color("#d9c29aa8")],
	[19, [[2850, 700], [2850, 738], [2850, 770]], Color("#dfc8a5bd")],
	[27, [[2330, 420], [2361, 382], [2405, 320], [2400, 250]], Color("#dfbf99f2")],
]
const VILLAGE_AREAS := [
	["homes", "치이카와의 집", "집 앞에서 공부하고 들판으로 가는 길", [135, 560], [330, 246], "#f4e5c8"],
	["hachiware_cave", "하치와레의 동굴집", "갑옷 씨 일행이 비를 피한 집", [246, 225], [356, 234], "#a8b88b"],
	["western_stalls", "검정 공부 마당", "집 가까이에서 풀뽑기 검정을 공부", [185, 682], [280, 157], "#e2c596"],
	["market", "중앙 장터", "포셰트 진열과 헌책 구경", [965, 233], [435, 222], "#ede0bf"],
	["square", "만남의 광장", "친구를 만나 쉬거나 산책을 이어가는 곳", [804.5, 594.5], [340, 196], "#f2e3c3"],
	["pochette", "포셰트 잠옷 노점", "포셰트 갑옷 씨의 손수 만든 잠옷", [1114, 194], [236, 165], "#e5c69e"],
	["shared_shade", "공동 그늘막", "장터 서쪽에 재료를 모아 세우는 그늘막", [610, 178], [284, 179], "#b5cb89"],
	["work", "남서 풀뽑기 일터", "노동 접수 뒤 지정된 풀밭으로 이동", [650, 938], [600, 310], "#f1efd8"],
	["market_backyard", "상점 뒤뜰", "일터와 상점 사이를 잇는 잔디 마당", [1004, 368], [222, 150], "#b8c88d"],
	["ramen", "라멘 가게", "라멘 갑옷 씨의 가게와 시사의 조수 자리", [1054, 636], [315, 216], "#f4e2c5"],
]
# These flat ground patches distinguish places to stop from the narrow dirt branches.
const VILLAGE_STAYS := [
	["ramen_service", Vector2(1120, 578), Vector2(56, 43), Color("#d7b18b")],
	["friend", Vector2(804.5, 594.5), Vector2(177, 70), Color("#d4b07d")],
	["temporary_roles", Vector2(377, 760), Vector2(255, 68), Color("#cfb88c")],
	["testing", Vector2(124, 885), Vector2(154, 62), Color("#d6b88a")],
	["reviewing", Vector2(713, 569), Vector2(138, 69), Color("#d3b487")],
	["bookshop", Vector2(888, 205), Vector2(108, 52), Color("#ddc7a3")],
	["pochette", Vector2(1114, 263), Vector2(198, 73), Color("#dec096")],
	["labor", Vector2(635, 780), Vector2(323, 92), Color("#dbc69b")],
]
const EAST_AREAS := [
	["east_trail", "동쪽 산책길", "마을과 동쪽 들판을 잇는 산책길", [1590, 363], [330, 168], "#c1d396"],
]
const FULL_AREAS := [
	["forest", "숲", "숲 안쪽 관찰과 만남", [2040, 250], [565, 379], "#7d9e76"],
	["training", "토벌장", "랏코와 함께 토벌하러", [2450, 259], [366, 247], "#d8c593"],
	["meadow", "동쪽 초원", "풀밭 산책과 휴식", [2100, 800], [620, 355], "#afca8d"],
	["riverside", "강변", "마른 강변 산책", [2500, 651], [415, 286], "#dcd1ae"],
	["east_walk", "동쪽 전망 자리", "강 쪽 전망과 쉼", [2850, 770], [380, 254], "#b9d393"],
	["outer_living", "들판 쉼 자리", "자연 생활권 안의 짧은 쉼", [2300, 1150], [390, 263], "#d4cfa2"],
	["southeast_rest", "남동쪽 풀밭", "풀밭에서 잠시 쉬는 곳", [2880, 1240], [361, 247], "#bbcc94"],
	["south_meadow", "남쪽 들판", "마을 밖 산책", [560, 1235], [500, 359], "#bad08c"],
	["south_crossing", "남쪽 들판길", "강변과 들판을 잇는 산책길", [1600, 1180], [610, 270], "#a9c989"],
]
const VILLAGE_LANDMARKS := [
	# Source pivot from the Blender sprite manifest, normalized against the full PNG.
	["seed_basket", [395, 1015], [80, 80], [40, 21], Vector2(0.5, 228.0 / 256.0)],
	["trees", [102, 175], [136, 151], [30, 18]],
	["trees", [395, 193], [130, 157], [28, 18]],
	["trees", [437, 221], [93, 107], [23, 14]],
	["rock", [152, 223], [83, 56], [30, 16]],
	["rock", [341, 220], [87, 51], [31, 14]],
	["bush", [117, 236], [83, 46], [30, 13]],
	["bush", [388, 237], [92, 48], [29, 13]],
	["trees", [202, 382], [112, 128], [27, 17]],
	["bush", [243, 383], [80, 48], [25, 12]],
	["trees", [452, 433], [84, 100], [23, 14]],
	["flowers", [478, 443], [53, 31], [23, 11]],
	["bush", [954, 445], [92, 53], [29, 13]],
	["trees", [1332, 215], [144, 168], [32, 17]],
	["flowers", [1293, 225], [94, 57], [28, 13]],
	["trees", [1400, 259], [105, 133], [28, 17]],
	["bush", [1220, 747], [97, 58], [29, 12]],
	["trees", [1190, 856], [129, 155], [31, 19]],
	["trees", [1273, 867], [101, 125], [22, 17]],
	["rock", [1255, 888], [72, 46], [27, 12]],
]
# Raised scenery is placed beyond the off-road walking patches or on stage edges.
const FULL_LANDMARKS := [
	["trees", [1875, 161], [106, 140], [28, 16]],
	["flowers", [2235, 311], [65, 44], [20, 10]],
	["rock", [2655, 480], [68, 48], [21, 13]],
	["rock", [2260, 207], [61, 43], [21, 15]],
	["bush", [2591, 287], [110, 74], [42, 20]],
	["flowers", [2660, 539], [112, 74], [40, 18]],
	["rock", [2700, 616], [61, 44], [20, 16]],
	["flowers", [2770, 618], [88, 60], [24, 14]],
	["bench", [2755, 632], [131, 70], [54, 17]],
	["trees", [2103, 1032], [98, 133], [24, 14]],
	["bush", [2011, 1038], [105, 71], [47, 18]],
	["flowers", [2950, 1480], [135, 91], [30, 15]],
	["trees", [3090, 1480], [120, 161], [30, 16]],
	["rock", [3080, 1450], [80, 55], [22, 14]],
	["trees", [1520, 1480], [170, 181], [33, 17]],
	["rock", [1620, 1450], [96, 62], [24, 15]],
	["bush", [1665, 1459], [108, 72], [29, 14]],
	["trees", [285, 1335], [97, 126], [22, 15]],
]
# This stretch lies northeast of the dry riverside and outside all walking patches.
const CREEK := [Vector2(2760, 0), Vector2(2760, 40), Vector2(2790, 85), Vector2(2760, 208),
	Vector2(2693, 318), Vector2(2710, 404), Vector2(2850, 470), Vector2(3000, 489),
	Vector2(3100, 453), Vector2(3160, 482), Vector2(3200, 482)]
const TRAIL_WIDTH_FACTOR := 0.67
const TRAIL_EDGE := [-1.0, -.83, -.71, -.56, -.26, 0.0, .28, .54, .72, .85, 1.0]
const TRAIL_ALPHA := [0.0, .31, .73, .91, .95, .98, .96, .91, .76, .29, .0]
const CLEARING_SHAPE := [Vector2(-0.98, -0.18), Vector2(-0.72, -0.68), Vector2(-0.14, -0.91),
	Vector2(0.37, -0.82), Vector2(0.84, -0.52), Vector2(1.0, -0.06), Vector2(0.83, 0.52),
	Vector2(0.31, 0.82), Vector2(-0.23, 0.91), Vector2(-0.76, 0.61), Vector2(-1.02, 0.26)]

static var water := _v2_points(_spline(PackedVector2Array(CREEK)))
static var _stream := _stream_mesh()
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
	var texels := Vector2(MEADOW.get_size()) / V2.SOURCE_BOUNDS.size
	if mode == "full":
		for tile: Dictionary in _full_atlas_tiles:
			canvas.draw_texture_rect_region(MEADOW, tile.destination,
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
			canvas.draw_mesh(_patch_mesh(patch.size, texture.get_size(), coverage, 0.16), texture, placement)
	for stay: Dictionary in features.stays:
		for layer: PackedVector2Array in stay.wash:
			canvas.draw_colored_polygon(layer, stay.tint)
		canvas.draw_texture_rect(FIELD_DETAILS.WASH, stay.patch_rect, false, Color("#fff0cb73"))
	FIELD_DETAILS.draw_washes(canvas, bounds)
	_draw_grass(canvas, bounds)
	for foot: Vector2 in [Vector2(135, 560), Vector2(246, 225), Vector2(993, 548), Vector2(570, 740),
			Vector2(1114, 242), Vector2(922, 176)]:
		canvas.draw_texture_rect(FIELD_DETAILS.WASH, Rect2(foot - Vector2(104, 31), Vector2(208, 62)), false, Color("#b38e58a9"))
	for foot: Vector2 in [Vector2(59, 545), Vector2(163, 227), Vector2(323, 223), Vector2(1071, 548),
			Vector2(486, 729), Vector2(1212, 218), Vector2(1016, 186), Vector2(212, 537)]:
		var flowers := Vector2(49, 23) * (.94 + .21 * sin(foot.x))
		canvas.draw_texture_rect(ART.flowers, Rect2(foot - flowers * Vector2(.5, 1), flowers), false)
	canvas.draw_mesh(features.trail_mesh, null)
	_draw_worn_tracks(canvas, worn_tracks, mode)
	# One scuffed surface at a fork keeps the tapered branch edges from
	# appearing as cuts across the older road.
	for fork: Vector2 in [Vector2(183, 579), Vector2(267, 578), Vector2(268, 660), Vector2(335, 307),
			Vector2(350, 500), Vector2(610, 318), Vector2(775, 282), Vector2(865, 267), Vector2(1049, 318),
			Vector2(580, 493), Vector2(653, 385), Vector2(1000, 344), Vector2(1150, 298), Vector2(1165, 640),
			Vector2(1128, 660), Vector2(900, 681), Vector2(846, 665), Vector2(783, 610), Vector2(636, 570),
			Vector2(350, 803), Vector2(810, 806), Vector2(945, 806)]:
		_junction(canvas, fork)
	# Blend the collection windows and notice board into one forecourt.
	for foot: Vector2 in [Vector2(523, 785), Vector2(617, 785), Vector2(702, 785)]:
		canvas.draw_texture_rect(FIELD_DETAILS.WASH, Rect2(foot - Vector2(89, 39), Vector2(178, 78)), false, Color("#ffe9bce8"))
	if mode in ["east", "full"]:
		for fork: Vector2 in [Vector2(1455, 310), Vector2(1680, 420)]:
			_junction(canvas, V2.point(fork) if mode == "full" else fork)
	if mode == "full":
		# The last few steps fan out on trampled ground in front of the sign.
		var clearing := V2.point(Vector2(2450, 265))
		for size: Vector2 in [Vector2(177, 108), Vector2(133, 79)]:
			canvas.draw_texture_rect(FIELD_DETAILS.WASH, Rect2(clearing - size * .5, size), false, Color("#ffe9bde0"))
		for fork: Vector2 in [Vector2(2000, 420), Vector2(2330, 420), Vector2(2100, 700),
				Vector2(2850, 700), Vector2(2200, 1150), Vector2(2800, 1370)]:
			_junction(canvas, V2.point(fork))
	_draw_fringe(canvas, features.fringe)
	if not features.water.is_empty():
		_draw_creek(canvas)
	FIELD_DETAILS.draw_props(canvas, mode)
	if mode == "full":
		# A low, broken edge ties the forest opening to the grove.
		for root: Vector2 in [Vector2(1703, 174), Vector2(1731, 192), Vector2(1807, 176), Vector2(1871, 191)]:
			var bank := Vector2(78, 37) * (.95 + .18 * cos(root.x))
			canvas.draw_texture_rect(FIELD_DETAILS.WASH, Rect2(root - bank, bank * 2), false, Color("#539b6778"))
			var shrub: Texture2D = ART.flowers if root.x in [1731.0, 1871.0] else ART.bush
			canvas.draw_texture_rect(shrub, Rect2(root - bank * Vector2(.5, .9), bank), false, Color("#e2f5d9"))
		# Draw the farther crowns first, then bring the two pale trunks forward.
		for tree: Vector3 in [Vector3(68, 98, 93), Vector3(153, 104, 84), Vector3(118, 113, 110),
				Vector3(37, 119, 104), Vector3(169, 129, 95), Vector3(84, 123, 130)]:
			var tree_size := Vector2(.81, 1.0) * tree.z
			var foot := grove_rect.position + Vector2(tree.x, tree.y)
			var hue := Color("#c0decc") if tree.y < 115 else Color.WHITE
			draw_shadow(canvas, foot, tree.z * .22)
			canvas.draw_texture_rect(TREES[int(tree.x) % 3], Rect2(foot - tree_size * Vector2(.5, .93), tree_size), false, hue)
	for item: Dictionary in features.landmarks:
		var footprint: Rect2 = item.draw_rect
		draw_shadow(canvas, item.foot, footprint.size.x * .32)
		var sprite: Texture2D = ART[item.asset]
		if item.asset == "trees":
			sprite = TREES[int(item.foot.x + item.foot.y) % TREES.size()]
		canvas.draw_texture_rect(sprite, footprint, false)


# Soil, reeds and blossoms are stable in world space across zoom levels.
static func _draw_grass(canvas: CanvasItem, bounds: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 338
	for i in 370:
		var base := Vector2(rng.randf_range(0, V2.BOUNDS.end.x), rng.randf_range(0, V2.BOUNDS.end.y))
		var spread := rng.randf_range(.66, 1.17)
		var count := rng.randi_range(1, 3)
		if not bounds.has_point(base):
			continue
		if i % 5 == 0:
			canvas.draw_line(base, base + Vector2(6 * spread, -.8), Color("#ac795761"), 1.4, true)
			continue
		var patch := Vector2(39 + 19 * count, 27) * spread
		canvas.draw_texture_rect(FIELD_DETAILS.WASH, Rect2(base - patch * .5, patch), false, Color("#91ca75b5"))
		for j in count:
			var foot := base + Vector2((j - (count - 1) * .5) * 14, sin(i * 4 + j * 2) * 4) * spread
			var size := Vector2(25, 12) * spread * (1.0 + .17 * sin(i + j))
			canvas.draw_texture_rect(GRASSES[(i + j) % GRASSES.size()], Rect2(foot - size * Vector2(.5, .88), size),
				false, Color(1, 1, 1, .81))
		if i % 17 == 0:
			var size := Vector2.ONE * 13 * spread
			canvas.draw_texture_rect(BLOSSOM, Rect2(base - size, size), false)


# The banks vary independently within the same 36 px clearance as the mapped creek.
static func _draw_creek(canvas: CanvasItem) -> void:
	canvas.draw_mesh(_stream, null)
	var distance := 0.0
	var next_glint := 14.0
	for index in range(1, water.size()):
		var a := water[index - 1]
		var b := water[index]
		var length := a.distance_to(b)
		while next_glint < distance + length:
			var along := a.direction_to(b)
			var across := along.orthogonal()
			var p := a + along * (next_glint - distance)
			var ripple := p + across * 11 * sin(next_glint * .14)
			var span := 8 + 5 * cos(next_glint * .1)
			canvas.draw_polyline(PackedVector2Array([ripple, ripple + along * span * .5 + across, ripple + along * span]),
				Color("#f9ffffe6"), 1.7, true)
			if index % 3 != 0:
				canvas.draw_line(ripple - across * 3, ripple + along * span * .6 - across * 3, Color("#edfaffce"), 1.25, true)
			if index % 7 == 0:
				var bank := p + across * (39 if index % 2 == 0 else -39)
				var size := Vector2(33, 22) * (1 + .22 * sin(index))
				var foot := bank + Vector2(0, size.y * .31)
				draw_shadow(canvas, foot, size.x * .43)
				canvas.draw_texture_rect(ART.rock, Rect2(bank - size * .5, size), false)
			next_glint += 28 + sin(index * 2) * 12
		distance += length


static func _stream_mesh() -> ArrayMesh:
	const OFFSETS := [-1.0, -.90, -.79, -.73, -.68, -.52, -.21, .29, .58, .71, .78, .91, 1.0]
	const COLORS := ["e5d09e00", "e6cc9f", "fff6dc", "acccbd", "d2f4ea", "ace5ea", "8ecfe2",
		"98daeb", "b3e9ee", "e4fbf1", "ffefc6", "e5cd9c", "e5d09e00"]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var distance := 0.0
	for i in water.size():
		if i > 0:
			distance += water[i].distance_to(water[i-1])
		var normal := water[maxi(i-1, 0)].direction_to(water[mini(i+1, water.size()-1)]).orthogonal()
		for j in OFFSETS.size():
			var offset: float = OFFSETS[j]
			var bend := 2.7 * sin(distance * .055 + signf(offset)) + 1.2 * cos(distance * .09)
			var point := water[i] + normal * offset * (32.0 + bend)
			surface.set_color(Color(COLORS[j]))
			surface.add_vertex(Vector3(point.x, point.y, 0))
			if i and j:
				var corner := i * OFFSETS.size() + j
				var above := corner - OFFSETS.size()
				for vertex: int in [above-1, corner-1, above, above, corner-1, corner]:
					surface.add_index(vertex)
	return surface.commit()


# Bake the extra branches once per route layout, using the same soil as the village.
static var _track_art := {}


static func _draw_worn_tracks(canvas: CanvasItem, tracks: Array[Dictionary], mode: String) -> void:
	if tracks.is_empty():
		return
	var key := tracks.hash()
	if not _track_art.has(mode) or _track_art[mode].key != key:
		var trails := []
		for track: Dictionary in tracks:
			var route: PackedVector2Array = track.points
			var start := route[0] + route[1].direction_to(route[0]) * 8.0
			var finish := route[-1] + route[-2].direction_to(route[-1]) * 8.0
			var controls := PackedVector2Array([start])
			for i in range(1, track.points.size() - 1):
				var corner: Vector2 = track.points[i]
				for neighbor: int in [i - 1, i + 1]:
					var other: Vector2 = track.points[neighbor]
					controls.append(corner.move_toward(other, minf(47.0, corner.distance_to(other) * .43)))
			controls.append(finish)
			trails.append({"points": _spline(controls, true), "width": track.width, "tint": track.tint})
		var fringe := []
		_track_art[mode] = {"key": key, "mesh": _trail_mesh(trails, fringe), "fringe": fringe}
	canvas.draw_mesh(_track_art[mode].mesh, null)
	_draw_fringe(canvas, _track_art[mode].fringe)


static func _junction(canvas: CanvasItem, point: Vector2) -> void:
	var size := Vector2(79, 61)
	canvas.draw_texture_rect(FIELD_DETAILS.WASH, Rect2(point - size * .5, size), false, Color("#ffeac4ea"))


static func _draw_fringe(canvas: CanvasItem, fringe: Array) -> void:
	for mark: Dictionary in fringe:
		if mark.has("stroke"):
			canvas.draw_line(mark.stroke, mark.end, mark.tint, mark.weight, true)
		else:
			canvas.draw_texture_rect(mark.texture, mark.rect, false, mark.tint)


static func _verge(fringe: Array, rng: RandomNumberGenerator, center: Vector2, normal: Vector2, width: float) -> void:
	var side := normal if rng.randf() < .5 else -normal
	var foot := center + side * width * rng.randf_range(.72, 1.04)
	if rng.randf() < .24:
		var tangent := side.orthogonal()
		var rim := center + side * width * .72
		fringe.append({"stroke": rim, "end": rim + tangent * rng.randf_range(5, 15),
			"weight": 1.0, "tint": Color("#ab804a4d")})
	var size := Vector2(30, 16) * rng.randf_range(.7, 1.5)
	fringe.append({"texture": FIELD_DETAILS.WASH, "rect": Rect2(foot - size * .5, size), "tint": Color("#a8a74b85")})
	if rng.randf() < .43:
		var blades := Vector2(20, 10) * rng.randf_range(.58, 1.18)
		fringe.append({"texture": GRASSES[rng.randi_range(0, 2)], "rect": Rect2(foot - blades * Vector2(.5, .88), blades),
			"tint": Color("#ffffffbd")})
	else:
		# A dry-brush mark stays legible where a miniature boulder would alias.
		var stroke := side.orthogonal() * rng.randf_range(2.0, 5.0)
		var drift := center + side * width * rng.randf_range(.45, .71)
		fringe.append({"stroke": drift, "end": drift + stroke, "weight": 1.15, "tint": Color("#bd8b585c")})


static func village_scenery_blockers() -> Array:
	return _features.base.landmarks.map(func(item: Dictionary) -> Rect2: return item.footprint)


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


# The minimap uses compacted dirt width. On the ground, irregular shoulders
# blend into grass beyond it. Every tint and clump stays fixed across redraws.
static func _trail_mesh(trails: Array, fringe: Array) -> ArrayMesh:
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	var lane_count := TRAIL_EDGE.size()
	var rng := RandomNumberGenerator.new()
	for trail: Dictionary in trails:
		var points: PackedVector2Array = trail.points
		rng.seed = hash(points[0])
		var next_detail := rng.randf_range(19, 54)
		var distance := 0.0
		var length := 0.0
		for index in range(1, points.size()):
			length += points[index].distance_to(points[index - 1])
		var tint: Color = trail.get("tint", Color("#dfba90"))
		for index in points.size():
			var point := points[index]
			if index > 0:
				distance += point.distance_to(points[index - 1])
			var normal := points[maxi(index - 1, 0)].direction_to(points[mini(index + 1, points.size() - 1)]).orthogonal()
			var tip := smoothstep(0.0, minf(21.0, length * .35), minf(distance, length - distance))
			# Lighter, seldom-used paths dissolve into the grass beyond their last turn.
			if tint.a < 1.0:
				tip *= smoothstep(0.0, minf(60.0, length * .76), length - distance)
			var phase := point.x * .049 + point.y * .032
			var width := float(trail.width) * (1.27 + .045 * sin(phase) + .028 * cos(distance * .078))
			# Soft ends lose pigment rather than shrinking to a pointed tip.
			width *= .24 + .76 * (smoothstep(0.0, 16.0, distance) if tint.a < 1.0 else smoothstep(0.0, .76, tip))
			var center := point + normal * tip * (1.05 * sin(phase) + .32 * sin(distance * .096))
			if distance > next_detail and tip > .8:
				_verge(fringe, rng, center, normal, width)
				next_detail = distance + rng.randf_range(28, 72)
			var first := vertices.size()
			for lane in lane_count:
				var edge: float = TRAIL_EDGE[lane]
				var uneven := 1.0 + .033 * sin(distance * .19 + edge * 2.3) + rng.randf_range(-.013, .013)
				vertices.append(center + normal * edge * width * uneven)
				var dirt := Color("#ffebc4").lerp(tint, smoothstep(.36, .78, absf(edge)) * .92)
				dirt = dirt.lerp(Color("#fff7db"), rng.randf_range(.0, .27) + .13 * sin(phase + lane))
				if lane == 2 or lane == lane_count - 3:
					dirt = dirt.lerp(Color("#bc9761"), rng.randf_range(.0, .22))
				dirt.a = TRAIL_ALPHA[lane] * tip * tint.a * rng.randf_range(.87, 1.0)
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
		var trail := {"points": points, "width": float(row[0]) * TRAIL_WIDTH_FACTOR}
		if row.size() > 2:
			trail.tint = row[2]
		features.paths.append(trail)
	features.fringe = []
	features.trail_mesh = _trail_mesh(features.paths, features.fringe)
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
		tint.a = 0.084
		stays.append({"id": row[0], "center": center, "tint": tint,
			"patch_rect": Rect2(center - size * 0.45, size * 0.90), "wash": _ground_washes(center, size)})
	return stays


static func _area_surface(center: Vector2, size: Vector2, tint: Color, id: String, compact: bool) -> ArrayMesh:
	var opacity := 0.19
	if id in ["homes", "square", "ramen", "market", "work"]:
		opacity = 0.39
	elif id in ["forest", "riverside", "meadow"]:
		opacity = 0.32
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
		curve.bake_interval = 6.0
		var road := curve.get_baked_points()
		# Soften short bends in the paint without moving the graph or its endpoints.
		for pass_index in 2:
			var snapshot := road.duplicate()
			for i in range(1, road.size() - 1):
				var radius := mini(3, mini(i, road.size() - 1 - i))
				road[i] = snapshot[i].lerp((snapshot[i - radius] + snapshot[i + radius]) * .5, .54)
		return road
	return curve.tessellate(5, 3.0)


static func draw_shadow(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	var size := Vector2(radius * 3.2, radius * .84)
	canvas.draw_texture_rect(FIELD_DETAILS.WASH, Rect2(center - size * Vector2(.44, .53), size), false, Color("#66845572"))
