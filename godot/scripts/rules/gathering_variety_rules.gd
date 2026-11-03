extends RefCounted

# Forest gathering only: at most one small visible gesture per bush visit (look around, admire a berry with a hop,
# lift the basket, glance at a fellow gatherer). Pose only: the work's timing, slot, arrival and completion never
# read these. Tests: tests/test_gathering_variety_rules_unit.gd.

# Placeholder values, not measured or reviewed (2026-11-03): a visit lasts about 8-12 s, so a 0.3 chance keeps
# a gesture to under a third of visits and each gesture to 1.5 s or less of the visit.
const CHANCE := 0.3
# Cumulative weights out of 100; basket stays rare. A glance with nobody else in the forest becomes a look.
const KINDS := [["look", 40], ["admire", 75], ["glance", 90], ["basket", 100]]
const SECONDS := {"look": [0.8, 1.5], "admire": [0.8, 1.2], "glance": [0.8, 1.2], "basket": [0.9, 1.3]}
# Seconds of stationary work before the gesture. Basket waits for the end of the bush's work: the controller's
# MINIMUM_DWELL_SECONDS (6 s) is the earliest a visit may end; a visit that ends sooner just shows no gesture.
const START := {"look": [1.5, 4.5], "admire": [1.5, 4.5], "glance": [1.5, 4.5], "basket": [6.0, 6.5]}


# {"kind", "start", "seconds"} for this visit, or {} for none. A negative seed gives none.
static func plan(seed: int) -> Dictionary:
	if seed < 0 or posmod(hash([seed, "gesture"]), 1000) >= int(CHANCE * 1000.0):
		return {}
	var roll := posmod(hash([seed, "kind"]), 100)
	var kind := ""
	for entry in KINDS:
		if roll < int(entry[1]):
			kind = entry[0]
			break
	return {"kind": kind, "start": _between(START[kind], seed, "start"), "seconds": _between(SECONDS[kind], seed, "long")}


static func _between(range_pair: Array, seed: int, salt: String) -> float:
	return lerpf(float(range_pair[0]), float(range_pair[1]), float(posmod(hash([seed, salt]), 101)) / 100.0)


# Gestures only play while the actor stands at a working forest bush on real researching work: never while moving,
# under manual control, asleep, in a unique action, or after an event, social scene or walk home unbinds the bush.
static func allowed(state: Dictionary) -> bool:
	return state.get("task_state") == "researching" and state.get("action_type") == "gathering" and bool(state.get("working", false)) \
		and not bool(state.get("moving", true)) and not bool(state.get("controlled", false)) and not bool(state.get("sleeping", false)) \
		and String(state.get("unique_action", "")) == ""


# The gesture playing at clock seconds of stationary work, as {"kind", "t"} (t: 0-1 through it), or {}.
static func playing(visit_plan: Dictionary, clock: float, has_partner: bool) -> Dictionary:
	if visit_plan.is_empty() or clock < visit_plan.start or clock >= visit_plan.start + visit_plan.seconds:
		return {}
	var kind: String = visit_plan.kind
	if kind == "glance" and not has_partner:
		kind = "look"
	return {"kind": kind, "t": (clock - visit_plan.start) / visit_plan.seconds}


# Sprite offset for a gesture at t (0-1): look raises the head, admire stares then hops once, basket bobs twice.
# lift: how far the drawn basket rises (basket only).
static func pose(kind: String, t: float) -> Dictionary:
	var pulse := sin(clampf(t, 0.0, 1.0) * PI)
	match kind:
		"look":
			return {"position": Vector2(0, -1.5 * pulse), "rotation": 0.0, "lift": 0.0}
		"admire":
			var hop := sin(clampf((t - 0.45) / 0.55, 0.0, 1.0) * PI)
			return {"position": Vector2(0, -6.0 * hop), "rotation": 0.0, "lift": 0.0}
		"basket":
			return {"position": Vector2(0, -2.0 * absf(sin(t * TAU))), "rotation": 0.0, "lift": 8.0 * pulse}
	return {"position": Vector2.ZERO, "rotation": 0.0, "lift": 0.0}
