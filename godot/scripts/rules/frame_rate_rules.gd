extends RefCounted

# Foreground frame cap for village_world.gd (_process); the background cap there wins while unfocused.
# Tests: tests/test_frame_rate_rules_unit.gd.
const INPUT_IDLE_SECONDS := 5.0
const IDLE_FPS := 30
const ACTIVE_FPS := 60


# Seconds since the last mouse/key/touchpad input -> Engine.max_fps for a focused window.
static func foreground_fps(seconds_since_input: float) -> int:
	return ACTIVE_FPS if seconds_since_input < INPUT_IDLE_SECONDS else IDLE_FPS
