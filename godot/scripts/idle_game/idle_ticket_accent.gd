extends Node2D

# Screen-space accents belong to a single ticket shot. The host supplies the
# pose and facing, never a world target, damage result or movement command.
const INK := Color("#593e36")
const PAPER := Color("#fff9df")
const GOLD := Color("#ffcd52")
const MINT := Color("#a0d9de")
const COLOR := {
	"chiikawa": Color("#ff98ab"), "hachiware": Color("#6fc7ee"),
	"usagi": GOLD, "rakko": MINT, "shisa": Color("#ffac5e"),
	"kani": Color("#ff9397"), "momonga": Color("#90cee3"), "kurimanju": Color("#c78b58"),
}
const TILTS := {
	"chiikawa": [-0.09, 0.09], "hachiware": [-0.13, 0.14], "usagi": [-0.06, -0.18],
	"rakko": [-0.035, 0.055], "shisa": [-0.07, 0.10], "kani": [0.04, -0.11],
	"momonga": [-0.11, -0.04], "kurimanju": [-0.03, 0.05],
}
var resident: String
var elapsed := 0.0


func tilt() -> float:
	var angles: Array = TILTS[resident]
	var gather := smoothstep(0.0, 0.37, elapsed)
	var flash := smoothstep(0.46, 0.65, elapsed)
	var settle := 1.0 - smoothstep(0.95, 1.56, elapsed)
	return lerpf(angles[0] * gather, angles[1], flash) * settle


func _draw() -> void:
	var peak := smoothstep(0.48, 0.69, elapsed) * (1.0 - smoothstep(0.86, 1.28, elapsed))
	var tone: Color = COLOR[resident]
	match resident:
		"rakko":
			# A silver toy emblem and a short crescent of light.
			var crest := PackedVector2Array([Vector2(12, -30), Vector2(57, -74),
				Vector2(73, -76), Vector2(68, -60), Vector2(25, -18)])
			draw_colored_polygon(crest, Color("#e9f7fb"))
			draw_colored_polygon(PackedVector2Array([crest[2], crest[3], crest[4], Vector2(19, -24)]), MINT)
			crest.append(crest[0])
			draw_polyline(crest, INK, 2.0, true)
			draw_line(Vector2(7, -36), Vector2(31, -12), INK, 6.0, true)
			draw_line(Vector2(7, -36), Vector2(31, -12), PAPER, 3.5, true)
			draw_circle(Vector2(12, -18), 4.5, INK, true, -1, true)
			draw_circle(Vector2(12, -18), 2.5, PAPER, true, -1, true)
			if peak > 0.01:
				var center := Vector2(30, -40)
				draw_arc(center, 50.0, -1.28, 0.94, 22, Color(MINT, peak), 7.0, true)
				draw_arc(center, 50.0, -1.12, 0.84, 22, Color(PAPER, peak), 3.2, true)
			_star(Vector2(72, -75), 2.0 + peak * 10.0, GOLD)
		"usagi":
			var wand := PackedVector2Array([Vector2(-13, -19), Vector2(48, -39)])
			draw_polyline(wand, INK, 6.0, true)
			draw_polyline(wand, Color("#f0af4b"), 3.4, true)
			for tip in wand:
				draw_circle(tip, 4.7, INK, true, -1, true)
				draw_circle(tip, 3.0, Color("#e78a52"), true, -1, true)
			_star(Vector2(52, -42), 10.0 * peak, GOLD)
		"shisa":
			for i in 5:
				var center := Vector2(48, -45) + Vector2.RIGHT.rotated(i * TAU / 5.0) * 7.0
				draw_circle(center, 6.0 * peak, Color(tone, peak), true, -1, true)
			_star(Vector2(48, -45), 7.0 * peak, PAPER)
		"kani":
			for i in 2:
				var center := Vector2(34 + i * 14, -40 - i * 15)
				draw_circle(center, 6.0 * peak, Color(tone, peak), true, -1, true)
				draw_circle(center + Vector2(-1.5, -1.5), 2.0 * peak, Color(PAPER, peak), true, -1, true)
		"momonga":
			for i in 3:
				_star(Vector2(-29 + i * 16, -72 - i * 6), peak * (5 + i * 1.5), tone)
		"kurimanju":
			for i in 2:
				draw_arc(Vector2(30, -36), 8.0 + i * 6.0, -0.7, 0.55, 8, Color(tone, peak), 2.8, true)
	if peak < 0.02:
		return
	var center := Vector2(65, -29) if resident in ["chiikawa", "hachiware"] else Vector2(59, -42)
	var count := 5 if resident == "usagi" else 3
	for i in count:
		var angle := lerpf(-1.05, 0.9, float(i) / (count - 1))
		var at := center + Vector2.RIGHT.rotated(angle) * (10 + 19 * smoothstep(0.55, 1.18, elapsed))
		_star(at, peak * (7.0 if i == 1 else 4.4), tone)


func _star(at: Vector2, radius: float, tint: Color) -> void:
	if radius < 0.5:
		return
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.RIGHT.rotated(i * PI / 4) * radius * (1.0 if i % 2 == 0 else 0.34))
	draw_colored_polygon(points, tint)
	points.append(points[0])
	draw_polyline(points, PAPER, 1.4, true)
