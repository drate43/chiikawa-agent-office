extends SceneTree

# Scene-free unit test for scripts/rules/hud_idle_rules.gd.
const HudIdleRules := preload("res://scripts/rules/hud_idle_rules.gd")

var failures := 0


func _eq(label: String, got: Variant, want: Variant) -> void:
	if not is_equal_approx(float(got), float(want)):
		failures += 1
		push_error("HUD IDLE RULES FAIL %s: got %s want %s" % [label, str(got), str(want)])


func _initialize() -> void:
	var idle := HudIdleRules.HUD_IDLE_SECONDS
	_eq("idle is 8 seconds", idle, 8.0)
	_eq("just moved", HudIdleRules.target_alpha(0.0), 1.0)
	_eq("just before idle", HudIdleRules.target_alpha(idle - 0.01), 1.0)
	_eq("idle boundary hides fully", HudIdleRules.target_alpha(idle), 0.0)
	_eq("visible stays visible", HudIdleRules.step_alpha(1.0, 1.0, 0.1), 1.0)
	_eq("fade out is partial after 0.1s", HudIdleRules.step_alpha(1.0, idle, 0.1), 1.0 - 0.1 / HudIdleRules.FADE_OUT_SECONDS)
	_eq("fade out ends at 0", HudIdleRules.step_alpha(1.0, idle, HudIdleRules.FADE_OUT_SECONDS), 0.0)
	_eq("hidden stays hidden", HudIdleRules.step_alpha(0.0, 3600.0, 0.1), 0.0)
	_eq("input brings it back within fade in", HudIdleRules.step_alpha(0.0, 0.0, HudIdleRules.FADE_IN_SECONDS), 1.0)
	_eq("fade in is faster than fade out", float(HudIdleRules.FADE_IN_SECONDS < HudIdleRules.FADE_OUT_SECONDS), 1.0)
	# Many small frames must not overshoot.
	var alpha := 1.0
	for _frame in range(60):
		alpha = HudIdleRules.step_alpha(alpha, idle + 1.0, 1.0 / 60.0)
	_eq("one second of frames reaches 0", alpha, 0.0)
	if failures > 0:
		quit(1)
		return
	print("HUD IDLE RULES UNIT PASS")
	quit(0)
