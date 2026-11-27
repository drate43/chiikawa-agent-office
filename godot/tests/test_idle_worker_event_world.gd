extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE WORKER EVENT WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-worker-event-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.life_events.configure({"events": []})
	var all_events: Array = village.world_event_catalog.events.duplicate(true)
	for case: Dictionary in [
		{"id": "V18", "activity": "coding", "lead_node": 12, "lead_action": "rest"},
		{"id": "V36", "activity": "debugging", "lead_node": 12, "lead_action": "home"},
		{"id": "V42", "activity": "researching", "lead_node": 12, "lead_action": "home"},
	]:
		village.world_event_catalog.events = all_events.filter(
			func(event: Dictionary) -> bool: return event.id == case.id)
		village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
		village.pair_session.clear()
		for index in range(village.resident_states.size()):
			var state: Dictionary = village.resident_states[index]
			state.phase = "recover"
			state.remaining = 1000.0
			village.resident_states[index] = state
			if index >= 2:
				village.resident_nodes[index].hide()
		var lead: Dictionary = village.resident_states[0]
		lead.action = case.lead_action
		lead.phase = "act"
		lead.remaining = 1000.0
		lead.goal_id = case.lead_node
		lead.position = village.path_graph.get_point_position(case.lead_node)
		village.resident_states[0] = lead
		village.resident_nodes[0].position = lead.position
		var worker: Dictionary = village.resident_states[1]
		worker.action = "live"
		worker.phase = "live_act"
		worker.goal_id = 40
		worker.position = village.path_graph.get_point_position(40)
		village.resident_states[1] = worker
		village.resident_nodes[1].position = worker.position
		village.live_requests[1] = {"key": "fixture-worker", "state": {
			"status": "working", "activity": case.activity}}
		village.game_seconds = 150.0
		village.ambient_next_start = 0.0
		village.world_event_next_attempt = 0.0
		_check(village._world_event_context(case.id).roles.worker.activity == case.activity,
			case.id + " sees only current confirmed Provider work")
		village._tick_world_events(0.25)
		_check(village.world_events.snapshot().get("id", "") == case.id,
			case.id + " starts beside the real displayed worker")
		for step in range(200):
			village.tick_game(0.25)
			if village.world_events.snapshot().is_empty():
				break
		var completed := false
		for entry in village.journal.snapshot().entries:
			if entry.action == "ambient_" + case.id and entry.status == "completed":
				completed = true
		_check(completed, case.id + " partial approach and acknowledgement finish before journal")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE WORKER EVENT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
