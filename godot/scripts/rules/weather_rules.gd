extends RefCounted

# When it rains: a few short showers per real local day, the same for everyone on the same date (seeded by the
# date string). Pure scenery: no work state, activity, productivity or provider input ever reaches this file.
# Every number below is an unsourced placeholder (2026-11-03), chosen only so a shower is noticeable but rare.
const DAY_SECONDS := 86400.0
const MAX_SPELLS := 2 # 0..2 showers a day (a skipped overlap can leave fewer)
const SPELL_SECONDS := [300.0, 720.0] # each shower lasts 5..12 min
const MODES := ["rain", "clear"]


# Showers of one local date as [[start, end], ...] in seconds since local midnight, sorted, never overlapping.
static func spells(date: String) -> Array:
	var random := RandomNumberGenerator.new()
	random.seed = hash("weather:" + date)
	var result: Array = []
	for _spell in range(random.randi_range(0, MAX_SPELLS)):
		var length := random.randf_range(SPELL_SECONDS[0], SPELL_SECONDS[1])
		var start := random.randf_range(0.0, DAY_SECONDS - length) # ends before midnight: no spell spans two dates
		if not result.any(func(spell): return start < spell[1] and spell[0] < start + length):
			result.append([start, start + length])
	result.sort_custom(func(a, b): return a[0] < b[0])
	return result


static func raining(day_spells: Array, second_of_day: float) -> bool:
	return day_spells.any(func(spell): return second_of_day >= spell[0] and second_of_day < spell[1])


# CHIIKAWA_WEATHER (tests/previews): "rain" or "clear" forces it, anything else follows the schedule ("").
static func mode(value: String) -> String:
	return value.strip_edges().to_lower() if MODES.has(value.strip_edges().to_lower()) else ""
