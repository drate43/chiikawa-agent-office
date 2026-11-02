extends RefCounted

# Ending variants of an event performance (docs/EVENT_PERFORMANCE_PLAN_2026-11-01.md, 결말 변주).
# performance.variants: [{"id", "weight", "from", "steps"}]. A variant keeps the base steps[0, from) and then plays
# its own steps (from 0 replaces them all). The base steps are always the candidate BASE with weight 1.

const BASE := "base"


static func _number(value) -> bool:
	return value is int or value is float


# Every candidate as {"id", "weight", "steps"}, base first. Any malformed variant drops them all (base alone).
static func candidates(performance: Dictionary) -> Array:
	var base: Array = performance.get("steps", []) if performance.get("steps") is Array else []
	var only_base := [{"id": BASE, "weight": 1.0, "steps": base}]
	if not performance.has("variants"):
		return only_base
	if not performance.variants is Array:
		return only_base
	var out := only_base.duplicate()
	for variant in performance.variants:
		if not variant is Dictionary or not variant.get("id") is String or String(variant.id).is_empty():
			return only_base
		if out.any(func(candidate): return candidate.id == variant.id):
			return only_base
		var from = variant.get("from", 0)
		var weight = variant.get("weight", 1.0)
		if not _number(from) or int(from) != from or from < 0 or from > base.size():
			return only_base
		if not _number(weight) or not weight > 0.0 or not variant.get("steps") is Array or variant.steps.is_empty():
			return only_base
		out.append({"id": String(variant.id), "weight": float(weight), "steps": base.slice(0, int(from)) + variant.steps})
	return out


# Weighted pick with roll in [0, 1). The last id is skipped while another candidate remains, so an ending
# never repeats back to back.
static func pick(pool: Array, last_id: String, roll: float) -> Dictionary:
	if pool.is_empty():
		return {}
	var fresh: Array = pool.filter(func(candidate): return candidate.id != last_id)
	if fresh.is_empty():
		fresh = pool
	var total := 0.0
	for candidate in fresh:
		total += float(candidate.weight)
	var mark := clampf(roll, 0.0, 0.999999) * total
	for candidate in fresh:
		mark -= float(candidate.weight)
		if mark < 0.0:
			return candidate
	return fresh[-1]
