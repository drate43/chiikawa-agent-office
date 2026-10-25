extends RefCounted

# Pure character assignment decisions. Caller: agent_slots.gd (slot choice, name labels) and
# cast_director.gd (initial labels). Rule source: docs/CHARACTER_ASSIGNMENT.md; preference table:
# data/character_role_preferences.json. Tests: tests/test_rules_unit.gd.


# Ordered character ids preferred for a sub-agent type; [] when unknown or empty.
static func preferred_characters(agent_type: String, table: Dictionary) -> Array:
	var role := agent_type.to_lower()
	if role.is_empty():
		return []
	for category in table:
		for keyword in table[category].get("keywords", []):
			if role.contains(String(keyword)):
				return table[category].get("characters", [])
	return []


# cast_ids[i] is slot i's character id; available[i] is true when it is free and has walk art.
# Preferred characters first (ids not in the cast are skipped), then cast order. -1 when full.
static func pick_index(cast_ids: Array, available: Array, preferred: Array = []) -> int:
	for character_id in preferred:
		var index := cast_ids.find(character_id)
		if index >= 0 and available[index]:
			return index
	return available.find(true)


# A main arriving to a full cast takes a sub's character. holders[i] is "main", "sub",
# "sub_preferred" (a sub on its preferred character) or "". Non-preferred subs yield first,
# from the back of the cast order; mains never yield. -1 when only mains hold the cast.
static func yield_index(holders: Array) -> int:
	for kind in ["sub", "sub_preferred"]:
		var index := holders.rfind(kind)
		if index >= 0:
			return index
	return -1


# Name label: free villagers say so; assigned characters show project and task title when known.
static func label(display_name: String, record: Dictionary) -> String:
	if String(record.get("provider", "mock")) == "mock":
		return "%s · 자유 주민" % display_name
	var parts := PackedStringArray([display_name])
	var progress = record.get("taskProgress", {})
	for field in ["projectName", "taskTitle"]:
		var value = record.get(field)
		if typeof(value) != TYPE_STRING or String(value).is_empty():
			value = progress.get(field) if progress is Dictionary else null
		if typeof(value) == TYPE_STRING and not String(value).is_empty():
			parts.append(String(value))
	return " · ".join(parts)
