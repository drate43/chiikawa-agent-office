extends RefCounted

# Rest spots only (agent_activity idle, no meal): at most one small visible gesture per rest visit (yawn and
# stretch, a snack bite, a look at the sky, a ♪ hum with a fellow rester). Pose and marker only: the rest's
# reservation, arrival, sleep timer, release and long-rest nap never read these. Tests: tests/test_rest_variety_rules_unit.gd.

# Placeholder values, not measured or reviewed (2026-11-04). The controller puts a rester to sleep in place after
# BehaviorController.REST_SLEEP_SECONDS (10 s) of quiet rest, so a gesture must start and end inside that awake
# window; half the visits stay plain breathing so the place still reads as rest.
const CHANCE := 0.5
# Cumulative weights out of 100. Hum with nobody else resting in the zone becomes a sky look; a snack for a
# character without an eating clip becomes a yawn.
const KINDS := [["yawn", 35], ["sky", 65], ["snack", 85], ["hum", 100]]
const SECONDS := {"yawn": [1.2, 2.0], "sky": [1.0, 2.0], "snack": [1.5, 2.0], "hum": [1.5, 2.0]}
# Seconds of quiet rest before the gesture; start + seconds stays under 8.5 s, before the 10 s sleep.
const START := [1.5, 6.5]


# {"kind", "start", "seconds"} for this visit, or {} for none. A negative seed gives none.
static func plan(seed: int) -> Dictionary:
	if seed < 0 or posmod(hash([seed, "rest"]), 1000) >= int(CHANCE * 1000.0):
		return {}
	var roll := posmod(hash([seed, "kind"]), 100)
	var kind := ""
	for entry in KINDS:
		if roll < int(entry[1]):
			kind = entry[0]
			break
	return {"kind": kind, "start": _between(START, seed, "start"), "seconds": _between(SECONDS[kind], seed, "long")}


static func _between(range_pair: Array, seed: int, salt: String) -> float:
	return lerpf(float(range_pair[0]), float(range_pair[1]), float(posmod(hash([seed, salt]), 101)) / 100.0)


# Only while the actor sits still at its working RestSpot on real idle rest: never when real activity arrives,
# while eating, moving, asleep, under manual control, in a unique action or reaction, or held by a game scene
# (event, social, greeting, guest, riverside).
static func allowed(state: Dictionary) -> bool:
	return state.get("activity") == "idle" and state.get("task_state") == "idle" and state.get("action_type") == "resting" \
		and state.get("point_kind") == "RestSpot" and bool(state.get("working", false)) and not bool(state.get("food_visible", true)) \
		and not bool(state.get("moving", true)) and not bool(state.get("controlled", false)) and not bool(state.get("sleeping", false)) \
		and String(state.get("unique_action", "")) == "" and not bool(state.get("reacting", false)) and not bool(state.get("staged", false))


# The gesture playing at clock seconds of quiet rest, as {"kind", "t"} (t: 0-1 through it), or {}.
static func playing(visit_plan: Dictionary, clock: float, has_partner: bool, can_eat: bool) -> Dictionary:
	if visit_plan.is_empty() or clock < visit_plan.start or clock >= visit_plan.start + visit_plan.seconds:
		return {}
	var kind: String = visit_plan.kind
	if kind == "hum" and not has_partner:
		kind = "sky"
	elif kind == "snack" and not can_eat:
		kind = "yawn"
	return {"kind": kind, "t": (clock - visit_plan.start) / visit_plan.seconds}


# Marker over the head at t: the hummer sings in the first half, the partner answers in the second half.
static func mark(kind: String, t: float) -> String:
	if kind in ["yawn", "sky"]:
		return kind
	if kind == "hum":
		return "note" if t < 0.5 else ""
	if kind == "hum_reply":
		return "note" if t >= 0.5 else ""
	return ""


# Sprite offset and stretch at t (0-1): yawn stretches up, sky lifts the head and sways once, others stay put.
static func pose(kind: String, t: float) -> Dictionary:
	var pulse := sin(clampf(t, 0.0, 1.0) * PI)
	match kind:
		"yawn":
			return {"position": Vector2(0, -4.0 * pulse), "rotation": 0.0, "stretch": Vector2(1.0 - 0.07 * pulse, 1.0 + 0.14 * pulse)}
		"sky":
			return {"position": Vector2(0, -3.0 * pulse), "rotation": 0.09 * sin(clampf(t, 0.0, 1.0) * TAU) * pulse, "stretch": Vector2.ONE}
	return {"position": Vector2.ZERO, "rotation": 0.0, "stretch": Vector2.ONE}
