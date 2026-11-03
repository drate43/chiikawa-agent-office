extends RefCounted

# Panel dock and minimap hover decisions for control_panel.gd and village_minimap.gd.
# Design: docs/UX_PANEL_AUDIT_2026-11-03.md ④ E·F. Tests: tests/test_hud_dock_rules_unit.gd.
const DOCK_MARGIN := 12.0
const DOCK_TOP := 16.0
const DOCK_ROW := 30.0
# floating_panel_handle.gd draws a bar at target.position + this offset.
const HANDLE_OFFSET := Vector2(5.0, 3.0)


# Target position that puts the folded bar of dock slot `slot` against the top-right corner, one row per slot.
static func dock_position(slot: int, viewport_size: Vector2, bar_width: float) -> Vector2:
	return Vector2(viewport_size.x - DOCK_MARGIN - bar_width, DOCK_TOP + slot * DOCK_ROW) - HANDLE_OFFSET


# Top edge for right-side panels so they open below the docked bars.
static func panel_top(docked_count: int) -> float:
	return DOCK_TOP + docked_count * DOCK_ROW


# Saved ConfigFile value -> Vector2, or null when it is missing or not a usable position.
static func saved_position(value: Variant) -> Variant:
	if value is Vector2 and value.is_finite():
		return value
	return null


# Folded minimap opens while the mouse is on a visible part (trigger) and stays open while it is on the panel.
static func minimap_expanded(expanded: bool, mouse: Vector2, triggers: Array, panel: Rect2) -> bool:
	if expanded and panel.has_point(mouse):
		return true
	for rect in triggers:
		if rect.has_point(mouse):
			return true
	return false
