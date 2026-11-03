extends RefCounted

# HUD auto-hide alpha for control_panel.gd (tick_hud). Decisions: docs/UX_PANEL_AUDIT_2026-11-03.md ⑤ ①②.
# Tests: tests/test_hud_idle_rules_unit.gd.
const HUD_IDLE_SECONDS := 8.0
const FADE_OUT_SECONDS := 0.5
const FADE_IN_SECONDS := 0.15


# Seconds without input (or, for the status line, also since its text changed) -> wanted alpha.
static func target_alpha(seconds_idle: float) -> float:
	return 1.0 if seconds_idle < HUD_IDLE_SECONDS else 0.0


# Moves the current alpha toward target_alpha: fast fade in on input, slower fade out when idle.
static func step_alpha(current: float, seconds_idle: float, delta: float) -> float:
	var target := target_alpha(seconds_idle)
	var duration := FADE_IN_SECONDS if target > current else FADE_OUT_SECONDS
	return move_toward(current, target, delta / duration)
