extends RefCounted

const CATALOG := preload("res://data/idle_game/pair_encounters.json")
const ResidentRules := preload("res://scripts/rules/idle_resident_rules.gd")
const Roster := preload("res://scripts/idle_game/idle_roster.gd")

var _pairs := {}
var _counts := {}


func _init() -> void:
	for definition: Dictionary in CATALOG.data.pairs:
		var ids: Array = definition.ids
		var key := _key(ids[0], ids[1])
		assert(ids[0] != ids[1] and not _pairs.has(key))
		_pairs[key] = definition


static func _key(first: String, second: String) -> String:
	return first + "+" + second if first < second else second + "+" + first


func pair(first: String, second: String) -> Dictionary:
	return _pairs.get(_key(first, second), {})


func can_invite(first: String, second: String, action: String) -> bool:
	if action == "friend":
		return _pairs.has(_key(first, second)) and ResidentRules.share_activity(first, second, "visit")
	return ResidentRules.share_activity(first, second, action)


func shared_count(first: String, second: String) -> int:
	return _counts.get(_key(first, second), 0)


func complete(first: String, second: String) -> void:
	var key := _key(first, second)
	if ResidentRules.RELATIONSHIPS.data.has(key):
		_counts[key] = shared_count(first, second) + 1


# Walk companions get a short detour for a visit. Counts only rotate the dialogue.
func preference(first: String, second: String, activity: String) -> float:
	return 22.0 if activity == "friend" and ResidentRules.share_activity(first, second, "walk") else 0.0


func snapshot() -> Dictionary:
	return _counts.duplicate()


func restore(saved: Variant) -> void:
	_counts.clear()
	if not saved is Dictionary:
		return
	# Retain completed visits from older villages, even if that pair no longer meets.
	for first: String in Roster.DEFAULT_IDS:
		for second: String in Roster.DEFAULT_IDS:
			if first >= second:
				continue
			var key := _key(first, second)
			var count: Variant = saved.get(key)
			if (count is int or count is float) and count > 0 and count < 2147483647 and count == floor(count):
				_counts[key] = int(count)
