extends "res://tests/test_idle_world_event_catalog_execution.gd"

# CHIIKAWA_RESIDENT_QWEN=1 godot --headless --path godot --script ../tools/test_creature_qwen.gd
# Accelerate between requests. While inference is in flight, keep advancing the scene in timed steps.
const Client := preload("res://scripts/idle_game/idle_local_qwen.gd")
const STEP := 0.05


func _run() -> void:
	var started := Time.get_ticks_msec()
	var worker := Client.new()
	worker.configure(true)
	while not worker.ready and not worker._process.is_empty():
		await process_frame
		worker.poll()
	if not worker.ready:
		push_error("Enable CHIIKAWA_RESIDENT_QWEN=1 and install the local model first")
		quit(1)
		return

	print("Qwen ready in %dms" % (Time.get_ticks_msec() - started))
	var ids := ["V30"]
	for event: Dictionary in preload("res://data/idle_game/wildlife_world_events.json").data.events:
		ids.append(event.id)
	for i in range(13, 31):
		ids.append("X%d" % i)
	var passed := 0
	for id: String in ids:
		# A fresh scene isolates visits, tickets and cooldowns. Return its own
		# idle client before _exit_tree so the shared worker stays alive.
		var village := SCENE.instantiate()
		var idle_client = village.resident_qwen
		village.resident_qwen = worker
		var path := "/private/tmp/creature-qwen-%d-%s.json" % [OS.get_process_id(), id]
		village.save_path = path
		village.settings_path = path + ".cfg"
		village.initial_map_mode = "full"
		village.live_bridge_enabled = false
		root.add_child(village)
		village.set_process(false)
		var error := await _encounter(village, id)
		if error.is_empty():
			passed += 1
		else:
			push_error("FAIL %s: %s" % [id, error])
		village.resident_qwen = idle_client
		village.free()
		await process_frame
		for suffix in ["", ".tmp", ".bak", ".cfg"]:
			DirAccess.remove_absolute(path + suffix)
		if not worker.ready:
			break
	worker.stop()
	print("CREATURE QWEN %d/%d in %.2fs" % [passed, ids.size(), (Time.get_ticks_msec() - started) / 1000.0])
	quit(0 if passed == ids.size() else 1)


func _dispatch(village: Node, index: int) -> bool:
	for resident: Dictionary in village.content.residents:
		_place(village, resident.id, int(resident.home_node), "home", "recover")
	if not village.request_armor_visit(index, "labor_scout"):
		return false
	village._schedule_next_action(index)
	var state: Dictionary = village.resident_states[index]
	for step in 1500:
		if village._waiting_for_ticket_encounter(state):
			return true
		village.game_seconds += 0.25
		village._tick_resident(index, 0.25)
	return false


func _encounter(village: Node, id: String) -> String:
	village.pair_session.clear()
	village.life_events.configure({"events": []})
	var selected: Array = village.world_event_catalog.events.filter(func(event): return event.id == id)
	if selected.size() != 1:
		return "missing or duplicate event"
	var event: Dictionary = selected[0]
	village.world_event_catalog.events = selected
	var traced := TracedEvents.new()
	village.world_events = traced
	traced.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
	var scout := -1
	if id in village.TICKET_ENCOUNTERS:
		scout = 1 if id in ["X27", "X30"] else 0
		if not _dispatch(village, scout):
			return "scout did not reach the encounter"
		traced.load_snapshot({}, village.game_seconds)
	else:
		var fixture := _fixture(village, event)
		if fixture.status != "ready":
			return str(fixture)

	var worker = village.resident_qwen
	var accepted: int = worker.creature_accepted
	var submitted: int = worker.submitted
	var stock: int = village.materials
	village.world_event_next_attempt = 0.0
	village.ambient_next_start = 0.0
	if event.get("practice_only", false):
		village.request_training_observation("V30")
	else:
		village._tick_world_events(STEP)
	if traced.snapshot().get("id") != id:
		return "encounter did not start"

	var positions := {}
	# Wilderness encounters stay in their zone. Some ticket and exit cues
	# have scripted endpoints beyond the zone but still on the map.
	var bounds: Rect2 = village.map_zones[event.stage.zone].bounds if id.begins_with("W") else village.map_bounds
	var response_ms := 0
	for tick in 3800:
		if not worker._inflight.is_empty():
			var sent: int = worker._inflight.sent
			await create_timer(STEP).timeout
			worker.poll()
			response_ms = Time.get_ticks_msec() - sent
		if not worker.ready:
			return "model stopped"
		if traced.snapshot().is_empty():
			break
		village.game_seconds += STEP
		village._tick_world_events(STEP)
		var creature: Dictionary = village.world_event_creatures.status("creature")
		if creature.visible:
			if not bounds.has_point(creature.position):
				return "left stage at %s" % creature.position
			positions[creature.position] = true
			if positions.size() == 2 and worker.creature_accepted != accepted + 1:
				return "first movement did not use the model"

	if traced.last_result.get("status") != "completed" or traced.issued != traced.acknowledged.size():
		return "incomplete cues %d/%d %s" % [traced.acknowledged.size(), traced.issued, traced.last_result.get("reason", "")]
	if positions.size() < 2 or village.world_event_creatures.status("creature").status != "released":
		return "expected visible movement and release"
	if village.materials != stock or (scout >= 0 and village.resident_states[scout].action != "labor_return"):
		return "unexpected payout or missing return to the clerk"
	if not village.journal.snapshot().entries.any(func(entry): return entry.action == "ambient_" + id and entry.status == "completed"):
		return "missing completion in the journal"
	if worker.submitted != submitted + 1 or worker.creature_accepted != accepted + 1:
		return "model submitted=%d accepted=%d" % [worker.submitted - submitted, worker.creature_accepted - accepted]
	print("PASS %s Qwen=%dms cues=%d" % [id, response_ms, traced.issued])
	return ""
