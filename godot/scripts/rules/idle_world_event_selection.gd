extends RefCounted

# Orders candidates without weakening their authored conditions or cooldowns.
# Only completed, observed diary entries contribute to recent cast balance.
const HISTORY_LIMIT := 24


static func _recent_entries(entries: Array) -> Array:
	var ambient: Array = entries.filter(func(entry: Variant) -> bool:
		return entry is Dictionary and String(entry.get("action", "")).begins_with("ambient_") \
			and entry.get("status", "completed") == "completed" and entry.get("observed", true) \
			and entry.get("source", "virtual_life") == "virtual_life")
	return ambient.slice(maxi(0, ambient.size() - HISTORY_LIMIT))


static func cast_counts(entries: Array) -> Dictionary:
	var counts := {}
	for entry in _recent_entries(entries):
		for id in entry.get("resident_ids", []):
			counts[id] = int(counts.get(id, 0)) + 1
	return counts


static func ordered_plans(definitions: Array, plans_by_id: Dictionary, entries: Array, attempt: int) -> Array:
	return ordered(definitions, entries, attempt, plans_by_id)


static func ordered(definitions: Array, entries: Array, attempt: int, plans_by_id: Variant = null) -> Array:
	var recent := _recent_entries(entries)
	var event_counts := {}
	var counts := cast_counts(entries)
	var last_id := ""
	for entry in recent:
		last_id = String(entry.action).trim_prefix("ambient_")
		event_counts[last_id] = int(event_counts.get(last_id, 0)) + 1
	var result := definitions.duplicate()
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var left_ids: Variant = null
		var right_ids: Variant = null
		if plans_by_id is Dictionary:
			var left_plan: Dictionary = plans_by_id.get(a.id, {})
			var right_plan: Dictionary = plans_by_id.get(b.id, {})
			var left_eligible: bool = left_plan.get("status") == "eligible"
			var right_eligible: bool = right_plan.get("status") == "eligible"
			if left_eligible != right_eligible:
				return left_eligible
			if not left_eligible:
				return String(a.id) < String(b.id)
			left_ids = left_plan.get("resident_ids", [])
			right_ids = right_plan.get("resident_ids", [])
		var left := _score(a, event_counts, counts, last_id, attempt, left_ids)
		var right := _score(b, event_counts, counts, last_id, attempt, right_ids)
		return left < right if not is_equal_approx(left, right) else String(a.id) < String(b.id))
	return result


static func _score(definition: Dictionary, event_counts: Dictionary, cast_counts: Dictionary,
		last_id: String, attempt: int, actual_ids: Variant = null) -> float:
	var ids: Array = definition.actor.duplicate() if definition.actor is Array else [definition.actor]
	for id in definition.get("witnesses", []):
		if not ids.has(id):
			ids.append(id)
	if actual_ids is Array:
		ids = actual_ids
	var cast_pressure := 0.0
	var unobserved_roles := 0
	for id in ids:
		var appearances := int(cast_counts.get(id, 0))
		cast_pressure += float(appearances)
		if appearances == 0:
			unobserved_roles += 1
	cast_pressure /= maxf(1.0, float(ids.size()))
	var weight := maxf(0.01, float(definition.get("weight", 1.0)))
	var hashed: int = absi(("%s:%d" % [definition.id, attempt]).hash()) % 10000
	var random_priority := -log((float(hashed) + 1.0) / 10001.0) / weight
	var fresh_cast_bonus := 2.0 * float(unobserved_roles) / maxf(1.0, float(ids.size())) if not cast_counts.is_empty() else 0.0
	# A personal pause may be the only eligible moment before a shower or a time of day ends.
	var brief_window: bool = definition.get("require_stationary", false) and not definition.has("creature") \
		and (definition.has("phase") or definition.get("weather") == "rain")
	var opportunity := 2.0 if brief_window and not event_counts.has(definition.id) else 0.0
	return float(event_counts.get(definition.id, 0)) * 2.0 + cast_pressure * 0.8 - fresh_cast_bonus - opportunity \
		+ (3.0 if definition.id == last_id else 0.0) + random_priority
