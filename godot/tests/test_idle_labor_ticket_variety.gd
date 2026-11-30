extends "res://tests/test_idle_armor_requests_world.gd"


const Staff := preload("res://scripts/idle_game/idle_venue_staff.gd")


func _run() -> void:
	_check_staff_roles()
	_check_cancel_before_report()
	var scenarios := [["labor_collect", "", false], ["labor_stickers", "", false]]
	for encounter_id in ["X25", "X26", "X27", "X28", "X29", "X30"]:
		scenarios.append(["labor_scout", encounter_id, false])
		scenarios.append(["labor_scout", encounter_id, true])
	for scenario in scenarios:
		var ticket: String = scenario[0]
		var encounter: String = scenario[1]
		var resident_index := 1 if encounter in ["X27", "X30"] else 0
		var village := _spawn()
		var state: Dictionary = village.resident_states[resident_index]
		var outside: bool = ticket != "labor_stickers"
		if outside:
			village.set_map_mode("base")
			_check(not village.request_armor_visit(resident_index, ticket), "outer work is closed on the small map")
			village.set_map_mode("full")
		var stock: int = village.materials
		_check(village.request_armor_visit(resident_index, ticket), "accepts the posted work: " + ticket)
		if outside:
			_check(not village.set_map_mode("base"), "the active outer ticket keeps its destination loaded")
		village._schedule_next_action(resident_index)
		for step in 900:
			if state.phase == "labor_receipt":
				break
			_tick(village, resident_index)
		_check(state.phase == "labor_receipt" and state.action == ticket, "picks up the right ticket: " + ticket)
		var action: Dictionary = village.content.activities[ticket]
		_check(_arrive(village, resident_index, ticket), "travels to perform: " + ticket)
		_check(action.approaches.any(func(id): return int(id) == int(state.goal_id)) and village.materials == stock, "work uses the assigned site before any payment")
		_check(village.resident_nodes[resident_index].current_action == ticket, "the assigned activity runs its own motion")
		if ticket == "labor_scout":
			_complete_encounter(village, resident_index, encounter, scenario[2])
		else:
			_tick(village, resident_index, float(state.remaining))
		_check(state.action == "labor_return" and village.materials == stock, "completed work goes back to the clerk")
		for step in 2100:
			if state.phase == "labor_handoff":
				break
			_tick(village, resident_index)
		var history: Array = village.armor_requests.recent_entries()
		_check(state.phase == "labor_handoff" and village.materials == stock + int(action.material_reward),
			"clerk pays only upon report: " + ticket)
		_check(history.size() == 1 and history[0].action == ticket and history[0].status == "completed",
			"the exact work ticket is completed once")
		_dispose(village)
	print("IDLE WORK TICKET VARIETY %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)



func _complete_encounter(village: Node, resident_index: int, encounter: String, alternate: bool) -> void:
	village.life_events.configure({"events": []})
	village.world_event_catalog.events = village.world_event_catalog.events.filter(
		func(event: Dictionary) -> bool: return event.id == encounter)
	village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	if encounter == "X27":
		village.garden_state.variant = "flower"
		village.garden_state.elapsed_game_seconds = village.content.garden.stage_seconds.back()
		village.garden_state.observed_scene = false
	village.ambient_next_start = village.game_seconds + 150.0
	village.world_event_next_attempt = 0.0
	var stock: int = village.materials
	var definition: Dictionary = village.world_event_catalog.events[0]
	var alternate_id: String = definition.performance.variants[0].id
	var expected_variant := alternate_id if alternate else "base"
	var previous_variant := "base" if alternate else alternate_id
	# Reload the prior ending without a cooldown so this dispatch must pick the other ending.
	village.world_events.load_snapshot({"last_variant": {encounter: previous_variant}}, village.game_seconds)
	var saw_creature := false
	var followed := false
	var observed_variant := ""
	for step in 320:
		village.game_seconds += 0.25
		village._tick_world_events(0.25)
		if not followed and village.world_events.snapshot().get("id") == encounter:
			observed_variant = String(village.world_events.snapshot().get("variant_id", ""))
			followed = village.request_training_observation("V30") == "following"
		saw_creature = saw_creature or bool(village.world_event_creatures.status("creature").get("visible", false))
		if village.resident_states[resident_index].action == "labor_return":
			break
	_check(saw_creature and village.materials == stock, "the ticket causes a real creature encounter and waits to pay: " + encounter)
	_check(observed_variant == expected_variant, "the real world ran %s ending %s (expected %s)" % [encounter, observed_variant, expected_variant])
	_check(followed, "training observation follows the active ticket encounter: " + encounter)
	if encounter == "X27":
		_check(not village.garden_state.observed_scene, "an unobserved mature garden neither blocks the dispatched ticket nor gets observed by it")

func _check_staff_roles() -> void:
	var visits := {
		"customer": {"venue_id": "ramen", "phase": "staying"},
		"shopper": {"venue_id": "pochette", "phase": "approaching"},
	}
	var receipt := {"phase": "labor_receipt"}
	var travel := {"phase": "travel", "action": "labor_return"}
	var report := {"phase": "labor_handoff", "remaining": 1.5}
	var issued := Staff.states(visits, false, [receipt])
	_check(issued.labor.pose == "point" and issued.ramen.pose == "work" and issued.pochette.pose == "welcome",
		"labor issues tickets while ramen serves and Pochette welcomes independently")
	_check(Staff.states(visits, false, [travel]).labor.pose == "idle", "work and return travel leave the counter idle")
	_check(Staff.states(visits, false, [report]).labor.pose == "work", "the clerk reads the report first")
	report.remaining = 0.5
	_check(Staff.states(visits, false, [report]).labor.pose == "reward", "the clerk acknowledges the report afterward")
	_check(Staff.states(visits, true, [report]).labor.pose == "point", "actual intake retains the clerk's pose priority")
	_check(Staff.states(visits, false, [], {"labor": {"status": "accepted"}}).labor.pose == "idle",
		"queuing a virtual ticket does not animate the counter before physical arrival")
	var actor := preload("res://scripts/idle_game/idle_event_staff.gd").new()
	root.add_child(actor)
	_check(actor.configure("labor_armor", Vector2.ZERO) and actor.set_pose(issued.labor.asset),
		"labor actor accepts its own counter pose")
	_check(not actor.set_pose(issued.pochette.asset) and not actor.set_pose(issued.ramen.asset),
		"labor actor rejects the shop actors' poses")
	actor.free()


func _check_cancel_before_report() -> void:
	var village := _spawn()
	var stock: int = village.materials
	var state: Dictionary = village.resident_states[0]
	_check(village.request_armor_visit(0, "labor_stickers"), "accepts sticker work before the return cancellation")
	var request_id: String = village.armor_requests.current(state.id).request_id
	village._schedule_next_action(0)
	_check(_arrive(village, 0, "labor_stickers"), "travels to sticker work before the return cancellation")
	_tick(village, 0, float(state.remaining))
	_check(state.phase == "travel" and state.action == "labor_return", "the resident walks back before reporting")
	_check(village.cancel_armor_request(0), "can cancel while returning to the counter")
	var history: Array = village.armor_requests.recent_entries()
	_check(history.size() == 1 and history[0].request_id == request_id and history[0].status == "cancelled",
		"the return cancellation retires the original ticket")
	_check(village.materials == stock and _request_entries(village, request_id).is_empty(),
		"cancellation during return produces no materials or completion diary")
	_dispose(village)
