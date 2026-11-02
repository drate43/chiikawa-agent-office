extends SceneTree

# Scene-free unit tests for scripts/rules/event_variant_rules.gd (ending variants of event performances).
const Variants := preload("res://scripts/rules/event_variant_rules.gd")

var failures := 0


func _eq(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		failures += 1
		push_error("VARIANT RULES FAIL %s: got %s want %s" % [label, str(got), str(want)])


func _ids(candidates: Array) -> Array:
	return candidates.map(func(candidate): return candidate.id)


func _initialize() -> void:
	var a := {"who": "lead", "do": "wait", "seconds": 1.0}
	var b := {"who": "lead", "do": "say", "text": "!", "seconds": 1.0}
	var c := {"who": "lead", "do": "hop"}
	var base := {"steps": [a, b]}
	_eq("no variants is base alone", _ids(Variants.candidates(base)), ["base"])
	var tail := {"steps": [a, b], "variants": [{"id": "hop", "from": 1, "steps": [c]}, {"id": "all", "from": 0, "weight": 2, "steps": [c]}]}
	var parsed := Variants.candidates(tail)
	_eq("candidates in order", _ids(parsed), ["base", "hop", "all"])
	_eq("tail keeps the prefix", parsed[1].steps, [a, c])
	_eq("from 0 replaces all", parsed[2].steps, [c])
	_eq("weight read", parsed[2].weight, 2.0)
	_eq("base steps untouched", tail.steps, [a, b])
	for bad in [
		"nope",
		[{"from": 1, "steps": [c]}],
		[{"id": "base", "steps": [c]}],
		[{"id": "x", "steps": [c]}, {"id": "x", "steps": [c]}],
		[{"id": "x", "from": 3, "steps": [c]}],
		[{"id": "x", "from": 0.5, "steps": [c]}],
		[{"id": "x", "steps": []}],
		[{"id": "x", "weight": 0, "steps": [c]}],
	]:
		_eq("malformed %s falls back to base" % [bad], _ids(Variants.candidates({"steps": [a], "variants": bad})), ["base"])
	# Weighted pick: base 1, hop 1, all 2 -> total 4.
	_eq("roll 0 is the first", Variants.pick(parsed, "", 0.0).id, "base")
	_eq("roll 0.3 is the second", Variants.pick(parsed, "", 0.3).id, "hop")
	_eq("roll 0.6 is the weighted third", Variants.pick(parsed, "", 0.6).id, "all")
	_eq("roll 1.0 stays in range", Variants.pick(parsed, "", 1.0).id, "all")
	_eq("last id is skipped", Variants.pick(parsed, "base", 0.0).id, "hop")
	_eq("a single candidate may repeat", Variants.pick(Variants.candidates(base), "base", 0.5).id, "base")
	_eq("empty pool", Variants.pick([], "", 0.5), {})
	# Seeded draws: never the same ending twice in a row, every ending shows up.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var last := ""
	var seen := {}
	var repeats := 0
	for _draw in range(300):
		var id: String = Variants.pick(parsed, last, rng.randf()).id
		repeats += 1 if id == last else 0
		seen[id] = true
		last = id
	_eq("no back-to-back repeat in 300 draws", repeats, 0)
	_eq("all endings drawn", seen.size(), 3)
	if failures > 0:
		quit(1)
		return
	print("EVENT VARIANT RULES PASS")
	quit(0)
