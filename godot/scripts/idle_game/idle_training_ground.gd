extends RefCounted

# Game reconstruction: ground markings for familiarization and a pause before returning.
# Positions are taken from the existing event stage, and the markings have no collision.
const STATIONS := {"practice": [2005, 2006], "recovery": [2031, 2030]}
const MARK_RADIUS := 12.0
const SIGN_SIZE := Vector2(132, 24)
const SIGN_INK := Color("#624b31")

var anchors: Dictionary = {}
var labels := {"practice": "준비와 발걸음 연습", "recovery": "숨 고르기 · 귀환", "encounter": "토벌 생물 출현 관찰"}
var enabled := false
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
		# The compact layout's entrance passes west of the recovery marks.
		var offset := Vector2(0, -39) if role == "practice" else Vector2(32, 70)
		_signs[role] = Rect2(middle + offset - SIGN_SIZE / 2.0, SIGN_SIZE)
	_signs["encounter"] = Rect2(_signs.practice.position - Vector2(0, 30), SIGN_SIZE)
	enabled = true


func hit_test(point: Vector2) -> String:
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
	for role: String in anchors:
		for foot: Vector2 in anchors[role]:
			if role == "practice":
				canvas.draw_circle(foot, MARK_RADIUS, Color("#e8d3a4"), true, -1, true)
				for offset: Vector2 in [Vector2(-4, -4), Vector2(4, 3)]:
					var toe := foot + offset
					canvas.draw_line(toe + Vector2(-2, 1), toe + Vector2(2, 0), Color("#947858"), 3.5, true)
					canvas.draw_circle(toe + Vector2(2, -0.5), 2.2, Color("#947858"), true, -1, true)
			else:
				canvas.draw_circle(foot, MARK_RADIUS, Color("#c3d197"), true, -1, true)
				canvas.draw_arc(foot, 9.0, 0.22 * PI, 1.78 * PI, 14, Color("#8b9e6e"), 1.4, true)
	for role: String in _signs:
		var plate: Rect2 = _signs[role]
		canvas.draw_rect(plate, Color("#ead7ad"))
		canvas.draw_rect(plate.grow(-1.0), Color("#a68864"), false, 1.5)
		var font := ThemeDB.fallback_font
		var font_size := 15
		var baseline := plate.position.y + (plate.size.y - font.get_height(font_size)) / 2.0 + font.get_ascent(font_size)
		canvas.draw_string(font, Vector2(plate.position.x, baseline), labels[role],
			HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, font_size, SIGN_INK)
