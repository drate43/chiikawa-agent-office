extends RefCounted

# The village layout and signs are game design. The stall art is unapproved local candidate art.
const BOOTHS := {
	"labor": preload("res://assets/candidates/v2_facility_exteriors/labor.png"),
	"pochette": preload("res://assets/candidates/v2_facility_exteriors/pochette.png"),
	"ramen": preload("res://assets/candidates/v2_facility_exteriors/ramen.png"),
}
const LABOR_COUNTER := preload("res://assets/candidates/labor_facade_tv_gemini_20261127/facade.png")
const VisualScale := preload("res://scripts/idle_game/idle_world_visual_scale.gd")
const FacilityExteriors := preload("res://scripts/idle_game/idle_facility_exteriors.gd")
const EventStaff := preload("res://scripts/idle_game/idle_event_staff.gd")
const ACTIVITIES := {"labor": "work", "pochette": "pochette_visit", "ramen": "eat"}
const LABEL_INK := Color("#4f372d")
# Ground-level fixtures inside the open-front canopy.
const POCHETTE_FLOOR_UV := Rect2(0.035, 0.79, 0.93, 0.202)
const LABOR_COUNTER_SOURCE := Rect2(120, 536, 684, 220)
# The middle of the painted wooden top sits at row 17 of the 65px source.
const NOODLE_TABLETOP_UV_Y := 17.0 / 65.0

var labels := {"labor": "풀 제출", "pochette": "포셰트 잠옷 노점", "ramen": "로우"}
var anchors: Dictionary = {}
var _booth_rects: Dictionary = {}
var _label_rects: Dictionary = {}
var _pochette_floor := Rect2()
var _noodle_table: Texture2D
var tabletop_center := Vector2.ZERO
var _noodle_table_rect := Rect2()
var _job_board := Rect2()


func configure(activities: Dictionary, path_graph: AStar2D, noodle_table: Texture2D) -> void:
	_noodle_table = noodle_table
	for venue: String in ACTIVITIES:
		var activity: Dictionary = activities[ACTIVITIES[venue]]
		var center := Vector2(float(activity.goal[0]), float(activity.goal[1]))
		var goals: Array[Vector2] = []
		var approaches: Array = activity.get("reception_approaches", activity.approaches) if venue == "labor" else activity.approaches
		for node_id: int in approaches:
			goals.append(path_graph.get_point_position(node_id))
		var staff: Vector2
		var bounds: Rect2
		match venue:
			"labor":
				var reception: Array = activity.get("reception", [center.x + 115, center.y - 130])
				staff = Vector2(reception[0], reception[1])
				var board: Array = activity.ticket_board
				_job_board = Rect2(Vector2(board[0], board[1]) - Vector2(55, 51), Vector2(110, 51))
				_booth_rects[venue] = FacilityExteriors.visual_rect(venue, staff + Vector2(0, -3))
				_label_rects[venue] = Rect2(staff + Vector2(40, -84), Vector2(86, 24))
				bounds = Rect2(staff + Vector2(-62, -119), Vector2(137, 121))
			"pochette":
				staff = center + Vector2(-103, 74)
				var display := FacilityExteriors.visual_rect(venue, center + Vector2(0, 44))
				_booth_rects[venue] = display
				_label_rects[venue] = Rect2(center + Vector2(-56, -145), Vector2(160, 25))
				_pochette_floor = Rect2(display.position + display.size * POCHETTE_FLOOR_UV.position,
					display.size * POCHETTE_FLOOR_UV.size)
				# The visible staff can also be clicked; only the stand’s base blocks movement.
				var staff_top := staff + Vector2(-31, EventStaff.FOOT_OFFSET_Y - EventStaff.BODY_HEIGHT)
				bounds = display.merge(Rect2(staff_top, Vector2(62, EventStaff.BODY_HEIGHT)))
			"ramen":
				# The shopkeeper stands between the table and the facade, east of the meeting spot.
				staff = center + Vector2(5, -57)
				_booth_rects[venue] = FacilityExteriors.visual_rect(venue, center + Vector2(0, -86))
				_label_rects[venue] = Rect2(center + Vector2(-67, -202), Vector2(134, 22))
				bounds = Rect2(center + Vector2(-101, -215), Vector2(202, 258))
		anchors[venue] = {"entrance": goals[0], "staff": staff, "goals": goals, "bounds": bounds}

	if _noodle_table != null:
		var meal: Dictionary = activities.shared_meal
		var seat_id := int(meal.approaches[0])
		var seat := path_graph.get_point_position(seat_id)
		tabletop_center = Vector2(float(meal.goal[0]), seat.y - VisualScale.TABLETOP_RISE)
		_noodle_table_rect = VisualScale.tabletop_destination(_noodle_table.get_size(),
			tabletop_center, NOODLE_TABLETOP_UV_Y)


func blocking_rects() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if _pochette_floor.has_area():
		result.append(_pochette_floor)
	if _booth_rects.has("ramen"):
		result.append(_booth_rects.ramen.grow(-1.0))
	if _job_board.has_area():
		result.append(Rect2(_job_board.position.x, _job_board.end.y + 5.0, _job_board.size.x, 13.0))
	return result


func facility_label_rect(venue: String) -> Rect2:
	return _label_rects.get(venue, Rect2())


func reaction_rect(staff_id: String) -> Rect2:
	if not anchors.has(staff_id):
		return Rect2()
	if staff_id == "ramen":
		var sign: Rect2 = _label_rects.ramen
		# The gap beyond the facade sits below the work feet and above the rest mat.
		return Rect2(sign.position + Vector2(sign.size.x + 41, -10), Vector2(230, 24))
	var staff: Vector2 = anchors[staff_id].staff
	return Rect2(staff + Vector2(-115, -130 if staff_id == "labor" else -95), Vector2(230, 28))


func hit_test(point: Vector2) -> String:
	if _job_board.has_point(point):
		return "labor"
	for venue: String in _label_rects:
		if _label_rects[venue].has_point(point):
			return venue
	for venue: String in anchors:
		var anchor: Dictionary = anchors[venue]
		if anchor.bounds.has_point(point) or point.distance_squared_to(anchor.entrance) <= 18.0 * 18.0:
			return venue
	return ""


func draw_facilities(canvas: CanvasItem) -> void:
	for venue: String in anchors:
		var display: Rect2 = _booth_rects[venue]
		canvas.draw_texture(BOOTHS[venue], display.position)
		if venue == "labor":
			# Hide the lower edge of the counter staff's cropped pose behind the sill.
			var counter := Rect2(Vector2(display.get_center().x - 29.0, display.end.y - 43.0), Vector2(58.0, 42.0))
			canvas.draw_texture_rect_region(LABOR_COUNTER, counter, LABOR_COUNTER_SOURCE, Color("#ead2b3"))
		var plate: Rect2 = _label_rects[venue]
		if venue in ["labor", "pochette"]:
			canvas.draw_rect(plate, Color("#fff2d6"))
			canvas.draw_rect(plate, Color("#a98262"), false, 1.5)
		var font := ThemeDB.fallback_font
		var font_size := 20 if venue == "ramen" else 17
		var baseline := plate.position.y + (plate.size.y - font.get_height(font_size)) / 2.0 + font.get_ascent(font_size)
		canvas.draw_string(font, Vector2(plate.position.x, baseline), labels[venue],
			HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, font_size, LABEL_INK)
	if _noodle_table != null:
		canvas.draw_texture_rect(_noodle_table, _noodle_table_rect, false)



func draw_job_tickets(canvas: CanvasItem, picked: Array, full_map: bool) -> void:
	var board := _job_board
	canvas.draw_rect(board, Color("#f1e2c0"))
	canvas.draw_rect(board, Color("#82634a"), false, 2.0)
	for post_x: float in [board.position.x + 6.0, board.end.x - 6.0]:
		canvas.draw_line(Vector2(post_x, board.end.y), Vector2(post_x, board.end.y + 18.0), Color("#82634a"), 4.0)
	var font := ThemeDB.fallback_font
	canvas.draw_string(font, board.position + Vector2(0.0, 14.0), "일감 표",
		HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 12, LABEL_INK)
	var jobs := {"work": "풀", "labor_collect": "채집", "labor_stickers": "스티커", "labor_scout": "토벌"}
	for index in jobs.size():
		var action: String = jobs.keys()[index]
		var pin := board.position + Vector2(15.0 + index * 26.5, 20.0)
		canvas.draw_circle(pin, 2.0, LABEL_INK, true, -1.0, true)
		if not picked.has(action):
			var tag := Rect2(pin + Vector2(-12.0, 5.0), Vector2(24.0, 20.0))
			canvas.draw_line(pin, pin + Vector2(0, 7), LABEL_INK, 1.0, true)
			var available := full_map or action in ["work", "labor_stickers"]
			canvas.draw_rect(tag, Color("#d4a877") if available else Color("#c7c0ab"))
			canvas.draw_rect(tag, LABEL_INK, false, 1.0)
			canvas.draw_string(font, tag.position + Vector2(0.0, 14.0), jobs[action],
				HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 8, LABEL_INK)
