extends "res://tests/test_idle_armor_requests_world.gd"


func _run() -> void:
	for scenario in [["labor_collect", ""], ["labor_stickers", ""], ["labor_scout", "X25"], ["labor_scout", "X26"], ["labor_scout", "X27"]]:
		var ticket: String = scenario[0]
		var encounter: String = scenario[1]
		var resident_index := 1 if encounter == "X27" else 0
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
			_complete_encounter(village, resident_index, encounter)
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



func _complete_encounter(village: Node, resident_index: int, encounter: String) -> void:
	village.life_events.configure({"events": []})
	village.world_event_catalog.events = village.world_event_catalog.events.filter(
		func(event: Dictionary) -> bool: return event.id == encounter)
	village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	if encounter == "X27":
		village.garden_state.variant = "flower"
		village.garden_state.elapsed_game_seconds = village.content.garden.stage_seconds.back()
		village.garden_state.observed_scene = false
	village.ambient_next_start = 0.0
	village.world_event_next_attempt = 0.0
	var stock: int = village.materials
	var saw_creature := false
	var followed := false
	for step in 320:
		village.game_seconds += 0.25
		village._tick_world_events(0.25)
		if not followed and village.world_events.snapshot().get("id") == encounter:
			followed = village.request_training_observation("V30") == "following"
		saw_creature = saw_creature or bool(village.world_event_creatures.status("creature").get("visible", false))
		if village.resident_states[resident_index].action == "labor_return":
			break
	_check(saw_creature and village.materials == stock, "the ticket causes a real creature encounter and waits to pay: " + encounter)
	_check(followed, "training observation follows the active ticket encounter: " + encounter)
	if encounter == "X27":
		_check(not village.garden_state.observed_scene, "an unobserved mature garden neither blocks the dispatched ticket nor gets observed by it")
