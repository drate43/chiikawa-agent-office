extends RefCounted

# The caller starts/releases the brief reciprocal reaction; these rules never
# create a pair activity, reward, reservation, or encounter-history entry.
const ResidentRules := preload("res://scripts/rules/idle_resident_rules.gd")
const WALK_OBSERVATION_SECONDS := 0.6
const NEARBY_RADIUS := 96.0
const PAUSE_ROLL_END := 0.2
const NEARBY_ROLL_END := 0.45
const ENCOUNTER_SECONDS := 2.0
const ENCOUNTER_COOLDOWN_SECONDS := 45.0


# Evaluate interruptions before spending the frame on a local movement decision.
enum Interrupt { NONE, REACT, WAIT_FOR_SESSION, EXIT }


static func interruption(released: bool, assigned: bool, session_ready: bool, urgent: bool) -> Interrupt:
	if released:
		return Interrupt.REACT
	if assigned and not session_ready:
		return Interrupt.WAIT_FOR_SESSION
	if assigned or urgent:
		return Interrupt.EXIT
	return Interrupt.NONE


static func choose(state: Dictionary, nearby: Array[Dictionary], facts: Dictionary, roll: float) -> Dictionary:
	if facts.get("ai_requested") == true:
		return {"choice": "exit_ai"}
	var urgent: Variant = facts.get("urgent_action")
	if urgent is String and not urgent.strip_edges().is_empty():
		return {"choice": "exit_need", "action": urgent}
	# The caller owns reachable destinations and need calculations. Without an
	# available exploration area, remain still rather than inventing a route.
	if facts.get("can_explore") != true or not is_finite(roll):
		return {"choice": "pause"}
	var origin: Variant = state.get("position")
	if not origin is Vector2 or not origin.is_finite():
		return {"choice": "pause"}
	var bounded := clampf(roll, 0.0, 1.0)
	if bounded < PAUSE_ROLL_END:
		return {"choice": "pause"}
	if bounded >= NEARBY_ROLL_END:
		return {"choice": "explore"}
	return choose_companion(state, nearby, facts.get("now"))


static func choose_companion(state: Dictionary, nearby: Array[Dictionary], now: Variant) -> Dictionary:
	var origin: Vector2 = state.position
	var target := {}
	var best_cost := INF
	for observed: Dictionary in nearby:
		var id: Variant = observed.get("id")
		var position: Variant = observed.get("position")
		if not id is String or id.strip_edges().is_empty() or id == state.get("id") \
				or not position is Vector2 or not position.is_finite() \
				or observed.get("visible") != true or observed.get("available") != true \
				or observed.get("ai_busy") != false:
			continue
		var distance: float = origin.distance_to(position)
		if distance > NEARBY_RADIUS:
			continue
		if _recent_encounter(state, id, now):
			continue
		# Any other valid nearby resident outranks the previous companion. With
		# only that companion present, the bounded reaction interval still applies.
		var cost := distance + (NEARBY_RADIUS * 2.0 if id == state.get("last_companion") else 0.0)
		if ResidentRules.share_activity(state.get("id", ""), id, "greet"):
			cost -= 24.0
		if cost < best_cost:
			best_cost = cost
			target = {"choice": "nearby_resident", "target_id": id, "target_position": position}
	return target if not target.is_empty() else {"choice": "explore"}


# Pass fresh observations of both participants every tick. ai_busy includes a
# pending actual AI request, even before that actor reaches its work station.
static func encounter_can_continue(first: Dictionary, second: Dictionary) -> bool:
	for observed in [first, second]:
		var id: Variant = observed.get("id")
		var position: Variant = observed.get("position")
		if not id is String or id.strip_edges().is_empty() \
				or not position is Vector2 or not position.is_finite() \
				or observed.get("visible") != true or observed.get("available") != true \
				or observed.get("ai_busy") != false:
			return false
	return first.id != second.id and first.position.distance_to(second.position) <= NEARBY_RADIUS


# Both actors record this timestamp only after the reciprocal start succeeds.
# Unknown/backward game time cannot silently clear an existing repeat limit.
static func _recent_encounter(state: Dictionary, target_id: String, now: Variant) -> bool:
	var times: Dictionary = state.get("encounter_times", {})
	if not times.has(target_id):
		return false
	var previous: Variant = times[target_id]
	if not (now is float or now is int) or not is_finite(float(now)) \
			or not (previous is float or previous is int) or not is_finite(float(previous)):
		return true
	return float(now) - float(previous) < ENCOUNTER_COOLDOWN_SECONDS
