extends RefCounted

# Forest (researching) work kind per bush visit: "gather" picks berries as before, "observe" crouches by the bush,
# peers at the plant and now and then looks up to jot in a small notebook. The zone, slot, reservation, dwell,
# cycles and regrow stay the gathering ones; only the visible motion and the berry yield differ.
# Tests: tests/test_forest_work_rules_unit.gd, tests/test_forest_observe.gd.
const GatheringVarietyRules := preload("res://scripts/rules/gathering_variety_rules.gd")

# Placeholder values, not measured or reviewed (2026-11-04): about 4 in 10 visits observe.
const OBSERVE_CHANCE := 0.4
# One observe loop: peer at the plant for PEER seconds, then look up and write until CYCLE.
const CYCLE := 6.0
const PEER := 4.0


# "gather" or "observe" for this visit. A negative seed always gathers.
static func kind(seed: int) -> String:
	if seed < 0 or posmod(hash([seed, "forest_work"]), 1000) >= int(OBSERVE_CHANCE * 1000.0):
		return "gather"
	return "observe"


# Observing shows only where a gathering gesture may: at a working forest bush on real researching work
# (not moving, controlled, asleep, in a unique action, or after an event, social scene or walk home unbinds the bush).
static func observing(work_kind: String, state: Dictionary) -> bool:
	return work_kind == "observe" and GatheringVarietyRules.allowed(state)


# Pose at clock seconds of observing. side: +1 bush to the right, -1 to the left.
# position/rotation: sprite offset; writing: looking up at the notebook; pen: pencil tip offset on the page.
static func observe_pose(clock: float, side: float) -> Dictionary:
	var t := fposmod(clock, CYCLE)
	if t < PEER:
		var into := sin(clampf(t / 0.4, 0.0, 1.0) * PI * 0.5) * sin(clampf((PEER - t) / 0.4, 0.0, 1.0) * PI * 0.5)
		var nod := sin(t * TAU / 1.6) * 0.5 # small slow nod while looking closely
		return {"position": Vector2(side * 2.0 * into, (3.0 + nod) * into), "rotation": side * 0.06 * into, "writing": false, "pen": Vector2.ZERO}
	var w := t - PEER
	var pen := Vector2(-3.0 + fposmod(w * 2.0, 1.0) * 6.0, -3.0 + floorf(fposmod(w * 2.0, 3.0)) * 3.0 + sin(w * 40.0) * 0.6)
	return {"position": Vector2(0, 1.5 + absf(sin(w * 9.0)) * 0.5), "rotation": 0.0, "writing": true, "pen": pen}
