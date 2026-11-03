extends SceneTree

# Scene-free unit test for scripts/rules/frame_rate_rules.gd.
const FrameRateRules := preload("res://scripts/rules/frame_rate_rules.gd")

var failures := 0


func _eq(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		failures += 1
		push_error("FRAME RATE RULES FAIL %s: got %s want %s" % [label, str(got), str(want)])


func _initialize() -> void:
	var idle := FrameRateRules.INPUT_IDLE_SECONDS
	_eq("just moved", FrameRateRules.foreground_fps(0.0), FrameRateRules.ACTIVE_FPS)
	_eq("just before idle", FrameRateRules.foreground_fps(idle - 0.01), FrameRateRules.ACTIVE_FPS)
	_eq("idle boundary", FrameRateRules.foreground_fps(idle), FrameRateRules.IDLE_FPS)
	_eq("long idle", FrameRateRules.foreground_fps(3600.0), FrameRateRules.IDLE_FPS)
	_eq("idle is lower", FrameRateRules.IDLE_FPS < FrameRateRules.ACTIVE_FPS, true)
	if failures > 0:
		quit(1)
		return
	print("FRAME RATE RULES UNIT PASS")
	quit(0)
