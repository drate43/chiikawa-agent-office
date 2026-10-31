extends RefCounted

# No registry writes: unknown / response-waiting never establish leisure.
static func eligible(state: Dictionary) -> bool:
	if not state.visible or state.hidden or state.controlled or state.busy or not state.assignment_matches:
		return false
	if state.activity != "idle" or not state.pending_activity.is_empty():
		return false
	if state.requires_action or state.last_event == "session_end":
		return false
	if not state.assigned:
		return state.lifecycle not in ["completed", "failed", "interrupted", "disconnected"]
	if state.connection != "connected" or state.observed_activity != "idle":
		return false
	# Claude log adapter observes end_turn and emits session_idle with heuristic confidence.
	# Its Stop hook emits turn_completed instead; never treat that or an input wait as idle.
	if state.provider == "claude":
		return state.live_slot >= 0 and state.last_event == "session_idle" and state.lifecycle == "waiting" and state.connected
	if state.provider == "codex":
		return state.confirmed_codex_idle
	return state.provider == "orca" and state.lifecycle == "running"


static func morning(phase: float) -> bool:
	return phase >= 0.0 and phase < 0.18


static func segment_distance(point: Vector2, start: Vector2, end: Vector2) -> float:
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, start, end))
