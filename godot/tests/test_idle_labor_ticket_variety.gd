extends "res://tests/test_idle_armor_requests_world.gd"


const Staff := preload("res://scripts/idle_game/idle_venue_staff.gd")


func _run() -> void:
	_check_staff_roles()
	_check_cancel_before_report()
	_check_guide_recall()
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
		if encounter == "X27":
			_check(village.discovered_scenes.get("anoko_recall") == 1,
				"a witnessed retreat creates exactly one album discovery")
			_check(village.journal.snapshot().entries.any(func(entry: Dictionary) -> bool:
				return entry.action == "ambient_X27" and entry.scene_id == "anoko_recall"),
				"the journal links the observed retreat to the album")
			_check(village.last_visit_report.contains("무사 귀환") and village.last_visit_report.ends_with("+%d" % int(action.material_reward)),
				"the actual handoff reward is visible above the playfield")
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
	if definition.get("practice_only", false):
		village._tick_world_events(0.25)
		_check(village.world_events.snapshot().is_empty(), "a ticket alone cannot unlock practice creatures")
		village.request_training_observation("V30")
	var saw_creature := false
	var saw_lift := false
	var lead: Node2D = village.resident_nodes[resident_index]
	var followed := false
	var observed_variant := ""
	for step in 320:
		village.game_seconds += 0.25
		village._tick_world_events(0.25)
		if lead.has_node("RecallLift") and lead.get_node("IdleWorldEventVisual").position.y < -80.0:
			saw_lift = true
		if not followed and village.world_events.snapshot().get("id") == encounter:
			observed_variant = String(village.world_events.snapshot().get("variant_id", ""))
			followed = village.request_training_observation("V30") == "following"
		saw_creature = saw_creature or bool(village.world_event_creatures.status("creature").get("visible", false))
		if village.resident_states[resident_index].action == "labor_return":
			break
	_check(saw_creature and village.materials == stock, "the ticket causes a real creature encounter and waits to pay: " + encounter)
	_check(observed_variant == expected_variant, "the real world ran %s ending %s (expected %s)" % [encounter, observed_variant, expected_variant])
	_check(followed, "training observation follows the active ticket encounter: " + encounter)
	_check(saw_lift == (encounter == "X27") and not lead.has_node("RecallLift"), "only a retreat borrows the lift: " + encounter)
	if encounter == "X27":
		_check(lead.position.is_equal_approx(village.path_graph.get_point_position(2025)), "a retreat lands at the entrance")
		_check(village.resident_states[resident_index].position == lead.position and lead.sprite.visible, "the walk back starts at the landing site")
		_check(not village.garden_state.observed_scene, "an unobserved mature garden neither blocks the dispatched ticket nor gets observed by it")

func _check_guide_recall() -> void:
	var village := _spawn()
	village.set_map_mode("base")
	village._toggle_album()
	village.guide.select(2)
	_check(village.guide.ticket.disabled, "the small map cannot dispatch to an unloaded destination")
	village.set_map_mode("full")
	village.guide.select(2)
	village.camera_controller.follow_actor(2)
	var saved_zoom: float = village.settings.camera_zoom
	village.guide.ticket.pressed.emit()
	var camera: Camera2D = village.camera_controller.camera
	_check(camera.zoom.x >= village.camera_controller.full_zoom * 2.0 and village.settings.camera_zoom == saved_zoom,
		"the requested outing brings the lift into focus without changing the player's preference")
	village.camera_controller._set_zoom(village.camera_controller.full_zoom * 2.85)
	var manual_zoom := camera.zoom
	var ticket: String = village.anoko_ticket
	var state: Dictionary = village.resident_states[2]
	var actor: Node2D = village.resident_nodes[2]
	var stock: int = village.materials
	_check(not ticket.is_empty() and village.armor_requests.current(state.id).get("request_id") == ticket,
		"the guide dispatches the resident in view")
	village._toggle_album()
	village.guide.select(2)
	village.guide.ticket.pressed.emit()
	_check(camera.zoom.is_equal_approx(manual_zoom), "following a ticket again keeps a closer manual zoom")
	_check(village.anoko_ticket == ticket and village.armor_requests.snapshot().active.size() == 1,
		"a repeat press follows the original request")
	village._schedule_next_action(2)
	_check(_arrive(village, 2, "labor_scout"), "the guide uses the normal clerk and journey")
	var anchor := actor.position
	village.life_events.configure({"events": []})
	village.world_events.load_snapshot({"start_remaining": 45.0}, village.game_seconds)
	village.world_event_next_attempt = 0.0
	var airborne := false
	for step in 340:
		village.game_seconds += 0.25
		village._tick_world_events(0.25)
		village._tick_resident(2, 0.25)
		if actor.has_node("RecallLift") and actor.position.distance_to(anchor) > 12.0:
			airborne = true
			break
	_check(airborne and village.training_ground.occupied and village.world_events.snapshot().get("id") == "X27",
		"the ticket survives a full event cooldown and reaches the right encounter without filtering the catalog")
	_check(village.cancel_armor_request(2), "manual recall interruption closes the request")
	_check(not actor.has_node("RecallLift") and not actor.has_node("IdleWorldEventVisual") and actor.sprite.visible \
		and actor.position == anchor and state.position == anchor, "interruption releases the rig at the last safe position")
	_check(not village.discovered_scenes.has("anoko_recall"), "cancelled lifts never unlock a scene")
	_check(village.anoko_ticket.is_empty() and not village.training_ground.occupied and village.materials == stock \
		and village.armor_requests.recent_entries()[0].status == "cancelled", "interruption restores signs and gives no reward")
	_dispose(village)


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
