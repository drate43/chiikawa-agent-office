extends "res://tests/test_idle_armor_requests_world.gd"


func _run() -> void:
	var world := _spawn()
	var id := "V17"
	var definition: Dictionary = world.world_event_catalog.events.filter(func(row): return row.id == id)[0]
	var ids := [definition.actor, definition.witnesses[0]]
	_check(ids == ["chiikawa", "usagi"], id + " uses a named pair")
	_check(world.background_mobs.is_empty() and world.neighborhood_passers.is_empty(), "no substitute actors")
	world.life_events.configure({"events": []})
	world.world_event_catalog.events = [definition]
	world.world_events.configure(world.world_event_catalog, world.world_event_adapter.capabilities())
	world.game_seconds = 180.0
	for i in world.resident_nodes.size():
		var actor: Node2D = world.resident_nodes[i]
		var state: Dictionary = world.resident_states[i]
		state.remaining = 100.0
		if actor.character_id not in ids:
			state.phase = "recover"
			continue
		var point := 53 if actor.character_id == ids[0] else 69
		state.merge({"phase": "act", "action": "rest", "goal_id": point,
			"position": world.path_graph.get_point_position(point)}, true)
		actor.position = state.position
		actor.show()
	world._tick_world_events(.1)
	_check(world.world_events.snapshot().get("id") == id, "event starts with existing actors")
	var before: int = world.materials
	for i in 120:
		world.game_seconds += .1
		world._tick_world_events(.1)
		if world.world_events.snapshot().is_empty():
			break
	_check(world.world_events.snapshot().is_empty(), "event releases the pair")
	_check(world.materials == before and world.journal.snapshot().entries.any(
		func(e): return e.action == "ambient_" + id and e.resident_ids == ids), "only the named pair is recorded")
	_dispose(world)
	quit(0 if failures == 0 else 1)
