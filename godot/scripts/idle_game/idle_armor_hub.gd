extends RefCounted

# The village layout and signs are game design. The stall art is unapproved local candidate art.
const VisualScale := preload("res://scripts/idle_game/idle_world_visual_scale.gd")
const FacilityExteriors := preload("res://scripts/idle_game/idle_facility_exteriors.gd")
const BOARD := preload("res://assets/candidates/v2_object_models/job_board.png")
const TAG := preload("res://assets/candidates/v2_object_models/job_tag.png")
const MUTED_TAG := preload("res://assets/candidates/v2_object_models/job_tag_muted.png")
const BOOTHS := {
	"labor": FacilityExteriors.FACADES.labor[0],
	"pochette": FacilityExteriors.FACADES.pochette[0],
	"ramen": FacilityExteriors.FACADES.ramen[0],
}
const EventStaff := preload("res://scripts/idle_game/idle_event_staff.gd")
const VenueStaff := preload("res://scripts/idle_game/idle_venue_staff.gd")
const ACTIVITIES := {"labor": "work", "pochette": "pochette_visit", "ramen": "eat"}
const LABEL_INK := Color("#4f372d")
# Ground-level fixtures inside the open-front canopy.
const POCHETTE_FLOOR_UV := Rect2(0.035, 0.79, 0.93, 0.202)
# The middle of the painted wooden top sits at row 17 of the 65px source.
const NOODLE_TABLETOP_UV_Y := 17.0 / 65.0

var labels := {"labor": "풀 제출", "pochette": "포셰트 잠옷 노점", "ramen": "로우"}
var anchors: Dictionary = {}
var _booth_rects: Dictionary = {}
var _label_rects: Dictionary = {}
var hidden_signs: Array[String] = []
var _pochette_floor := Rect2()
var _noodle_table: Texture2D
var tabletop_center := Vector2.ZERO
var _noodle_table_rect := Rect2()
var _ramen_counter: Vector2
var _job_board := Rect2()
var _ramen_window_asset: String = VenueStaff.ASSETS.ramen.idle
var _ramen_window: Texture2D = VenueStaff.pose_texture(_ramen_window_asset)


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
				_job_board = Rect2(Vector2(board[0], board[1]) - Vector2(52, 51), Vector2(104, 51))
				_booth_rects[venue] = FacilityExteriors.visual_rect(venue, staff + Vector2(0, -3))
				_label_rects[venue] = Rect2(staff + Vector2(-40, -115), Vector2(80, 20))
				bounds = Rect2(staff + Vector2(-62, -119), Vector2(137, 121))
			"pochette":
				staff = center + Vector2(-103, 74)
				var display := FacilityExteriors.visual_rect(venue, center + Vector2(0, 44))
				_booth_rects[venue] = display
				_label_rects[venue] = Rect2(center + Vector2(-80, -129), Vector2(160, 21))
				_pochette_floor = Rect2(display.position + display.size * POCHETTE_FLOOR_UV.position,
					display.size * POCHETTE_FLOOR_UV.size)
				# The visible staff can also be clicked; only the stand’s base blocks movement.
				var staff_top := staff + Vector2(-31, EventStaff.FOOT_OFFSET_Y - EventStaff.BODY_HEIGHT)
				bounds = display.merge(Rect2(staff_top, Vector2(62, EventStaff.BODY_HEIGHT)))
			"ramen":
				# The shopkeeper stands between the table and the facade, east of the meeting spot.
				_ramen_counter = center
				staff = center + Vector2(1, -66)
				_booth_rects[venue] = FacilityExteriors.visual_rect(venue, center + Vector2(0, -86))
				_label_rects[venue] = Rect2(center + Vector2(-67, -202), Vector2(134, 22))
				bounds = Rect2(center + Vector2(-101, -215), Vector2(202, 258))
		anchors[venue] = {"entrance": goals[0], "staff": staff, "goals": goals, "bounds": bounds}

	if _noodle_table != null:
		var meal: Dictionary = activities.shared_meal
		var seat_id := int(meal.approaches[0])
		var seat := path_graph.get_point_position(seat_id)
		tabletop_center = Vector2(float(meal.goal[0]), seat.y - VisualScale.TABLETOP_RISE)
		_noodle_table_rect = VisualScale.tabletop_destination(Vector2(144, 65),
			tabletop_center, NOODLE_TABLETOP_UV_Y)


func board_with_posts() -> Rect2:
	return _job_board.grow_side(SIDE_BOTTOM, 18.0)


func blocking_rects() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if _pochette_floor.has_area():
		result.append(_pochette_floor)
	if _booth_rects.has("ramen"):
		result.append(_booth_rects.ramen.grow(-1.0))
	if _booth_rects.has("labor"):
		var desk: Rect2 = _booth_rects.labor
		# A forager standing on the rear edge would appear on the roof.
		result.append(desk.grow_side(SIDE_LEFT, -3.0).grow_side(SIDE_RIGHT, -3.0))
	if _job_board.has_area():
		result.append(board_with_posts())
	return result


func protect_signs(hud: Array[Rect2], obstacles: Array[Rect2]) -> bool:
	var covered: Array[String] = []
	for venue: String in anchors:
		var plate: Rect2 = _label_rects[venue]
		if hud.any(func(rect: Rect2) -> bool: return rect.intersects(plate)):
			covered.append(venue)
		else:
			obstacles.append(plate.grow(4.0))
		obstacles.append(_booth_rects[venue])
	obstacles.append(board_with_posts())
	if hidden_signs == covered:
		return false
	hidden_signs = covered
	return true


func booth_rect(venue: String) -> Rect2:
	return _booth_rects[venue]


func facility_label_rect(venue: String) -> Rect2:
	return _label_rects.get(venue, Rect2())


func reaction_rect(staff_id: String) -> Rect2:
	if not anchors.has(staff_id):
		return Rect2()
	if staff_id == "ramen":
		var sign: Rect2 = _label_rects.ramen
		# The gap beyond the facade sits below the work feet and above the rest mat.
		return Rect2(sign.position + Vector2(sign.size.x + 41, -10), Vector2(230, 24))
	if staff_id == "pochette":
		var stall: Rect2 = _booth_rects.pochette
		return Rect2(Vector2(stall.get_center().x - 115, stall.position.y - 36), Vector2(230, 28))
	# The sticker workbench to the left renders in front of the counter.
	var desk: Rect2 = _booth_rects.labor
	return Rect2(desk.position + Vector2(14, -42), Vector2(230, 28))


func hit_test(point: Vector2) -> String:
	if board_with_posts().has_point(point):
		return "labor"
	if anchors.has("ramen") and (_noodle_table_rect.has_point(point) or point.distance_to(_ramen_counter) <= 12.0):
		return "ramen"
	for venue: String in anchors:
		if venue not in hidden_signs and _label_rects[venue].has_point(point):
			return venue
		# The space between the facade, shopkeeper and entrance is a public path.
		var anchor: Dictionary = anchors[venue]
		if _booth_rects[venue].has_point(point) or point.distance_to(anchor.entrance) <= 18.0:
			return venue
		var staff_top: Vector2 = anchor.staff + Vector2(-31, EventStaff.FOOT_OFFSET_Y - EventStaff.BODY_HEIGHT)
		if Rect2(staff_top, Vector2(62, EventStaff.BODY_HEIGHT + 1.0)).has_point(point):
			return venue
	return ""


func update_ramen_window(asset: String, outdoor: bool) -> bool:
	var next_asset := "" if outdoor else asset
	if next_asset == _ramen_window_asset or (not outdoor and not VenueStaff.ASSETS.ramen.values().has(asset)):
		return false
	_ramen_window_asset = next_asset
	_ramen_window = null if outdoor else VenueStaff.pose_texture(asset)
	return true


func draw_facilities(canvas: CanvasItem) -> void:
	for venue: String in anchors:
		var display: Rect2 = _booth_rects[venue]
		preload("res://scripts/idle_game/idle_open_ground.gd").draw_shadow(canvas,
			Vector2(display.get_center().x, display.end.y-5), display.size.x*.47)
		canvas.draw_texture_rect(BOOTHS[venue], display, false)
		if venue == "ramen" and _ramen_window != null:
			# Match the open sliding doors without occupying a visitor's approach point.
			canvas.draw_texture_rect(_ramen_window, Rect2(display.position + Vector2(38, 46), Vector2(78, 78)), false)
		if venue in hidden_signs:
			continue
		var plate: Rect2 = _label_rects[venue]
		var sign := StyleBoxFlat.new()
		sign.bg_color = Color("#fff5db")
		sign.border_color = Color("#976f52")
		sign.set_border_width_all(1)
		sign.set_corner_radius_all(7)
		if venue != "ramen":
			canvas.draw_style_box(sign, plate)
		var font := ThemeDB.fallback_font
		var font_size := 20 if venue == "ramen" else 17
		var baseline := plate.position.y + (plate.size.y - font.get_height(font_size)) / 2.0 + font.get_ascent(font_size)
		canvas.draw_string(font, Vector2(plate.position.x, baseline), labels[venue],
			HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, font_size, LABEL_INK)


func draw_noodle_table(canvas: CanvasItem) -> void:
	if _noodle_table != null:
		canvas.draw_texture_rect(_noodle_table, _noodle_table_rect, false)


func draw_job_tickets(canvas: CanvasItem, picked: Array, full_map: bool) -> void:
	var board := _job_board
	canvas.draw_texture_rect(BOARD, board_with_posts(), false)
	var font := ThemeDB.fallback_font
	canvas.draw_string(font, board.position + Vector2(0.0, 14.0), "일감 표",
		HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 12, LABEL_INK)
	var jobs := {"work": "풀", "labor_collect": "채집", "labor_stickers": "스티커", "labor_scout": "토벌"}
	for index in jobs.size():
		var action: String = jobs.keys()[index]
		var pin := board.position + Vector2((index + 0.5) * board.size.x / jobs.size(), 20.0)
		if not picked.has(action):
			var tag := Rect2(pin + Vector2(-12.0, 5.0), Vector2(24.0, 20.0))
			canvas.draw_line(pin, pin + Vector2(0, 7), LABEL_INK, 1.0, true)
			var available := full_map or action in ["work", "labor_stickers"]
			canvas.draw_texture_rect(TAG if available else MUTED_TAG, tag, false)
			canvas.draw_string(font, tag.position + Vector2(0.0, 14.0), jobs[action],
				HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 8, LABEL_INK)
