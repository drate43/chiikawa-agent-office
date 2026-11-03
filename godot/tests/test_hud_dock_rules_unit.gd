extends SceneTree

# Scene-free unit test for scripts/rules/hud_dock_rules.gd.
const HudDockRules := preload("res://scripts/rules/hud_dock_rules.gd")

var failures := 0


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("HUD DOCK RULES FAIL " + label)


func _initialize() -> void:
	var view := Vector2(900, 600)
	var first: Vector2 = HudDockRules.dock_position(0, view, 220.0)
	_check(is_equal_approx(first.x + HudDockRules.HANDLE_OFFSET.x + 220.0, 900.0 - HudDockRules.DOCK_MARGIN), "bar right edge sits on the margin")
	_check(is_equal_approx(first.y + HudDockRules.HANDLE_OFFSET.y, HudDockRules.DOCK_TOP), "first bar at the dock top")
	var second: Vector2 = HudDockRules.dock_position(1, view, 150.0)
	_check(is_equal_approx(second.y - first.y, HudDockRules.DOCK_ROW), "next slot one row lower")
	_check(is_equal_approx(second.x + 150.0, first.x + 220.0), "bars of different width share the right edge")
	_check(HudDockRules.panel_top(0) == HudDockRules.DOCK_TOP, "nothing docked keeps the old top")
	_check(HudDockRules.panel_top(2) == HudDockRules.DOCK_TOP + 2 * HudDockRules.DOCK_ROW, "panels open below two bars")

	_check(HudDockRules.saved_position(Vector2(40, 50)) == Vector2(40, 50), "saved Vector2 restores")
	_check(HudDockRules.saved_position(null) == null, "missing position")
	_check(HudDockRules.saved_position("40,50") == null, "string is not a position")
	_check(HudDockRules.saved_position(Vector2(INF, 0)) == null, "infinite position rejected")

	var panel := Rect2(0, 0, 280, 178)
	var triggers := [Rect2(0, 0, 280, 30), Rect2(234, 43, 46, 112)]
	_check(not HudDockRules.minimap_expanded(false, Vector2(100, 100), triggers, panel), "folded map area does not open on its own")
	_check(HudDockRules.minimap_expanded(false, Vector2(100, 10), triggers, panel), "bar hover opens")
	_check(HudDockRules.minimap_expanded(false, Vector2(250, 60), triggers, panel), "a trigger rect opens (the minimap now passes only the bar)")
	_check(HudDockRules.minimap_expanded(true, Vector2(100, 100), triggers, panel), "open map stays open on the map")
	_check(not HudDockRules.minimap_expanded(true, Vector2(300, 100), triggers, panel), "leaving the panel folds it")
	if failures > 0:
		quit(1)
		return
	print("HUD DOCK RULES UNIT PASS")
	quit(0)
