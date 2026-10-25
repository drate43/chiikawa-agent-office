extends RefCounted

# Pure group-camera geometry for camera_director.gd (update_group_camera). Tests: tests/test_rules_unit.gd.
const MIN_ZOOM := 0.8
const FIT_ZOOM := 0.8


# Feet positions -> bounds that include the sprite above the feet and a margin on every side.
static func group_bounds(points: Array) -> Rect2:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	bounds.position -= Vector2(64, 120)
	bounds.size += Vector2(128, 160)
	return bounds


# Zoom/position that frames bounds inside screen. A pair keeps room for social emphasis.
static func group_target(bounds: Rect2, screen: Rect2, viewport_size: Vector2, count: int, social_active: bool) -> Dictionary:
	var fit_zoom := minf(screen.size.x / bounds.size.x, screen.size.y / bounds.size.y)
	var max_zoom := 1.4 if count == 2 and not social_active else 1.55
	var zoom := Vector2.ONE * clampf(fit_zoom, MIN_ZOOM, max_zoom)
	return {"fits": fit_zoom >= FIT_ZOOM, "zoom": zoom,
		"position": bounds.get_center() - (screen.get_center() - viewport_size * 0.5) / zoom}
