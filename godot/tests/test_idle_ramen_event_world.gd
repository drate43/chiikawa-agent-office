extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


class EventTrace extends "res://scripts/idle_game/idle_world_events.gd":
	var terminal: Dictionary = {}

	func cancel(now: float, reason: String = "interrupted") -> Dictionary:
		var result := super.cancel(now, reason)
		terminal = result.duplicate(true)
		return result


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE RAMEN EVENT WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-ramen-event-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.settings_path = path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(not village.roster.available().has("rakko") and not village.roster.available().has("shisa")
		and village.set_map_mode("east"), "both V1 ramen cast and east route are available")
	village.world_events = EventTrace.new()
	village.life_events.configure({"events": []})
	var all_events: Array = village.world_event_catalog.events.duplicate(true)
	for scenario in ["blocked_V06", "V06", "V14"]:
		var blocked: bool = scenario == "blocked_V06"
		var event_id: String = "V06" if blocked else scenario
		village.world_events.terminal.clear()
		village.world_event_catalog.events = all_events.filter(
			func(event: Dictionary) -> bool: return event.id == event_id)
		village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
		village.pair_session.clear()
		for index in range(village.resident_states.size()):
			var state: Dictionary = village.resident_states[index]
			state.phase = "recover"
			state.remaining = 1000.0
			# Unrelated residents are indoors, not frozen across the narrow eastern approach.
			village.resident_nodes[index].hide()
			village.resident_states[index] = state
		for index in range(village.resident_states.size()):
			var id: String = village.resident_states[index].id
			var goal_id := -1
			if event_id == "V06":
				goal_id = 1003 if id == "rakko" else 1005 if id == "chiikawa" else -1
			elif id == "shisa":
				goal_id = 1003
			if goal_id < 0:
				continue
			var state: Dictionary = village.resident_states[index]
			state.action = "east_walk"
			state.phase = "act"
			state.remaining = 1000.0
			state.goal_id = goal_id
			state.position = village.path_graph.get_point_position(goal_id)
			village.resident_states[index] = state
			village.resident_nodes[index].position = state.position
			village.resident_nodes[index].set_walking_lane(Vector2.ZERO)
			village.resident_nodes[index].show()
		if blocked:
			var blocker_index: int = village.resident_states.find_custom(func(state: Dictionary): return state.id == "kurimanju")
			var blocker: Node2D = village.resident_nodes[blocker_index]
			blocker.position = village.path_graph.get_point_position(26)
			blocker.set_walking_lane(Vector2.ZERO)
			blocker.show()
		village.game_seconds = 150.0
		village.ambient_next_start = 0.0
		village.world_event_next_attempt = 0.0
		village._tick_world_events(0.25)
		_check(village.world_events.snapshot().get("id", "") == event_id,
			event_id + " starts from visible east trail cast")
		for step in range(500):
			village.tick_game(0.25)
			if village.world_events.snapshot().is_empty():
				break
		var completed := false
		for entry in village.journal.snapshot().entries:
			if entry.action == "ambient_" + event_id and entry.status == "completed":
				completed = true
		if blocked:
			_check(not completed and village.world_events.snapshot().is_empty()
				and String(village.world_events.terminal.get("reason", "")).begins_with("step_timeout:"),
				"a permanently occupied protected approach cancels without a false completed journal")
		else:
			_check(completed, event_id + " reaches the graph stage and acknowledged clip before journal: "
				+ String(village.world_events.terminal.get("reason", "")))
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak", ".cfg"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE RAMEN EVENT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
