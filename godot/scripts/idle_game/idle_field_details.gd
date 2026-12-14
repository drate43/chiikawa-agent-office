extends RefCounted

const WASH := preload("res://assets/candidates/v2_nature_models/wash.png")
const ART := {
	"mushroom": preload("res://assets/candidates/v2_encounter_models/goblin_mushroom.png"),
	"bank": preload("res://assets/candidates/v2_nature_models/bank.png"),
	"bed": preload("res://assets/candidates/v2_nature_models/bed.png"),
	"bundle": preload("res://assets/candidates/v2_object_models/bundle.png"),
	"clover": preload("res://assets/candidates/v2_nature_models/clover.png"),
	"garden": preload("res://assets/candidates/v2_object_models/garden.png"),
	"hollow": preload("res://assets/candidates/v2_nature_models/hollow.png"),
	"linen": preload("res://assets/candidates/v2_object_models/linen.png"),
	"rockrose": preload("res://assets/candidates/v2_nature_models/rockrose.png"),
}
# World-space rectangles in the compact map. The optional third value mirrors a planting.
const VILLAGE := [
	["linen", Rect2(32, 344, 93, 56)],
	["garden", Rect2(4, 530, 61, 39)],
	["bundle", Rect2(191, 852, 70, 53)],
	["bed", Rect2(394, 71, 130, 56)],
	["rockrose", Rect2(1346, 609, 94, 41), true],
	["clover", Rect2(778, 425, 56, 23)],
	["rockrose", Rect2(704, 113, 88, 39)],
	["rockrose", Rect2(16, 730, 67, 30), true],
	["clover", Rect2(1073, 919, 66, 23)],
	["clover", Rect2(149, 937, 42, 18)],
	["clover", Rect2(322, 199, 62, 25)],
	["clover", Rect2(56, 680, 54, 22)],
	["bed", Rect2(1064, 802, 163, 70), true],
	["rockrose", Rect2(1232, 997, 133, 59)],
	["clover", Rect2(53, 989, 99, 41)],
]
const EAST := [
	["hollow", Rect2(1464, 110, 140, 97)],
	["clover", Rect2(1485, 719, 69, 28)],
	["clover", Rect2(1419, 590, 86, 35)],
]
const OUTER := [
	["mushroom", Rect2(1770, 384, 26, 26)],
	["bed", Rect2(1570, 1109, 142, 61)],
	["rockrose", Rect2(305, 1169, 98, 43)],
	["bed", Rect2(843, 1207, 145, 63), true],
	["clover", Rect2(1000, 1028, 95, 39)],
	["clover", Rect2(2074, 891, 106, 43)],
	["bed", Rect2(2288, 545, 129, 55)],
	["rockrose", Rect2(2155, 1211, 106, 48), true],
	["bank", Rect2(2238, 221, 99, 71)],
	["bank", Rect2(2351, 349, 71, 51), true],
	["rockrose", Rect2(2326, 214, 97, 43)],
	["clover", Rect2(2291, 883, 76, 31)],
	["clover", Rect2(1305, 1219, 91, 37)],
	["bed", Rect2(1638, 856, 108, 46), true],
	["bed", Rect2(108, 1096, 132, 57)],
]

# Feathered woodland shade and sunlit patches use the same watercolour edge.
const SHADE := [
	Rect2(-86, 196, 418, 243), Rect2(31, 38, 421, 232), Rect2(325, 249, 371, 265),
	Rect2(1063, 84, 453, 235), Rect2(876, 326, 259, 175), Rect2(1059, 587, 511, 241),
	Rect2(38, 742, 339, 227), Rect2(897, 824, 562, 327), Rect2(1371, 13, 655, 345),
	Rect2(1952, 379, 457, 256), Rect2(1287, 675, 574, 321), Rect2(1472, 1016, 553, 306),
	Rect2(-85, 945, 582, 333), Rect2(2145, 1148, 448, 237),
	Rect2(2170, 76, 384, 380), Rect2(1990, 441, 497, 221),
]
const SUN := [
	Rect2(189, 347, 310, 187), Rect2(572, 134, 399, 234), Rect2(636, 447, 304, 220),
	Rect2(197, 544, 435, 198), Rect2(328, 776, 593, 324), Rect2(1408, 375, 392, 213),
	Rect2(1638, 551, 508, 297), Rect2(2057, 700, 484, 345), Rect2(587, 993, 734, 324),
]

# Pale earth beside the entrances, not additional walking surfaces.
const YARDS := [
	Rect2(27, 493, 260, 168), Rect2(119, 133, 254, 151),
	Rect2(833, 149, 369, 147), Rect2(847, 472, 315, 196),
	Rect2(410, 653, 365, 176),
]


static func draw_washes(canvas: CanvasItem, bounds: Rect2) -> void:
	_wash(canvas, bounds, SHADE, Color("#8ac89c68"))
	_wash(canvas, bounds, SUN, Color("#fff5bb7d"))
	_wash(canvas, bounds, YARDS, Color("#fff0cfbf"))


static func _wash(canvas: CanvasItem, bounds: Rect2, patches: Array, tint: Color) -> void:
	for patch: Rect2 in patches:
		var clipped := bounds.intersection(patch)
		if clipped.has_area():
			var ratio := WASH.get_size() / patch.size
			var source := Rect2((clipped.position - patch.position) * ratio, clipped.size * ratio)
			canvas.draw_texture_rect_region(WASH, clipped, source, tint)


static func draw_props(canvas: CanvasItem, mode: String) -> void:
	_draw_group(canvas, VILLAGE)
	if mode in ["east", "full"]:
		_draw_group(canvas, EAST)
	if mode == "full":
		_draw_group(canvas, OUTER)


static func _draw_group(canvas: CanvasItem, items: Array) -> void:
	for item: Array in items:
		var area: Rect2 = item[1]
		var tone := Color.WHITE
		if item[0] in ["clover", "bed", "rockrose", "bank", "hollow"]:
			# Pull the ground colour into the edge of each planted group.
			var wash := Rect2(area.position + area.size * Vector2(-.32, .30), area.size * Vector2(1.7, 1.16))
			canvas.draw_texture_rect(WASH, wash, false, Color("#87bb7790"))
			if area.end.y < 235 and item[0] != "hollow":
				tone = Color("#edf7e6dd")
			elif area.position.x > 2150:
				tone = Color("#ecfcf7f5")
			else:
				tone = Color("#fffef7f4")
			if item.size() > 2 and item[2]:
				area.size.x *= -1.0
		canvas.draw_texture_rect(ART[item[0]], area, false, tone)
