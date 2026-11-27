extends SceneTree

const Rules := preload("res://scripts/rules/idle_exploration_choice_rules.gd")
var failures := 0
var checks := 0


func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("EXPLORATION CHOICE FAIL: " + message)


func resident(id: String, position: Vector2) -> Dictionary:
	return {"id": id, "position": position, "visible": true, "available": true, "ai_busy": false}


func _initialize() -> void:
	var state := {"id": "a", "position": Vector2(100, 200), "last_companion": "b",
		"last_meal_at": 1.0, "last_rest_at": 2.0, "need_rhythm": 0.85,
		"recent": ["rest", "eat"], "materials": 7, "album": {"friend": 2}}
	check(Rules.interruption(true, true, false, true) == Rules.Interrupt.REACT, "release wins even during snapshot recovery and rain")
	check(Rules.interruption(false, true, false, true) == Rules.Interrupt.WAIT_FOR_SESSION, "assigned resident waits for authoritative session")
	check(Rules.interruption(false, true, true, false) == Rules.Interrupt.EXIT, "confirmed work interrupts leisure")
	check(Rules.interruption(false, false, false, true) == Rules.Interrupt.EXIT, "weather interrupts offline leisure")
	check(Rules.interruption(false, false, false, false) == Rules.Interrupt.NONE, "unassigned residents remain autonomous offline")
	var facts := {"ai_requested": false, "urgent_action": "", "can_explore": true}
	var nearby: Array[Dictionary] = [resident("b", Vector2(105, 200)), resident("c", Vector2(190, 200))]
	var original := [state.duplicate(true), nearby.duplicate(true), facts.duplicate(true)]
	for roll in [0.0, 0.1, 0.2, 0.3, 0.45, 0.8, 1.0]:
		var priority := facts.duplicate(true)
		priority.ai_requested = true
		priority.urgent_action = "eat"
		check(Rules.choose(state, nearby, priority, roll) == {"choice": "exit_ai"}, "AI preempts needs and every exploration branch")
		priority.ai_requested = false
		check(Rules.choose(state, nearby, priority, roll) == {"choice": "exit_need", "action": "eat"}, "caller-confirmed urgent need preempts exploration")
	check(Rules.choose(state, nearby, facts, 0.1).choice == "pause", "low roll pauses")
	var reaction := Rules.choose(state, nearby, facts, 0.3)
	check(reaction == {"choice": "nearby_resident", "target_id": "c", "target_position": Vector2(190, 200)}, "another nearby resident outranks closer recent companion and retains actual position")
	check(Rules.choose(state, nearby, facts, 0.8).choice == "explore", "high roll explores despite nearby residents")
	check(Rules.choose(state, nearby, facts, -10.0).choice == "pause" and Rules.choose(state, nearby, facts, 10.0).choice == "explore", "finite roll is bounded")
	for roll in [NAN, INF, -INF]:
		check(Rules.choose(state, nearby, facts, roll).choice == "pause", "unknown roll safely pauses")
	var unavailable := facts.duplicate(true)
	unavailable.can_explore = false
	for roll in [0.1, 0.3, 0.8]:
		check(Rules.choose(state, nearby, unavailable, roll) == {"choice": "pause"}, "no available area always stays still")
	check(Rules.choose(state, [], facts, 0.3).choice == "explore", "no observed neighbor invents no target")
	var single: Array[Dictionary] = [nearby[0]]
	check(Rules.choose(state, single, facts, 0.3).target_id == "b" and Rules.choose(state, single, facts, 0.8).choice == "explore", "sole recent companion can be noticed without monopolizing choices")
	for field in ["id", "position", "visible", "available", "ai_busy"]:
		var missing := nearby[0].duplicate(true)
		missing.erase(field)
		check(Rules.choose(state, [missing], facts, 0.3).choice == "explore", "all nearby observation fields required: " + field)
	for change in [{"id": ""}, {"id": "a"}, {"id": 7}, {"visible": false}, {"available": false},
			{"ai_busy": true}, {"position": Vector2(INF, 0)}, {"position": Vector2(NAN, 0)},
			{"position": "unknown"}, {"position": Vector2(197, 200)}]:
		var invalid := nearby[0].duplicate(true)
		invalid.merge(change, true)
		check(Rules.choose(state, [invalid], facts, 0.3).choice == "explore", "invalid or distant observation excluded: " + str(change))
	check(Rules.choose(state, [resident("edge", Vector2(196, 200))], facts, 0.3).target_id == "edge", "exact public radius is included")
	for position in [null, Vector2(INF, 0), Vector2(NAN, 0), "unknown"]:
		var unknown := state.duplicate(true)
		unknown.position = position
		check(Rules.choose(unknown, nearby, facts, 0.8).choice == "pause", "unknown current location cannot explore")
	check(state == original[0] and nearby == original[1] and facts == original[2], "inputs, needs, recent history and rewards remain unchanged")
	var met := state.duplicate(true)
	met.encounter_times = {"b": 100.0}
	var clock := facts.duplicate(true)
	clock.now = 100.0
	var met_before := met.duplicate(true)
	check(Rules.choose(met, single, clock, 0.3).choice == "explore", "same encounter cannot immediately repeat")
	check(Rules.choose(met, nearby, clock, 0.3).target_id == "c", "cooldown leaves other nearby residents available")
	clock.now = 100.0 + Rules.ENCOUNTER_COOLDOWN_SECONDS - 0.01
	check(Rules.choose(met, single, clock, 0.3).choice == "explore", "repeat limit holds until exact game-time boundary")
	clock.now += 0.01
	check(Rules.choose(met, single, clock, 0.3).target_id == "b", "same neighbor can meet again after cooldown")
	for unknown_time in [null, NAN, INF, 99.0]:
		clock.now = unknown_time
		check(Rules.choose(met, single, clock, 0.3).choice == "explore", "unknown or backward time does not reset cooldown")
	check(met == met_before, "choosing an encounter never records it or changes needs/rewards")
	var first := resident("a", Vector2.ZERO)
	var second := resident("b", Vector2(Rules.NEARBY_RADIUS, 0))
	check(Rules.encounter_can_continue(first, second), "two observed neighbors at radius boundary can interact")
	var pair_before := [first.duplicate(true), second.duplicate(true)]
	for side in range(2):
		for change in [{"ai_busy": true}, {"available": false}, {"visible": false},
				{"position": Vector2(INF, 0)}, {"id": ""}]:
			var participants := pair_before.duplicate(true)
			participants[side].merge(change, true)
			check(not Rules.encounter_can_continue(participants[0], participants[1]), "either participant losing eligibility interrupts: %s/%s" % [side, change])
		for field in ["id", "position", "visible", "available", "ai_busy"]:
			var participants := pair_before.duplicate(true)
			participants[side].erase(field)
			check(not Rules.encounter_can_continue(participants[0], participants[1]), "missing observation interrupts on either side: %s/%s" % [side, field])
	check(not Rules.encounter_can_continue(first, first), "actor cannot interact with itself")
	var distant := second.duplicate(true)
	distant.position.x += 0.01
	check(not Rules.encounter_can_continue(first, distant), "moving outside interaction radius ends encounter")
	check([first, second] == pair_before, "continuation check does not claim actors or mutate observations")
	print("IDLE EXPLORATION CHOICE RULES: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)
