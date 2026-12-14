extends RefCounted

# V1 definitions remain the source for duration, cooldown, place, cast and art.
# This new scene stages them in place: it never sends an actor off the path.
const EVENT_IDS := ["C", "V22", "V23", "G01", "G02", "G03"]


static func catalog(source: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in EVENT_IDS:
		for definition in source.get("events", []):
			if definition.get("id", "") == id:
				var selected := {}
				for field in ["id", "title", "actor", "witnesses", "zones", "duration_seconds",
						"cooldown_seconds", "min_distance", "max_distance", "phase", "visuals",
						"source", "canon_scope", "staging", "asset_status", "reaction_mark", "guest", "motion", "action_line", "reply"]:
					if definition.has(field):
						selected[field] = definition[field]
				result.append(selected.duplicate(true))
				break
	return result


# available must mean a safe, unreserved living boundary, never an AI lease,
# paired activity, dining seat, moving path or object interaction in progress.
static func participants(definition: Dictionary, residents: Array, phase: String) -> Array[String]:
	var ids: Array[String] = []
	if definition.has("phase") and definition.phase != phase:
		return ids
	var required: Array = [definition.actor]
	required.append_array(definition.get("witnesses", []))
	var selected: Array[Dictionary] = []
	for id in required:
		var found := false
		for resident in residents:
			if resident.get("id") != id:
				continue
			if not resident.get("visible", false) or not resident.get("available", false) \
					or resident.get("ai_busy", false) \
					or not resident.get("stationary", false) or not resident.get("position") is Vector2 \
					or not definition.get("zones", []).has(resident.get("zone", "")):
				return []
			if definition.has("guest") and not resident.get("guest_visible", false):
				return []
			if not resident.position.is_finite():
				return []
			selected.append(resident)
			ids.append(String(id))
			found = true
			break
		if not found:
			return []
	if selected.size() == 2:
		var distance: float = selected[0].position.distance_to(selected[1].position)
		if distance < float(definition.get("min_distance", 0)) \
				or distance > float(definition.get("max_distance", INF)):
			return []
	return ids


static func choose(definitions: Array[Dictionary], residents: Array, phase: String,
		now: float, cooldowns: Dictionary, previous_id: String = "") -> Dictionary:
	var eligible: Array[Dictionary] = []
	for definition in definitions:
		if definition.has("guest") and previous_id == definition.id:
			continue
		if now < float(cooldowns.get(definition.id, 0.0)):
			continue
		var cast := participants(definition, residents, phase)
		if cast.is_empty():
			continue
		eligible.append({"definition": definition.duplicate(true), "resident_ids": cast})
	for candidate in eligible:
		if candidate.definition.id != previous_id:
			return candidate
	return eligible[0] if not eligible.is_empty() else {}
