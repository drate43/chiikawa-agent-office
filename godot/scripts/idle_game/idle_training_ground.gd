extends RefCounted

# Stable stage keys are shared by the map and X12. Only the wooden signs are scenery.
const STATIONS := {"practice": [2005, 2006], "recovery": [2031, 2030]}
const MARK_RADIUS := 12.0
const SIGN_SIZE := Vector2(132, 24)
const SIGN_INK := Color("#624b31")

var anchors: Dictionary = {}
var labels := {"practice": "랏코와 토벌하러", "recovery": "돌아오는 길", "encounter": "토벌 상대 찾기"}
var enabled := false
var occupied := false
var _signs: Dictionary = {}


func configure(graph: AStar2D, map_mode: String) -> void:
	anchors.clear()
	_signs.clear()
	enabled = false
	if map_mode != "full":
		return
	for node_id: int in STATIONS.practice + STATIONS.recovery:
		if not graph.has_point(node_id):
			return
	for role: String in STATIONS:
		var points: Array[Vector2] = []
		for node_id: int in STATIONS[role]:
			points.append(graph.get_point_position(node_id))
		anchors[role] = points
		var middle := (points[0] + points[1]) / 2.0
		# Leave the fork from both encounter positions to the gate clear.
		var offset := Vector2(0, -39) if role == "practice" else Vector2(46, 78)
		var size := SIGN_SIZE if role == "practice" else Vector2(104, SIGN_SIZE.y)
		_signs[role] = Rect2(middle + offset - size / 2.0, size)
	_signs["encounter"] = Rect2(_signs.practice.position - Vector2(0, 30), SIGN_SIZE)
	enabled = true


func hit_test(point: Vector2) -> String:
	if occupied:
		return ""
	if enabled and _signs.encounter.has_point(point):
		return "encounter"
	for role: String in anchors:
		if _signs[role].has_point(point):
			return role
		for foot: Vector2 in anchors[role]:
			if foot.distance_squared_to(point) <= MARK_RADIUS * MARK_RADIUS:
				return role
	return ""


func draw(canvas: CanvasItem) -> void:
	if not enabled or occupied:
		return
	for role: String in ["practice", "recovery"]:
		var center: Vector2 = _signs[role].get_center()
		var top := center - Vector2(0, 38 if role == "practice" else 8)
		var base := center + Vector2(0, 22)
		canvas.draw_line(top, base, Color("#77533d"), 8.0, true)
		canvas.draw_line(top, base, Color("#c6925c"), 5.0, true)
	for role: String in _signs:
		var plate: Rect2 = _signs[role]
		var left := plate.position
		var right := plate.end
		var edge := PackedVector2Array([left + Vector2(5, 0), Vector2(right.x - 5, left.y),
			Vector2(right.x, left.y + 12), right - Vector2(5, 0), Vector2(left.x + 5, right.y),
			left + Vector2(0, 12), left + Vector2(5, 0)])
		canvas.draw_colored_polygon(edge, Color("#f3d8a1"))
		canvas.draw_polyline(edge, Color("#866347"), 1.5, true)
		for side in [-1, 1]:
			canvas.draw_circle(plate.get_center() + Vector2((plate.size.x * 0.5 - 11.0) * side, 0), 1.8, Color("#97704d"))
		var font := ThemeDB.fallback_font
		var font_size := 15
		var baseline := plate.position.y + (plate.size.y - font.get_height(font_size)) / 2.0 + font.get_ascent(font_size)
		canvas.draw_string(font, Vector2(plate.position.x, baseline), labels[role],
			HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, font_size, SIGN_INK)
